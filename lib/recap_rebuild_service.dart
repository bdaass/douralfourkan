import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:flutter/foundation.dart';

import 'common_functions.dart';
import 'supervisor_session_cache.dart';

/// Progress snapshot while rebuilding monthly recap from pages + attendance.
class RecapRebuildProgress {
  RecapRebuildProgress({
    this.students = 0,
    this.updated = 0,
    this.unchanged = 0,
    this.errors = 0,
    this.currentLabel = '',
    this.done = false,
  });

  int students;
  int updated;
  int unchanged;
  int errors;
  String currentLabel;
  bool done;

  RecapRebuildProgress copy() => RecapRebuildProgress(
        students: students,
        updated: updated,
        unchanged: unchanged,
        errors: errors,
        currentLabel: currentLabel,
        done: done,
      );
}

/// Build month string: N/R from page counts, P/A from daily attendance.
String buildRecapMonthFromPagesAndAttendance({
  required double nCount,
  required double rCount,
  required int present,
  required int absent,
}) {
  final n = _roundRecapCount(nCount);
  final r = _roundRecapCount(rCount);
  final withLevels = mergeLevelsIntoRecapMonth(null, n, r);
  return mergeAttendanceIntoRecapMonth(withLevels, present, absent);
}

double _roundRecapCount(double value) {
  if (value <= 0) return 0;
  return (value * 1000).round() / 1000;
}

/// Read-only parts+pages map (does not modify pages, no SQLite writes).
Future<Map<String, dynamic>> fetchPartsPagesReadOnly({
  required String branch,
  required String section,
  required String studentID,
}) async {
  final partsSnapshot = await firestore.FirebaseFirestore.instance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(section)
      .collection('students')
      .doc(studentID)
      .collection('parts')
      .get();

  if (partsSnapshot.docs.isEmpty) return {};

  final partsData = <String, dynamic>{};

  await mapConcurrent(
    partsSnapshot.docs,
    (partDoc) async {
      final pagesSnapshot = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('sections')
          .doc(section)
          .collection('students')
          .doc(studentID)
          .collection('parts')
          .doc(partDoc.id)
          .collection('pages')
          .get();

      final pages = <String, dynamic>{};
      for (final pageDoc in pagesSnapshot.docs) {
        final data = pageDoc.data();
        pages[pageDoc.id] = {
          'lastData': data['lastData'],
          'studyHistory': data['studyHistory'] ?? [],
          'pagenumber': data['pagenumber'],
          'toAya': data['toAya'],
        };
      }

      partsData[partDoc.id] = {
        'partID': partDoc.id,
        'pages': pages,
      };
    },
    concurrency: 4,
  );

  return partsData;
}

Future<Map<String, dynamic>> _fetchAttendanceYearMap({
  required String branch,
  required String section,
  required String studentID,
  required String year,
}) async {
  final snap = await firestore.FirebaseFirestore.instance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(section)
      .collection('students')
      .doc(studentID)
      .collection('attendance')
      .doc(year)
      .get();
  final data = snap.data();
  if (data == null) return {};
  return Map<String, dynamic>.from(data);
}

void _countPresentAbsentForMonth(
  Map<String, dynamic> attendanceYearMap,
  int month,
  void Function(int present, int absent) onCounted,
) {
  var present = 0;
  var absent = 0;
  attendanceYearMap.forEach((dayMonthKey, value) {
    final parts = dayMonthKey.toString().split('-');
    if (parts.length != 2) return;
    final recordMonth = int.tryParse(parts[1]);
    if (recordMonth != month) return;
    final isPresent =
        value == true || value.toString().toLowerCase() == 'true';
    if (isPresent) {
      present++;
    } else {
      absent++;
    }
  });
  onCounted(present, absent);
}

({double n, double r}) _levelsForYearMonth(
  Map<String, Map<String, Map<String, double>>> grouped,
  String year,
  String monthPadded,
) {
  final months = grouped[year];
  if (months == null) return (n: 0, r: 0);
  final counts = months[monthPadded] ??
      months[int.tryParse(monthPadded)?.toString() ?? monthPadded];
  if (counts == null) return (n: 0, r: 0);
  return (n: (counts['N'] ?? 0).toDouble(), r: (counts['R'] ?? 0).toDouble());
}

