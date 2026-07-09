import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:flutter/foundation.dart';

import 'supervisor_session_cache.dart';

/// A user document located under `branches/{branch}/sections/{section}/...`.
class BranchUserRecord {
  final String section;
  final String docId;
  final Map<String, dynamic> data;

  const BranchUserRecord({
    required this.section,
    required this.docId,
    required this.data,
  });
}

/// Result of a branch-scoped login attempt.
class BranchLoginResult {
  final bool success;
  final String? section;
  final String? docId;
  final String? errorMessage;

  const BranchLoginResult._({
    required this.success,
    this.section,
    this.docId,
    this.errorMessage,
  });

  factory BranchLoginResult.ok(String section, {String? docId}) =>
      BranchLoginResult._(success: true, section: section, docId: docId);

  factory BranchLoginResult.notFound(String message) =>
      BranchLoginResult._(success: false, errorMessage: message);

  factory BranchLoginResult.wrongPassword() => BranchLoginResult._(
        success: false,
        errorMessage: 'كلمة المرور غير صحيحة',
      );
}

/// Finds a student or teacher by name within a single branch.
Future<BranchUserRecord?> findUserInBranch({
  required String branch,
  required String username,
  required String collection,
}) async {
  final viaGroup = await _findViaCollectionGroup(
    branch: branch,
    username: username,
    collection: collection,
  );
  if (viaGroup != null) return viaGroup;

  return _findViaParallelSections(
    branch: branch,
    username: username,
    collection: collection,
  );
}

Future<BranchUserRecord?> _findViaCollectionGroup({
  required String branch,
  required String username,
  required String collection,
}) async {
  try {
    final snapshot = await firestore.FirebaseFirestore.instance
        .collectionGroup(collection)
        .where('name', isEqualTo: username)
        .limit(15)
        .get();

    final prefix = 'branches/$branch/sections/';
    for (final doc in snapshot.docs) {
      final path = doc.reference.path;
      if (!path.startsWith(prefix)) continue;
      final remainder = path.substring(prefix.length);
      final section = remainder.split('/').first;
      if (section.isEmpty) continue;
      return BranchUserRecord(
        section: section,
        docId: doc.id,
        data: doc.data(),
      );
    }
  } catch (e) {
    debugPrint('Collection group lookup failed, using parallel fallback: $e');
  }
  return null;
}

Future<BranchUserRecord?> _findViaParallelSections({
  required String branch,
  required String username,
  required String collection,
}) async {
  final normalizedBranch = branch.trim();
  if (normalizedBranch.isEmpty) return null;

  final sectionsSnapshot = await firestore.FirebaseFirestore.instance
      .collection('branches')
      .doc(normalizedBranch)
      .collection('sections')
      .get();

  if (sectionsSnapshot.docs.isEmpty) return null;

  final sectionDocs = sectionsSnapshot.docs;
  for (var i = 0; i < sectionDocs.length; i += supervisorFetchConcurrency) {
    final chunk = sectionDocs.skip(i).take(supervisorFetchConcurrency);
    final matches = await Future.wait(
      chunk.map((sectionDoc) async {
        final sectionName = sectionDoc.id.trim();
        if (sectionName.isEmpty) return null;

        final query = await firestore.FirebaseFirestore.instance
            .collection('branches')
            .doc(normalizedBranch)
            .collection('sections')
            .doc(sectionName)
            .collection(collection)
            .where('name', isEqualTo: username)
            .limit(1)
            .get();

        if (query.docs.isEmpty) return null;
        final doc = query.docs.first;
        return BranchUserRecord(
          section: sectionName,
          docId: doc.id,
          data: doc.data(),
        );
      }),
    );

    for (final match in matches) {
      if (match != null) return match;
    }
  }
  return null;
}

Future<BranchLoginResult> verifyStudentLogin({
  required String branch,
  required String username,
  required String password,
}) async {
  final record = await findUserInBranch(
    branch: branch,
    username: username,
    collection: 'students',
  );
  if (record == null) {
    return BranchLoginResult.notFound('اسم الطالب غير موجود');
  }
  if (record.data['password']?.toString() != password) {
    return BranchLoginResult.wrongPassword();
  }
  return BranchLoginResult.ok(record.section, docId: record.docId);
}

Future<BranchLoginResult> verifyTeacherLogin({
  required String branch,
  required String username,
  required String password,
}) async {
  final record = await findUserInBranch(
    branch: branch,
    username: username,
    collection: 'teachers',
  );
  if (record == null) {
    return BranchLoginResult.notFound('اسم الأستاذ غير موجود');
  }
  if (record.data['password']?.toString() != password) {
    return BranchLoginResult.wrongPassword();
  }
  return BranchLoginResult.ok(record.section, docId: record.docId);
}
