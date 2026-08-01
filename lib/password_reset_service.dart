import 'package:cloud_firestore/cloud_firestore.dart' as firestore;

/// Resets role passwords to equal the account username (`name` field).
class PasswordResetService {
  static firestore.FirebaseFirestore get _db => firestore.FirebaseFirestore.instance;

  static bool _isValid(String value) =>
      value.trim().isNotEmpty && !value.trim().contains('/');

  /// Sets a student's Firestore `password` to their `name` (username).
  static Future<String?> resetStudentPasswordToUsername({
    required String branch,
    required String section,
    required String studentName,
    String? studentDocId,
  }) async {
    final normalizedBranch = branch.trim();
    final normalizedSection = section.trim();
    final name = studentName.trim();

    if (!_isValid(normalizedBranch)) return 'اسم الفرع مطلوب';
    if (!_isValid(normalizedSection)) return 'اسم الحلقة مطلوب';
    if (name.isEmpty) return 'اسم الطالب مطلوب';

    final studentsRef = _db
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(normalizedSection)
        .collection('students');

    firestore.DocumentReference<Map<String, dynamic>>? docRef;
    Map<String, dynamic>? data;

    final id = studentDocId?.trim() ?? '';
    if (id.isNotEmpty) {
      final doc = await studentsRef.doc(id).get();
      if (!doc.exists) return 'لم يتم العثور على الطالب "$name".';
      docRef = doc.reference;
      data = doc.data();
    } else {
      final snapshot =
          await studentsRef.where('name', isEqualTo: name).limit(1).get();
      if (snapshot.docs.isEmpty) {
        return 'لم يتم العثور على الطالب "$name".';
      }
      final doc = snapshot.docs.first;
      docRef = doc.reference;
      data = doc.data();
    }

    final username = data?['name']?.toString().trim() ?? name;
    if (username.isEmpty) return 'اسم الطالب غير صالح';

    await docRef.update({'password': username});
    return null;
  }

  /// Sets a teacher's Firestore `password` to their `name` (username).
  static Future<String?> resetTeacherPasswordToUsername({
    required String branch,
    required String section,
    required String teacherName,
    String? teacherDocId,
  }) async {
    final normalizedBranch = branch.trim();
    final normalizedSection = section.trim();
    final name = teacherName.trim();

    if (!_isValid(normalizedBranch)) return 'اسم الفرع مطلوب';
    if (!_isValid(normalizedSection)) return 'اسم الحلقة مطلوب';
    if (name.isEmpty) return 'اسم المعلم مطلوب';

    final teachersRef = _db
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(normalizedSection)
        .collection('teachers');

    firestore.DocumentReference<Map<String, dynamic>>? docRef;
    Map<String, dynamic>? data;

    final id = teacherDocId?.trim() ?? '';
    if (id.isNotEmpty) {
      final doc = await teachersRef.doc(id).get();
      if (!doc.exists) return 'لم يتم العثور على المعلم "$name".';
      docRef = doc.reference;
      data = doc.data();
    } else {
      final snapshot =
          await teachersRef.where('name', isEqualTo: name).limit(1).get();
      if (snapshot.docs.isEmpty) {
        return 'لم يتم العثور على المعلم "$name".';
      }
      final doc = snapshot.docs.first;
      docRef = doc.reference;
      data = doc.data();
    }

    final username = data?['name']?.toString().trim() ?? name;
    if (username.isEmpty) return 'اسم المعلم غير صالح';

    await docRef.update({'password': username});
    return null;
  }
}