/// Rebuild `recap/{year}.{month}` for every student in Firestore.
///
/// - Reads pages + attendance only (never writes pages/attendance)
/// - Writes N/R from pages and P/A from teacher daily attendance
Future<RecapRebuildProgress> rebuildAllRecapsForMonth({
  required int year,
  required int month,
  void Function(RecapRebuildProgress progress)? onProgress,
  bool Function()? isCancelled,
}) async {
  final progress = RecapRebuildProgress();
  final yearStr = year.toString();
  final monthPadded = month.toString().padLeft(2, '0');
  final monthUnpadded = month.toString();

  void emit() => onProgress?.call(progress.copy());

  final branchesSnap =
      await firestore.FirebaseFirestore.instance.collection('branches').get();

  for (final branchDoc in branchesSnap.docs) {
    if (isCancelled?.call() == true) break;
    final branch = branchDoc.id;
    final sectionsSnap = await branchDoc.reference.collection('sections').get();

    for (final sectionDoc in sectionsSnap.docs) {
      if (isCancelled?.call() == true) break;
      final section = sectionDoc.id;
      final studentsSnap =
          await sectionDoc.reference.collection('students').get();

      await mapConcurrent(
        studentsSnap.docs,
        (studentDoc) async {
          if (isCancelled?.call() == true) return;
          final studentID = studentDoc.id;
          final studentName =
              studentDoc.data()['name']?.toString() ?? studentID;

          progress.students++;
          progress.currentLabel = '$branch / $section / $studentName';
          emit();

          try {
            final parts = await fetchPartsPagesReadOnly(
              branch: branch,
              section: section,
              studentID: studentID,
            );
            final grouped = getGroupedCounts(parts);
            final levels = _levelsForYearMonth(grouped, yearStr, monthPadded);

            final attendanceMap = await _fetchAttendanceYearMap(
              branch: branch,
              section: section,
              studentID: studentID,
              year: yearStr,
            );
            var present = 0;
            var absent = 0;
            _countPresentAbsentForMonth(attendanceMap, month, (p, a) {
              present = p;
              absent = a;
            });

            final nextValue = buildRecapMonthFromPagesAndAttendance(
              nCount: levels.n,
              rCount: levels.r,
              present: present,
              absent: absent,
            );

            final recapRef = firestore.FirebaseFirestore.instance
                .collection('branches')
                .doc(branch)
                .collection('sections')
                .doc(section)
                .collection('students')
                .doc(studentID)
                .collection('recap')
                .doc(yearStr);

            final existingSnap = await recapRef.get();
            final existingData = existingSnap.data() ?? {};
            final existingValue = existingData[monthPadded]?.toString() ??
                existingData[monthUnpadded]?.toString() ??
                '';

            if (existingValue == nextValue) {
              progress.unchanged++;
              emit();
              return;
            }

            if (nextValue.isEmpty) {
              final deletes = <String, dynamic>{};
              if (existingData.containsKey(monthPadded)) {
                deletes[monthPadded] = firestore.FieldValue.delete();
              }
              if (existingData.containsKey(monthUnpadded)) {
                deletes[monthUnpadded] = firestore.FieldValue.delete();
              }
              if (deletes.isNotEmpty) {
                await recapRef.set(deletes, firestore.SetOptions(merge: true));
                progress.updated++;
              } else {
                progress.unchanged++;
              }
            } else {
              final update = <String, dynamic>{monthPadded: nextValue};
              if (monthUnpadded != monthPadded &&
                  existingData.containsKey(monthUnpadded)) {
                update[monthUnpadded] = firestore.FieldValue.delete();
              }
              await recapRef.set(update, firestore.SetOptions(merge: true));
              progress.updated++;
            }
            emit();
          } catch (e, st) {
            progress.errors++;
            debugPrint(
              'rebuildAllRecapsForMonth failed for '
              '$branch/$section/$studentID: $e\n$st',
            );
            emit();
          }
        },
        concurrency: 4,
      );
    }
  }

  progress.done = true;
  progress.currentLabel = isCancelled?.call() == true ? 'تم الإلغاء' : 'اكتمل';
  emit();
  return progress;
}
