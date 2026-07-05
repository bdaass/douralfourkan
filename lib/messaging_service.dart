import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import 'dart:math' show min;

import 'user_identity.dart';

/// In-app messages older than this are expired server-side and hidden client-side.
const int messageRetentionDays = 60;

class Announcement {
  final String id;
  final String senderRole;
  final String senderName;
  final String senderBranch;
  final List<String> targetRoles;
  final String targetBranch;
  final String? targetSection;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime expiresAt;

  const Announcement({
    required this.id,
    required this.senderRole,
    required this.senderName,
    required this.senderBranch,
    required this.targetRoles,
    required this.targetBranch,
    this.targetSection,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.expiresAt,
  });

  factory Announcement.fromDoc(
    firestore.DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final created = data['createdAt'];
    final expires = data['expiresAt'];
    return Announcement(
      id: doc.id,
      senderRole: data['senderRole']?.toString() ?? '',
      senderName: data['senderName']?.toString() ?? '',
      senderBranch: data['senderBranch']?.toString() ?? '',
      targetRoles: List<String>.from(data['targetRoles'] ?? const []),
      targetBranch: data['targetBranch']?.toString() ?? 'all',
      targetSection: data['targetSection']?.toString(),
      title: data['title']?.toString() ?? '',
      body: data['body']?.toString() ?? '',
      createdAt: created is firestore.Timestamp
          ? created.toDate()
          : DateTime.tryParse(created?.toString() ?? '') ?? DateTime.now(),
      expiresAt: expires is firestore.Timestamp
          ? expires.toDate()
          : DateTime.tryParse(expires?.toString() ?? '') ??
              DateTime.now().add(const Duration(days: messageRetentionDays)),
    );
  }

  String get audienceLabel {
    final roles = targetRoles.map(_roleLabel).join('، ');
    if (targetBranch == 'all') {
      return '$roles — جميع الفروع';
    }
    if (targetSection != null && targetSection!.isNotEmpty) {
      return '$roles — $targetBranch / $targetSection';
    }
    return '$roles — فرع $targetBranch';
  }

  static String _roleLabel(String role) {
    switch (role) {
      case 'student':
        return 'طلاب';
      case 'teacher':
        return 'معلمون';
      case 'supervisor':
        return 'مشرفون';
      case 'director':
        return 'مديرون';
      default:
        return role;
    }
  }
}

class InboxMessage {
  final Announcement announcement;
  final bool isRead;

  const InboxMessage({
    required this.announcement,
    required this.isRead,
  });

  bool get isUnread => !isRead;
}

class MessageTargetOption {
  final String id;
  final String label;
  final bool needsBranch;

  const MessageTargetOption({
    required this.id,
    required this.label,
    this.needsBranch = false,
  });
}

class MessagingService {
  static const _inboxLimit = 40;
  static final _db = firestore.FirebaseFirestore.instance;
  static final _announcements = _db.collection('announcements');
  static final _messageState = _db.collection('message_state');
  static final _deviceTokens = _db.collection('device_tokens');
  static final _userNotifications = _db.collection('user_notifications');

  static bool _deviceMatchesAudience(
    List<dynamic>? deviceKeys,
    List<String> targetKeys,
  ) {
    if (deviceKeys == null || targetKeys.isEmpty) return false;
    final normalized = deviceKeys.map((e) => e.toString()).toSet();
    return targetKeys.any(normalized.contains);
  }

  /// Writes per-user notification docs so Cloud Functions (or the in-app
  /// watcher) can deliver push notifications to matching devices.
  static Future<void> deliverPushToAudience({
    required List<String> audienceKeys,
    required String title,
    required String body,
    required String type,
    required String itemDocId,
    String? announcementId,
  }) async {
    if (audienceKeys.isEmpty) return;

    final matchedUserKeys = <String>{};
    for (var i = 0; i < audienceKeys.length; i += 10) {
      final chunk = audienceKeys.sublist(i, min(i + 10, audienceKeys.length));
      final snap = await _deviceTokens
          .where('audienceKeys', arrayContainsAny: chunk)
          .get();
      for (final doc in snap.docs) {
        if (_deviceMatchesAudience(doc.data()['audienceKeys'], audienceKeys)) {
          matchedUserKeys.add(doc.id);
        }
      }
    }

    if (matchedUserKeys.isEmpty) return;

    var batch = _db.batch();
    var batchCount = 0;
    for (final userKey in matchedUserKeys) {
      final itemRef =
          _userNotifications.doc(userKey).collection('items').doc(itemDocId);
      batch.set(
        itemRef,
        {
          'title': title.isEmpty
              ? (type == 'homework' ? 'واجب جديد' : 'رسالة جديدة')
              : title,
          'body': body,
          'type': type,
          'read': false,
          if (announcementId != null && announcementId.isNotEmpty)
            'announcementId': announcementId,
          'createdAt': firestore.FieldValue.serverTimestamp(),
        },
        firestore.SetOptions(merge: true),
      );
      batchCount++;
      if (batchCount >= 400) {
        await batch.commit();
        batch = _db.batch();
        batchCount = 0;
      }
    }
    if (batchCount > 0) await batch.commit();
  }

