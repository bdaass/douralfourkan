import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'messaging_service.dart';
import 'static_classes.dart';
import 'user_identity.dart';

/// Top-level handler required by Firebase Messaging for background messages.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background display is handled by the OS when a notification payload is present.
}

class NotificationService {
  static final _db = firestore.FirebaseFirestore.instance;
  static final _messaging = FirebaseMessaging.instance;
  static final _local = FlutterLocalNotificationsPlugin();

  static const _channelId = 'flutterdour_default';
  static const _channelName = 'إشعارات دور الفرقان';

  static String? _boundUserKey;
  static StreamSubscription<firestore.QuerySnapshot<Map<String, dynamic>>>?
      _inboxSubscription;
  static StreamSubscription<String>? _tokenRefreshSubscription;
  static final Set<String> _shownInAppIds = {};
  static bool _initialized = false;

  static String userKey({
    required String role,
    required String name,
    required String branch,
  }) =>
      appUserKey(role: role, name: name, branch: branch);

  static Future<void> init() async {
    if (kIsWeb || _initialized) return;
    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _local.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            importance: Importance.high,
          ),
        );

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onOpenedFromTray);

    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen(_onTokenRefresh);
  }

  static Future<void> _onTokenRefresh(String newToken) async {
    final key = _boundUserKey;
    if (key == null || newToken.isEmpty) return;

    try {
      final doc = await _db.collection('device_tokens').doc(key).get();
      if (!doc.exists) return;
      final data = doc.data() ?? {};
      await _db.collection('device_tokens').doc(key).set({
        'token': newToken,
        'role': data['role'],
        'name': data['name'],
        'branch': data['branch'],
        if (data['section'] != null) 'section': data['section'],
        if (data['audienceKeys'] != null) 'audienceKeys': data['audienceKeys'],
        'updatedAt': firestore.FieldValue.serverTimestamp(),
      }, firestore.SetOptions(merge: true));
    } catch (e) {
      debugPrint('FCM token refresh save failed: $e');
    }
  }

  static void _onNotificationTap(NotificationResponse response) {
    // Deep navigation can be added later using payload data.
  }

  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    final title =
        message.notification?.title ?? message.data['title']?.toString() ?? '';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    if (title.isEmpty && body.isEmpty) return;

    final dedupeId = message.data['announcementId'] ??
        message.data['itemId'] ??
        '${title.hashCode}_${body.hashCode}';
    await _showMessageNotification(
      dedupeId: dedupeId,
      title: title,
      body: body,
      payload: message.data['type']?.toString() ?? 'message',
    );
  }

  static Future<void> _onOpenedFromTray(RemoteMessage message) async {
    _onNotificationTap(
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotification,
        payload: message.data['type'],
      ),
    );
  }

  static Future<void> bindUser({
    required String role,
    required String name,
    required String branch,
    String? section,
  }) async {
    await init();

    final key = userKey(role: role, name: name, branch: branch);
    if (_boundUserKey == key) {
      await _saveToken(role: role, name: name, branch: branch, section: section);
      return;
    }

    await unbindUser();
    _boundUserKey = key;
    await _saveToken(role: role, name: name, branch: branch, section: section);
    _listenInApp(key);
  }

  /// Re-register FCM token and audience keys (e.g. after app resume).
  static Future<void> refreshRegistration({
    required String role,
    required String name,
    required String branch,
    String? section,
  }) async {
    await init();
    await _saveToken(
      role: role,
      name: name,
      branch: branch,
      section: section,
    );
  }

  static Future<void> unbindUser() async {
    final key = _boundUserKey;
    _boundUserKey = null;
    await _inboxSubscription?.cancel();
    _inboxSubscription = null;
    _shownInAppIds.clear();

    if (key == null || kIsWeb) return;
    try {
      await _db.collection('device_tokens').doc(key).delete();
    } catch (_) {}
  }

  static Future<void> _saveToken({
    required String role,
    required String name,
    required String branch,
    String? section,
  }) async {
    if (kIsWeb) return;

    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) return;

      final audienceKeys = MessagingService.inboxAudienceKeysForUser(
        role: role,
        branch: branch,
        section: section,
      );

      final key = userKey(role: role, name: name, branch: branch);
      await _db.collection('device_tokens').doc(key).set({
        'token': token,
        'role': role,
        'name': name,
        'branch': branch,
        if (section != null && section.isNotEmpty) 'section': section,
        'audienceKeys': audienceKeys,
        'updatedAt': firestore.FieldValue.serverTimestamp(),
      }, firestore.SetOptions(merge: true));
    } catch (e) {
      debugPrint('FCM token save failed: $e');
    }
  }

  static void _listenInApp(String userKey) {
    _inboxSubscription?.cancel();
    var skipInitial = true;
    _inboxSubscription = _db
        .collection('user_notifications')
        .doc(userKey)
        .collection('items')
        .orderBy('createdAt', descending: true)
        .limit(25)
        .snapshots()
        .listen((snap) async {
      if (skipInitial) {
        skipInitial = false;
        return;
      }

      for (final change in snap.docChanges) {
        if (change.type != firestore.DocumentChangeType.added) continue;

        final data = change.doc.data();
        if (data == null) continue;
        if (data['read'] == true) continue;

        final dedupeId = data['announcementId']?.toString().isNotEmpty == true
            ? data['announcementId'].toString()
            : change.doc.id;

        final title = data['title']?.toString() ?? 'إشعار';
        final body = data['body']?.toString() ?? '';
        await _showMessageNotification(
          dedupeId: dedupeId,
          title: title,
          body: body,
          payload: data['type']?.toString(),
        );
      }
    });
  }

  static Future<void> _showMessageNotification({
    required String dedupeId,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (_shownInAppIds.contains(dedupeId)) return;
    _shownInAppIds.add(dedupeId);
    await _showLocal(
      title: title.isEmpty ? 'رسالة جديدة' : title,
      body: body,
      payload: payload,
    );
  }

  static Future<void> _showLocal({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    );
    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  static Future<void> notifyUser({
    required String role,
    required String name,
    required String branch,
    required String title,
    required String body,
    required String type,
    String? section,
    Map<String, String>? data,
  }) async {
    final key = userKey(role: role, name: name, branch: branch);
    await _db
        .collection('user_notifications')
        .doc(key)
        .collection('items')
        .add({
      'title': title,
      'body': body,
      'type': type,
      'read': false,
      if (section != null && section.isNotEmpty) 'section': section,
      if (data != null) 'data': data,
      'createdAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  static Future<void> notifyHomework({
    required String studentName,
    required String branch,
    required String section,
    required String teacherName,
    required String preview,
  }) async {
    final trimmed = preview.trim();
    final body =
        trimmed.length > 120 ? '${trimmed.substring(0, 120)}...' : trimmed;
    await notifyUser(
      role: 'student',
      name: studentName,
      branch: branch,
      section: section,
      type: 'homework',
      title: 'واجب جديد من $teacherName',
      body: body.isEmpty ? 'لديك واجب أو ملاحظة جديدة' : body,
      data: {'section': section},
    );
  }

  static Future<void> bindFromGlobals({String? section}) async {
    final role = globalcurrentusertype;
    final name = globalcurrentusername;
    final branch = globalcurrentuserbranch;
    if (role.isEmpty || name.isEmpty || branch.isEmpty) return;
    await bindUser(role: role, name: name, branch: branch, section: section);
  }
}
