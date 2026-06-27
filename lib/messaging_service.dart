import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';

import 'notification_service.dart';
import 'user_identity.dart';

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

  factory Announcement.fromDoc(firestore.DocumentSnapshot<Map<String, dynamic>> doc) {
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
              DateTime.now().add(const Duration(days: 365)),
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
  static const _retentionDays = 365;
  static final _db = firestore.FirebaseFirestore.instance;
  static final _announcements = _db.collection('announcements');
  static final _reads = _db.collection('announcement_reads');

  static String userKey({
    required String role,
    required String name,
    required String branch,
  }) =>
      appUserKey(role: role, name: name, branch: branch);

  static bool matchesRecipient(
    Announcement message, {
    required String role,
    required String branch,
    String? section,
  }) {
    if (message.expiresAt.isBefore(DateTime.now())) return false;
    if (!message.targetRoles.contains(role)) return false;
    if (message.targetBranch != 'all' && message.targetBranch != branch) {
      return false;
    }
    final targetSection = message.targetSection;
    if (targetSection != null && targetSection.isNotEmpty) {
      if (section == null || section.isEmpty || targetSection != section) {
        return false;
      }
    }
    return true;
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

  static Stream<List<Announcement>> watchInbox({
    required String role,
    required String branch,
    String? section,
  }) {
    return _announcements
        .where(
          'expiresAt',
          isGreaterThan: firestore.Timestamp.fromDate(DateTime.now()),
        )
        .orderBy('expiresAt')
        .orderBy('createdAt', descending: true)
        .limit(250)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(Announcement.fromDoc)
              .where(
                (m) => matchesRecipient(
                  m,
                  role: role,
                  branch: branch,
                  section: section,
                ),
              )
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  static Stream<List<Announcement>> watchSent({
    required String role,
    required String senderName,
  }) {
    return _announcements
        .where('senderRole', isEqualTo: role)
        .where('senderName', isEqualTo: senderName)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map(Announcement.fromDoc).toList());
  }

  static Stream<Set<String>> watchReadIds(String userKey) {
    return _reads
        .where('userKey', isEqualTo: userKey)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => d.data()['announcementId']?.toString() ?? '')
              .where((id) => id.isNotEmpty)
              .toSet(),
        );
  }

  static Future<void> markRead({
    required String announcementId,
    required String userKey,
  }) async {
    await _reads.doc('${userKey}__$announcementId').set({
      'userKey': userKey,
      'announcementId': announcementId,
      'readAt': firestore.FieldValue.serverTimestamp(),
    });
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

    final now = DateTime.now();
    await _announcements.add({
      'senderRole': senderRole,
      'senderName': senderName,
      'senderBranch': senderBranch,
      'targetRoles': target.roles,
      'targetBranch': target.branch,
      if (target.section != null && target.section!.isNotEmpty)
        'targetSection': target.section,
      'title': title.trim(),
      'body': body.trim(),
      'createdAt': firestore.Timestamp.fromDate(now),
      'expiresAt': firestore.Timestamp.fromDate(
        now.add(const Duration(days: _retentionDays)),
      ),
    });

    // Notifications are delivered by the Cloud Function on announcement create.
    // Fire-and-forget fallback if functions are not deployed yet.
    final preview = body.trim();
    final shortBody = preview.length > 100
        ? '${preview.substring(0, 100)}...'
        : preview;
    unawaited(
      NotificationService.notifyMessageBroadcast(
        title: title.trim(),
        body: shortBody.isEmpty ? 'رسالة جديدة' : shortBody,
        targetRoles: target.roles,
        targetBranch: target.branch,
        targetSection: target.section,
        senderName: senderName,
      ),
    );
  }

  static Future<void> purgeExpired() async {
    final snap = await _announcements
        .where(
          'expiresAt',
          isLessThan: firestore.Timestamp.fromDate(DateTime.now()),
        )
        .limit(200)
        .get();

    if (snap.docs.isEmpty) return;

    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();

    final readSnap = await _reads.limit(500).get();
    final readBatch = _db.batch();
    var readDeletes = 0;
    for (final doc in readSnap.docs) {
      final announcementId = doc.data()['announcementId']?.toString() ?? '';
      if (announcementId.isEmpty) continue;
      final stillExists = await _announcements.doc(announcementId).get();
      if (!stillExists.exists) {
        readBatch.delete(doc.reference);
        readDeletes++;
        if (readDeletes >= 400) break;
      }
    }
    if (readDeletes > 0) {
      await readBatch.commit();
    }
  }
}
