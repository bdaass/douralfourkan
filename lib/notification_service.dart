import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'messaging_service.dart';
import 'static_classes.dart';
import 'user_identity.dart';
import 'pages/messages_page.dart';
import 'pages/student_homeworks.dart';
import 'student_session_cache.dart';
import 'firebase_options.dart';

/// Top-level handler required by Firebase Messaging for background messages.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final title =
      message.notification?.title ?? message.data['title']?.toString() ?? '';
  final body =
      message.notification?.body ?? message.data['body']?.toString() ?? '';
  if (title.isEmpty && body.isEmpty) return;

  // When FCM includes a notification payload, Android already shows it.
  if (message.notification != null) return;

  final plugin = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  await plugin.initialize(
    const InitializationSettings(android: androidInit),
  );

  const channelId = 'flutterdour_default';
  const channelName = 'إشعارات دور الفرقان';
  await plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          importance: Importance.high,
        ),
      );

  final dedupeId = message.data['announcementId']?.toString().isNotEmpty == true
      ? message.data['announcementId'].toString()
      : message.data['itemId']?.toString().isNotEmpty == true
          ? message.data['itemId'].toString()
          : '${title.hashCode}_${body.hashCode}';

  await plugin.show(
    dedupeId.hashCode & 0x7fffffff,
    title.isEmpty ? 'إشعار جديد' : title,
    body,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    ),
    payload: message.data['type']?.toString() ?? 'message',
  );
}

class NotificationService {
  static final _db = firestore.FirebaseFirestore.instance;
  static final _messaging = FirebaseMessaging.instance;
  static final _local = FlutterLocalNotificationsPlugin();

  static const _channelId = 'flutterdour_default';
  static const _channelName = 'إشعارات دور الفرقان';

