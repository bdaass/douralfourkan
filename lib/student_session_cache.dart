import 'static_classes.dart';

enum StudentSyncMode { full, light }

/// In-memory student dashboard cache for the current app session.
class StudentSessionCache {
  static final Map<String, Map<String, dynamic>> _store = {};

  static String _key(String branch, String studentName) =>
      '$branch::$studentName';

  static Map<String, dynamic>? read(String branch, String studentName) {
    final data = _store[_key(branch, studentName)];
    if (data == null) return null;
    return _cloneEntry(data);
  }

  static void write(
    String branch,
    String studentName,
    Map<String, dynamic> data,
  ) {
    _store[_key(branch, studentName)] = _cloneEntry(data);
  }

  static void clear(String branch, String studentName) {
    _store.remove(_key(branch, studentName));
  }

  static void clearAll() => _store.clear();

  static void patchFromStudent(
    String branch,
    String studentName,
    Student student,
  ) {
    write(branch, studentName, {
      'studentInfo': student.studentInfo,
      'studentParts': student.studentParts,
      'studentAttendances': student.studentAttendances,
      'studentHomeworks': student.studentHomeworks,
    });
  }

  static Map<String, dynamic> _cloneEntry(Map<String, dynamic> data) {
    return {
      'studentInfo': Map<String, dynamic>.from(data['studentInfo'] ?? {}),
      'studentParts': Map<String, dynamic>.from(data['studentParts'] ?? {}),
      'studentAttendances':
          Map<String, dynamic>.from(data['studentAttendances'] ?? {}),
      'studentHomeworks':
          Map<String, dynamic>.from(data['studentHomeworks'] ?? {}),
    };
  }

  static Student? toStudent(Map<String, dynamic>? data) {
    if (data == null || (data['studentInfo'] as Map?)?.isEmpty != false) {
      return null;
    }
    return Student(
      studentInfo: Map<String, dynamic>.from(data['studentInfo'] ?? {}),
      studentParts: Map<String, dynamic>.from(data['studentParts'] ?? {}),
      studentAttendances:
          Map<String, dynamic>.from(data['studentAttendances'] ?? {}),
      studentHomeworks:
          Map<String, dynamic>.from(data['studentHomeworks'] ?? {}),
      studentRecap: {},
    );
  }
}
