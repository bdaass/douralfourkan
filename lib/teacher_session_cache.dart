import 'static_classes.dart';

/// In-memory teacher dashboard cache for the current app session.
/// Avoids re-downloading from Firebase when returning to the teacher page.
class TeacherSessionCache {
  static final Map<String, Map<String, dynamic>> _store = {};

  static String _key(String branch, String teacherName) =>
      '$branch::$teacherName';

  static Map<String, dynamic>? read(String branch, String teacherName) {
    final data = _store[_key(branch, teacherName)];
    if (data == null) return null;
    return _cloneEntry(data);
  }

  static void write(String branch, String teacherName, Map<String, dynamic> data) {
    _store[_key(branch, teacherName)] = _cloneEntry(data);
  }

  static void patchStudentData(
    String branch,
    String teacherName,
    String studentId, {
    Map<String, dynamic>? parts,
    Map<String, dynamic>? homeworks,
    Map<String, dynamic>? recap,
  }) {
    final data = _store[_key(branch, teacherName)];
    if (data == null) return;

    final students = data['studentsList'] as List<Student>?;
    if (students == null) return;

    for (var i = 0; i < students.length; i++) {
      if (students[i].studentInfo['studentID']?.toString() != studentId) {
        continue;
      }
      final current = students[i];
      students[i] = Student(
        studentInfo: current.studentInfo,
        studentParts: parts ?? current.studentParts,
        studentAttendances: current.studentAttendances,
        studentHomeworks: homeworks ?? current.studentHomeworks,
        studentRecap: recap ?? current.studentRecap,
      );
      break;
    }
  }

  static void clear(String branch, String teacherName) {
    _store.remove(_key(branch, teacherName));
  }

  static void clearAll() => _store.clear();

  static Student? findStudent(
    Map<String, dynamic>? cached,
    String studentId,
  ) {
    if (cached == null) return null;
    final list = cached['studentsList'] as List<Student>?;
    if (list == null) return null;
    for (final student in list) {
      if (student.studentInfo['studentID'] == studentId) return student;
    }
    return null;
  }

  static Map<String, dynamic> _cloneEntry(Map<String, dynamic> data) {
    final students = data['studentsList'] as List<Student>? ?? [];
    return {
      'teacherInfo': Map<String, dynamic>.from(data['teacherInfo'] ?? {}),
      'studentsNames': List<String>.from(data['studentsNames'] ?? []),
      'studentsList': List<Student>.from(students),
    };
  }
}

enum TeacherSyncMode { full, light, roster }