  static String? _boundUserKey;
  static String? _boundRole;
  static String? _boundName;
  static String? _boundBranch;
  static String? _boundSection;
  static StreamSubscription<String>? _tokenRefreshSubscription;
  static final Set<String> _shownInAppIds = {};
  static bool _initialized = false;
  static String? _pendingNotificationType;
  static StreamSubscription<firestore.QuerySnapshot<Map<String, dynamic>>>?
      _userNotificationSub;
  static StreamSubscription<firestore.QuerySnapshot<Map<String, dynamic>>>?
      _announcementSub;
  static final Set<String> _knownNotificationIds = {};
  static final Set<String> _knownAnnouncementIds = {};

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

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onOpenedFromTray);

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      final type = initialMessage.data['type']?.toString();
      if (type == 'message' || type == 'homework') {
        _pendingNotificationType = type;
      }
    }

    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen(_onTokenRefresh);
  }

  static Future<void> _onTokenRefresh(String newToken) async {
    final key = _boundUserKey;
    final role = _boundRole;
    final name = _boundName;
    final branch = _boundBranch;
    if (key == null || newToken.isEmpty || role == null || name == null || branch == null) {
      return;
    }

    try {
      await _db.collection('device_tokens').doc(key).set({
        'token': newToken,
        'role': role,
        'name': name,
        'branch': branch,
        if (_boundSection != null && _boundSection!.isNotEmpty)
          'section': _boundSection,
        'audienceKeys': MessagingService.inboxAudienceKeysForUser(
          role: role,
          branch: branch,
          section: _boundSection,
        ),
        'updatedAt': firestore.FieldValue.serverTimestamp(),
      }, firestore.SetOptions(merge: true));
    } catch (e) {
      debugPrint('FCM token refresh save failed: $e');
    }
  }

  static void _onNotificationTap(NotificationResponse response) {
    _handleNotificationPayload(response.payload);
  }

  /// Opens messages/homework if the app was launched from a notification tap.
  static void tryOpenPendingDestination() {
    final payload = _pendingNotificationType;
    if (payload == null) return;
    _pendingNotificationType = null;
    _handleNotificationPayload(payload);
  }

  static void _handleNotificationPayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    final role = _boundRole ?? globalcurrentusertype;
    final name = _boundName ?? globalcurrentusername;
    final branch = _boundBranch ?? globalcurrentuserbranch;
    if (role.isEmpty || name.isEmpty) {
      if (payload == 'message' || payload == 'homework') {
        _pendingNotificationType = payload;
      }
      return;
    }
    if (payload != 'message' && payload != 'homework') return;

    final nav = navigatorKey.currentState;
    if (nav == null) {
      _pendingNotificationType = payload;
      return;
    }

    if (payload == 'message') {
      final messageBranch = role == 'director' ? 'all' : branch;
      if (messageBranch.isEmpty) {
        _pendingNotificationType = payload;
        return;
      }
      var section = _boundSection;
      if (role == 'student' && (section == null || section.isEmpty)) {
        final cached = StudentSessionCache.read(branch, name);
        section = cached?['studentInfo']?['sectionName']?.toString();
      }
      nav.push(
        MaterialPageRoute(
          builder: (_) => MessagesPage(
            userRole: role,
            userName: name,
            branch: messageBranch,
            section: section,
          ),
        ),
      );
      return;
    }

    if (payload == 'homework' && role == 'student' && branch.isNotEmpty) {
      final cached = StudentSessionCache.read(branch, name);
      if (cached == null) return;

      final studentInfo = Map<String, dynamic>.from(cached['studentInfo'] ?? {});
      final studentHomeworks =
          Map<String, dynamic>.from(cached['studentHomeworks'] ?? {});
      if (studentInfo.isEmpty) return;

      final student = Student(
        studentInfo: studentInfo,
        studentParts: Map<String, dynamic>.from(cached['studentParts'] ?? {}),
        studentAttendances:
            Map<String, dynamic>.from(cached['studentAttendances'] ?? {}),
        studentHomeworks: studentHomeworks,
        studentRecap: {},
      );

      nav.push(
        MaterialPageRoute(
          builder: (_) => HomeworksPage(
            student: student,
            studentHomeworks: studentHomeworks,
          ),
        ),
      );
    }
  }

  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    // Foreground delivery is handled by Firestore watchers (announcements / homework).
    // FCM is only for background/killed when the OS displays the push.
  }

  static Future<void> _onOpenedFromTray(RemoteMessage message) async {
    _handleNotificationPayload(message.data['type']?.toString());
  }

  static Future<void> bindUser({
    required String role,
    required String name,
    required String branch,
    String? section,
  }) async {
    await init();

    _boundRole = role;
    _boundName = name;
    _boundBranch = branch;
    _boundSection = section;

    final key = userKey(role: role, name: name, branch: branch);
    if (_boundUserKey == key) {
      await _saveToken(role: role, name: name, branch: branch, section: section);
      _restartWatchers(
        userKey: key,
        role: role,
        branch: branch,
        section: section,
      );
      tryOpenPendingDestination();
      return;
    }

    await unbindUser();
    _boundUserKey = key;
    await _saveToken(role: role, name: name, branch: branch, section: section);
    _restartWatchers(
      userKey: key,
      role: role,
      branch: branch,
      section: section,
    );
    tryOpenPendingDestination();
  }

  static void _restartWatchers({
    required String userKey,
    required String role,
    required String branch,
    String? section,
  }) {
    _startNotificationWatcher(userKey);
    _startAnnouncementWatcher(role: role, branch: branch, section: section);
  }

  static void _processFirestoreNotificationChange(
    firestore.DocumentChange<Map<String, dynamic>> change,
    Set<String> knownIds,
    String defaultPayload,
  ) {
    if (change.type != firestore.DocumentChangeType.added &&
        change.type != firestore.DocumentChangeType.modified) {
      return;
    }

    final doc = change.doc;
    if (!knownIds.add(doc.id)) return;

    final data = doc.data();
    if (data == null || data['read'] == true) return;

    final type = data['type']?.toString() ?? defaultPayload;
    // Message pushes use the announcement watcher; skip duplicate queue items.
    if (type == 'message') return;

    unawaited(_showMessageNotification(
      dedupeId: doc.id,
      title: data['title']?.toString() ?? '',
      body: data['body']?.toString() ?? '',
      payload: type,
    ));
  }

  static void _primeKnownIds(
    firestore.QuerySnapshot<Map<String, dynamic>> snap,
    Set<String> knownIds,
  ) {
    for (final doc in snap.docs) {
      knownIds.add(doc.id);
    }
  }

  static void _startNotificationWatcher(String userKey) {
    if (kIsWeb) return;
    _userNotificationSub?.cancel();
    _knownNotificationIds.clear();

    var primed = false;
    _userNotificationSub = _db
        .collection('user_notifications')
        .doc(userKey)
        .collection('items')
        .orderBy('createdAt', descending: true)
        .limit(25)
        .snapshots()
        .listen(
      (snap) {
        if (!primed) {
          primed = true;
          _primeKnownIds(snap, _knownNotificationIds);
          return;
        }

        for (final change in snap.docChanges) {
          _processFirestoreNotificationChange(
            change,
            _knownNotificationIds,
            'message',
          );
        }
      },
      onError: (error) => debugPrint('Notification watcher error: $error'),
    );
  }

  static void _startAnnouncementWatcher({
    required String role,
    required String branch,
    String? section,
  }) {
    if (kIsWeb) return;
    _announcementSub?.cancel();
    _knownAnnouncementIds.clear();

    final audienceKeys = MessagingService.inboxAudienceKeysForUser(
      role: role,
      branch: branch,
      section: section,
    );
    if (audienceKeys.isEmpty) return;

    var primed = false;
    _announcementSub = _db
        .collection('announcements')
        .where('audienceKeys', arrayContainsAny: audienceKeys)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .listen(
      (snap) {
        if (!primed) {
          primed = true;
          _primeKnownIds(snap, _knownAnnouncementIds);
          return;
        }

        for (final change in snap.docChanges) {
          if (change.type != firestore.DocumentChangeType.added) continue;
          final doc = change.doc;
          if (!_knownAnnouncementIds.add(doc.id)) continue;

          final data = doc.data();
          if (data == null) continue;

          unawaited(_showMessageNotification(
            dedupeId: 'msg_${doc.id}',
            title: data['title']?.toString() ?? '',
            body: data['body']?.toString() ?? '',
            payload: 'message',
          ));
        }
      },
      onError: (error) => debugPrint('Announcement watcher error: $error'),
    );
  }

  /// Re-register FCM token and audience keys (e.g. after app resume).
  static Future<void> refreshRegistration({
    required String role,
    required String name,
    required String branch,
    String? section,
  }) async {
    if (_boundUserKey == null) return;
    await init();
    _boundRole = role;
    _boundName = name;
    _boundBranch = branch;
    _boundSection = section;
    await _saveToken(
      role: role,
      name: name,
      branch: branch,
      section: section,
    );
    if (_boundUserKey != null) {
      _restartWatchers(
        userKey: _boundUserKey!,
        role: role,
        branch: branch,
        section: section,
      );
    }
  }

  /// Refresh token using last bound session (app resume).
  static Future<void> refreshFromBoundSession() async {
    final role = _boundRole ?? globalcurrentusertype;
    final name = _boundName ?? globalcurrentusername;
    final branch = _boundBranch ?? globalcurrentuserbranch;
    if (role.isEmpty || name.isEmpty || branch.isEmpty) return;
    await refreshRegistration(
      role: role,
      name: name,
      branch: branch,
      section: _boundSection,
    );
  }

  static Future<void> unbindUser() async {
    final key = _boundUserKey;
    _boundUserKey = null;
    _boundRole = null;
    _boundName = null;
    _boundBranch = null;
    _boundSection = null;
    _shownInAppIds.clear();
    await _userNotificationSub?.cancel();
    _userNotificationSub = null;
    await _announcementSub?.cancel();
    _announcementSub = null;
    _knownNotificationIds.clear();
    _knownAnnouncementIds.clear();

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

  static Future<void> _showMessageNotification({
    required String dedupeId,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_shownInAppIds.add(dedupeId)) return;
    await _showLocal(
      dedupeId: dedupeId,
      title: title.isEmpty ? 'رسالة جديدة' : title,
      body: body,
      payload: payload,
    );
  }

  static Future<void> _showLocal({
    required String dedupeId,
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
      dedupeId.hashCode & 0x7fffffff,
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
    String? itemDocId,
  }) async {
    final key = userKey(role: role, name: name, branch: branch);
    final docId = itemDocId ??
        'item_${DateTime.now().microsecondsSinceEpoch}_${stablePart(name)}';
    await _db
        .collection('user_notifications')
        .doc(key)
        .collection('items')
        .doc(docId)
        .set({
      'title': title,
      'body': body,
      'type': type,
      'read': false,
      if (section != null && section.isNotEmpty) 'section': section,
      if (data != null) 'data': data,
      'createdAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  static String stablePart(String value) =>
      MessagingService.stablePart(value);

  static Future<void> notifyHomework({
    required String studentName,
    required String branch,
    required String section,
    required String teacherName,
    required String preview,
    String? studentId,
  }) async {
    final trimmed = preview.trim();
    final body =
        trimmed.length > 120 ? '${trimmed.substring(0, 120)}...' : trimmed;
    final date = DateTime.now().toIso8601String().split('T').first;
    final idSuffix = studentId?.trim().isNotEmpty == true
        ? studentId!.trim()
        : stablePart(studentName);
    final itemDocId =
        'homework_${date}_${idSuffix}_${DateTime.now().millisecondsSinceEpoch}';

    await notifyUser(
      role: 'student',
      name: studentName,
      branch: branch,
      section: section,
      type: 'homework',
      title: 'واجب جديد من $teacherName',
      body: body.isEmpty ? 'لديك واجب أو ملاحظة جديدة' : body,
      data: {'section': section},
      itemDocId: itemDocId,
    );
  }
}