  static String userKey({
    required String role,
    required String name,
    required String branch,
  }) =>
      appUserKey(role: role, name: name, branch: branch);

  /// Stable token for branch/section names (FCM-safe, ASCII).
  static String stablePart(String value) {
    if (value.isEmpty) return 'x';
    if (value == 'all') return 'all';
    var h = 0;
    for (final c in value.codeUnits) {
      h = 0x1fffffff & (h + c);
      h = 0x1fffffff & (h + ((0x0007ffff & h) << 10));
      h ^= (h >> 6);
    }
    h = 0x1fffffff & (h + ((0x03ffffff & h) << 3));
    h ^= (h >> 11);
    h = 0x1fffffff & (h + ((0x00003fff & h) << 15));
    return h.toRadixString(36);
  }

  static String audienceKey({
    required String role,
    required String branch,
    String? section,
  }) {
    final r = stablePart(role);
    final b = stablePart(branch);
    if (section != null && section.isNotEmpty) {
      return 'r${r}_b${b}_s${stablePart(section)}';
    }
    return 'r${r}_b$b';
  }

  static List<String> inboxAudienceKeysForUser({
    required String role,
    required String branch,
    String? section,
  }) {
    final keys = <String>{
      audienceKey(role: role, branch: 'all'),
      audienceKey(role: role, branch: branch),
    };
    if (section != null && section.isNotEmpty) {
      keys.add(audienceKey(role: role, branch: branch, section: section));
    }
    return keys.toList();
  }

  static List<String> audienceKeysForTarget({
    required List<String> roles,
    required String branch,
    String? section,
  }) {
    final keys = <String>{};
    for (final role in roles) {
      if (section != null && section.isNotEmpty) {
        keys.add(audienceKey(role: role, branch: branch, section: section));
      } else if (branch == 'all') {
        keys.add(audienceKey(role: role, branch: 'all'));
      } else {
        keys.add(audienceKey(role: role, branch: branch));
      }
    }
    return keys.toList();
  }

  static bool _isActive(Announcement message) {
    return message.expiresAt.isAfter(DateTime.now());
  }

