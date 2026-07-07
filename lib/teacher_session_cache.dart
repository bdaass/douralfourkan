import 'static_classes.dart';

/// In-memory teacher dashboard cache for the current app session.
/// Avoids re-downloading from Firebase when returning to the teacher page.
class TeacherSessionCache {
  static final Map<String, Map<String, dynamic>> _store = {};
  static final Set<String> _gradesSyncedStudents = {};

  static String _key(String branch, String teacherName) =>
      '$branch::$teacherName';

  static String _gradeSyncKey(
    String branch,
    String teacherName,
    String studentId,
  ) =>
      '${_key(branch, teacherName)}::$studentId';

  static bool gradesSynced(
    String branch,
    String teacherName,
    String studentId,
  ) =>
      _gradesSyncedStudents.contains(
        _gradeSyncKey(branch, teacherName, studentId),
      );

  static void markGradesSynced(
    String branch,
    String teacherName,
    String studentId,
  ) {
    if (studentId.isEmpty) return;
    _gradesSyncedStudents.add(_gradeSyncKey(branch, teacherName, studentId));
  }

  static void invalidateGradesSynced(
    String branch,
    String teacherName,
    String studentId,
  ) {
    _gradesSyncedStudents.remove(_gradeSyncKey(branch, teacherName, studentId));
  }

  static void invalidateAllGradesForTeacher(
    String branch,
    String teacherName,
  ) {
    final prefix = '${_key(branch, teacherName)}::';
    _gradesSyncedStudents.removeWhere((key) => key.startsWith(prefix));
  }

  static Map<String, dynamic>? read(String branch, String teacherName) {
    final data = _store[_key(branch, teacherName)];
    if (data == null) return null;
    return _cloneEntry(data);
  }

  static void write(String branch, String teacherName, Map<String, dynamic> data) {
    _store[_key(branch, teacherName)] = _cloneEntry(data);
  }

  /// Replace one student in the cache with a deep copy (grades, homework, etc.).
  static void patchStudent(
    String branch,
    String teacherName,
    Student updated,
  ) {
    final data = _store[_key(branch, teacherName)];
    if (data == null) return;

    final students = data['studentsList'] as List<Student>?;
    if (students == null) return;

    final studentId = updated.studentInfo['studentID']?.toString() ?? '';
    final cloned = cloneStudent(updated);

    for (var i = 0; i < students.length; i++) {
      if (students[i].studentInfo['studentID']?.toString() != studentId) {
        continue;
      }
      students[i] = cloned;
      markGradesSynced(branch, teacherName, studentId);
      return;
    }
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
      students[i] = cloneStudent(Student(
        studentInfo: current.studentInfo,
        studentParts: parts != null
            ? deepCopyParts(parts)
            : current.studentParts,
        studentAttendances: current.studentAttendances,
        studentHomeworks: homeworks != null
            ? deepCopyJsonMap(homeworks)
            : current.studentHomeworks,
        studentRecap:
            recap != null ? deepCopyRecap(recap) : current.studentRecap,
      ));
      return;
    }
  }

  static void clear(String branch, String teacherName) {
    _store.remove(_key(branch, teacherName));
    invalidateAllGradesForTeacher(branch, teacherName);
  }

  static void clearAll() {
    _store.clear();
    _gradesSyncedStudents.clear();
  }

  static Student? findStudent(
    Map<String, dynamic>? cached,
    String studentId,
  ) {
    if (cached == null || studentId.isEmpty) return null;
    final list = cached['studentsList'] as List<Student>?;
    if (list == null) return null;
    for (final student in list) {
      final id = student.studentInfo['studentID']?.toString() ?? '';
      if (id == studentId) return student;
    }
    return null;
  }

  /// Latest in-session student (grades, recap, etc.) if cached.
  static Student? studentFromCache(
    String branch,
    String teacherName,
    String studentId,
  ) {
    return findStudent(read(branch, teacherName), studentId);
  }

  static Student cloneStudent(Student student) {
    return Student(
      studentInfo: Map<String, dynamic>.from(student.studentInfo),
      studentParts: deepCopyParts(student.studentParts),
      studentAttendances: deepCopyJsonMap(student.studentAttendances),
      studentHomeworks: deepCopyJsonMap(student.studentHomeworks),
      studentRecap: deepCopyRecap(student.studentRecap),
    );
  }

  static Map<String, dynamic> deepCopyParts(Map<String, dynamic> parts) {
    final copy = <String, dynamic>{};
    parts.forEach((partId, partVal) {
      if (partVal is! Map) {
        copy[partId] = partVal;
        return;
      }
      final partCopy = Map<String, dynamic>.from(partVal);
      final pages = partVal['pages'];
      if (pages is Map) {
        final pagesCopy = <String, dynamic>{};
        pages.forEach((pageId, pageVal) {
          if (pageVal is Map) {
            final pageCopy = Map<String, dynamic>.from(pageVal);
            final history = pageVal['studyHistory'];
            if (history is List) {
              pageCopy['studyHistory'] = List<dynamic>.from(history);
            }
            pagesCopy[pageId.toString()] = pageCopy;
          } else {
            pagesCopy[pageId.toString()] = pageVal;
          }
        });
        partCopy['pages'] = pagesCopy;
      }
      copy[partId] = partCopy;
    });
    return copy;
  }

  static Map<String, dynamic> deepCopyJsonMap(Map<String, dynamic> source) {
    final copy = <String, dynamic>{};
    source.forEach((key, value) {
      if (value is Map) {
        copy[key] = Map<String, dynamic>.from(
          value.map(
            (k, v) => MapEntry(
              k.toString(),
              v is Map ? Map<String, dynamic>.from(v) : v,
            ),
          ),
        );
      } else if (value is List) {
        copy[key] = List<dynamic>.from(value);
      } else {
        copy[key] = value;
      }
    });
    return copy;
  }

  static Map<String, dynamic> deepCopyRecap(Map<String, dynamic> recap) {
    final copy = <String, dynamic>{};
    recap.forEach((year, months) {
      if (months is Map) {
        copy[year] = Map<String, dynamic>.from(months);
      } else {
        copy[year] = months;
      }
    });
    return copy;
  }

  static Map<String, dynamic> _cloneEntry(Map<String, dynamic> data) {
    final students = data['studentsList'] as List<Student>? ?? [];
    return {
      'teacherInfo': Map<String, dynamic>.from(data['teacherInfo'] ?? {}),
      'studentsNames': List<String>.from(data['studentsNames'] ?? []),
      'studentsList': students.map(cloneStudent).toList(),
    };
  }
}

enum TeacherSyncMode { full, light, roster }