  static Set<String> _readIdsFromState(
    firestore.DocumentSnapshot<Map<String, dynamic>>? doc,
  ) {
    if (doc == null || !doc.exists) return {};
    final data = doc.data() ?? {};
    return (data['readIds'] as List? ?? const [])
        .map((e) => e.toString())
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  static Set<String> _hiddenIdsFromState(
    firestore.DocumentSnapshot<Map<String, dynamic>>? doc,
  ) {
    if (doc == null || !doc.exists) return {};
    final data = doc.data() ?? {};
    return (data['hiddenIds'] as List? ?? const [])
        .map((e) => e.toString())
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  static List<InboxMessage> _mergeInbox({
    required List<Announcement> announcements,
    required Set<String> readIds,
    required Set<String> hiddenIds,
  }) {
    return announcements
        .where(_isActive)
        .where((m) => !hiddenIds.contains(m.id))
        .map(
          (m) => InboxMessage(
            announcement: m,
            isRead: readIds.contains(m.id),
          ),
        )
        .toList();
  }

  static String _inboxCacheKey({
    required String userKey,
    required String role,
    required String branch,
    String? section,
  }) {
    final keys = inboxAudienceKeysForUser(
      role: role,
      branch: branch,
      section: section,
    )..sort();
    return '$userKey|${keys.join(',')}';
  }

  static final Map<String, Stream<List<InboxMessage>>> _inboxStreams = {};
  static final Map<String, List<InboxMessage>> _lastInbox = {};

  static Stream<List<InboxMessage>> _replayInboxStream(
    String cacheKey,
    Stream<List<InboxMessage>> source,
  ) {
    final last = _lastInbox[cacheKey];
    if (last == null) return source;
    return Stream<List<InboxMessage>>.multi((multi) {
      multi.add(List<InboxMessage>.from(last));
      final sub = source.listen(
        multi.add,
        onError: multi.addError,
        onDone: multi.close,
      );
      multi.onCancel = sub.cancel;
    });
  }

  static Stream<List<InboxMessage>> watchInbox({
    required String userKey,
    required String role,
    required String branch,
    String? section,
  }) {
    final cacheKey = _inboxCacheKey(
      userKey: userKey,
      role: role,
      branch: branch,
      section: section,
    );
    return _replayInboxStream(
      cacheKey,
      _inboxStreams.putIfAbsent(
        cacheKey,
        () => _createInboxStream(
          userKey: userKey,
          role: role,
          branch: branch,
          section: section,
        ),
      ),
    );
  }

  static Stream<List<InboxMessage>> _createInboxStream({
    required String userKey,
    required String role,
    required String branch,
    String? section,
  }) {
    final audienceKeys = inboxAudienceKeysForUser(
      role: role,
      branch: branch,
      section: section,
    );
    final stateRef = _messageState.doc(userKey);
    final cacheKey = _inboxCacheKey(
      userKey: userKey,
      role: role,
      branch: branch,
      section: section,
    );

    final controller = StreamController<List<InboxMessage>>.broadcast();
    firestore.QuerySnapshot<Map<String, dynamic>>? latestAnnouncements;
    firestore.DocumentSnapshot<Map<String, dynamic>>? latestState;

    void emit() {
      if (latestAnnouncements == null) return;
      final announcements =
          latestAnnouncements!.docs.map(Announcement.fromDoc).toList();
      final merged = _mergeInbox(
        announcements: announcements,
        readIds: _readIdsFromState(latestState),
        hiddenIds: _hiddenIdsFromState(latestState),
      );
      _lastInbox[cacheKey] = merged;
      if (!controller.isClosed) {
        controller.add(merged);
      }
    }

    final annQuery = _announcements
        .where('audienceKeys', arrayContainsAny: audienceKeys)
        .orderBy('createdAt', descending: true)
        .limit(_inboxLimit);

    Future<void> primeInbox() async {
      try {
        final results = await Future.wait([
          annQuery.get(),
          stateRef.get(),
        ]);
        latestAnnouncements =
            results[0] as firestore.QuerySnapshot<Map<String, dynamic>>;
        latestState =
            results[1] as firestore.DocumentSnapshot<Map<String, dynamic>>;
        emit();
      } catch (e) {
        if (!controller.isClosed) {
          _lastInbox[cacheKey] = const [];
          controller.add(const []);
        }
      }
    }

    unawaited(primeInbox());

    final annSub = annQuery.snapshots().listen(
      (snap) {
        latestAnnouncements = snap;
        emit();
      },
      onError: controller.addError,
    );

    final stateSub = stateRef.snapshots().listen(
      (snap) {
        latestState = snap;
        emit();
      },
      onError: controller.addError,
    );

    controller.onCancel = () async {
      _inboxStreams.remove(cacheKey);
      await annSub.cancel();
      await stateSub.cancel();
      if (!controller.isClosed) {
        await controller.close();
      }
    };

    return controller.stream;
  }

  static void clearInboxCache() {
    _inboxStreams.clear();
    _lastInbox.clear();
  }

  static Stream<int> watchUnreadCount({
    required String userKey,
    required String role,
    required String branch,
    String? section,
  }) {
    return watchInbox(
      userKey: userKey,
      role: role,
      branch: branch,
      section: section,
    ).map((items) => items.where((m) => m.isUnread).length);
  }

  static Stream<List<Announcement>> watchSent({
    required String role,
    required String senderName,
  }) {
    return _announcements
        .where('senderRole', isEqualTo: role)
        .where('senderName', isEqualTo: senderName)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(Announcement.fromDoc).toList());
  }

  static Future<void> markRead({
    required String announcementId,
    required String userKey,
  }) async {
    await _messageState.doc(userKey).set({
      'readIds': firestore.FieldValue.arrayUnion([announcementId]),
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    }, firestore.SetOptions(merge: true));
  }

  static Future<void> hideFromInbox({
    required String announcementId,
    required String userKey,
  }) async {
    await _messageState.doc(userKey).set({
      'hiddenIds': firestore.FieldValue.arrayUnion([announcementId]),
      'readIds': firestore.FieldValue.arrayUnion([announcementId]),
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    }, firestore.SetOptions(merge: true));
  }

  static List<MessageTargetOption> targetsForRole(String role) {
    switch (role) {
      case 'director':
        return const [
          MessageTargetOption(
            id: 'supervisors_branch',
            label: 'مشرفو فرع محدد',
            needsBranch: true,
          ),
          MessageTargetOption(
            id: 'teachers_branch',
            label: 'معلمو فرع محدد',
            needsBranch: true,
          ),
          MessageTargetOption(
            id: 'students_branch',
            label: 'طلاب فرع محدد',
            needsBranch: true,
          ),
          MessageTargetOption(
            id: 'everyone_branch',
            label: 'الجميع في فرع محدد',
            needsBranch: true,
          ),
          MessageTargetOption(id: 'supervisors_all', label: 'جميع المشرفين'),
          MessageTargetOption(id: 'teachers_all', label: 'جميع المعلمين'),
          MessageTargetOption(id: 'students_all', label: 'جميع الطلاب'),
          MessageTargetOption(id: 'everyone_all', label: 'الجميع — كل الفروع'),
        ];
      case 'supervisor':
        return const [
          MessageTargetOption(id: 'teachers_branch', label: 'معلمو الفرع'),
          MessageTargetOption(id: 'students_branch', label: 'طلاب الفرع'),
        ];
      case 'teacher':
        return const [
          MessageTargetOption(id: 'students_section', label: 'طلاب حلقتي'),
        ];
      default:
        return const [];
    }
  }

  static ({
    List<String> roles,
    String branch,
    String? section,
  }) resolveTarget({
    required String targetId,
    required String userBranch,
    String? userSection,
    String? selectedBranch,
  }) {
    final branch = selectedBranch ?? userBranch;
    switch (targetId) {
      case 'supervisors_branch':
      case 'supervisors_all':
        return (
          roles: ['supervisor'],
          branch: targetId.endsWith('_all') ? 'all' : branch,
          section: null,
        );
      case 'teachers_branch':
      case 'teachers_all':
        return (
          roles: ['teacher'],
          branch: targetId.endsWith('_all') ? 'all' : branch,
          section: null,
        );
      case 'students_branch':
      case 'students_all':
        return (
          roles: ['student'],
          branch: targetId.endsWith('_all') ? 'all' : branch,
          section: null,
        );
      case 'everyone_branch':
        return (
          roles: ['supervisor', 'teacher', 'student'],
          branch: branch,
          section: null,
        );
      case 'everyone_all':
        return (
          roles: ['supervisor', 'teacher', 'student'],
          branch: 'all',
          section: null,
        );
      case 'students_section':
        return (
          roles: ['student'],
          branch: userBranch,
          section: userSection,
        );
      default:
        return (roles: <String>[], branch: userBranch, section: null);
    }
  }

  static Future<void> sendAnnouncement({
    required String senderRole,
    required String senderName,
    required String senderBranch,
    required String targetId,
    required String title,
    required String body,
    String? userSection,
    String? selectedBranch,
  }) async {
    final target = resolveTarget(
      targetId: targetId,
      userBranch: senderBranch,
      userSection: userSection,
      selectedBranch: selectedBranch,
    );
    if (target.roles.isEmpty) {
      throw Exception('هدف الرسالة غير صالح');
    }

    final audienceKeys = audienceKeysForTarget(
      roles: target.roles,
      branch: target.branch,
      section: target.section,
    );

    final now = DateTime.now();
    final docRef = await _announcements.add({
      'senderRole': senderRole,
      'senderName': senderName,
      'senderBranch': senderBranch,
      'targetRoles': target.roles,
      'targetBranch': target.branch,
      if (target.section != null && target.section!.isNotEmpty)
        'targetSection': target.section,
      'audienceKeys': audienceKeys,
      'title': title.trim(),
      'body': body.trim(),
      'createdAt': firestore.Timestamp.fromDate(now),
      'expiresAt': firestore.Timestamp.fromDate(
        now.add(const Duration(days: messageRetentionDays)),
      ),
    });

    await deliverPushToAudience(
      audienceKeys: audienceKeys,
      title: title.trim(),
      body: body.trim(),
      type: 'message',
      itemDocId: 'msg_${docRef.id}',
      announcementId: docRef.id,
    );
  }

  /// Permanently deletes an announcement sent by the current user.
  static Future<void> deleteSentAnnouncement({
    required String announcementId,
    required String senderRole,
    required String senderName,
  }) async {
    final ref = _announcements.doc(announcementId);
    final doc = await ref.get();
    if (!doc.exists) {
      throw Exception('الرسالة غير موجودة');
    }

    final data = doc.data() ?? {};
    if (data['senderRole']?.toString() != senderRole ||
        data['senderName']?.toString() != senderName) {
      throw Exception('غير مصرح بحذف هذه الرسالة');
    }

    await ref.delete();
    clearInboxCache();
  }
}
