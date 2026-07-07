import 'common_functions.dart';
import 'grade_offline_sync.dart';
import 'static_classes.dart';

/// Describes a single page/surah change for optimistic UI updates.
class PageGradeLocalPatch {
  final String pageId;
  final String selectedDate;
  final String dateWithPrefix;
  final String? toAya;
  final String? pageNumber;

  const PageGradeLocalPatch({
    required this.pageId,
    required this.selectedDate,
    required this.dateWithPrefix,
    this.toAya,
    this.pageNumber,
  });
}

/// Monthly recap delta applied after a grade save.
class RecapMonthLocalPatch {
  final String year;
  final String month;
  final String norr;
  final double pageCount;
  final bool remove;

  const RecapMonthLocalPatch({
    required this.year,
    required this.month,
    required this.norr,
    required this.pageCount,
    this.remove = false,
  });
}

/// Bundle of local changes to apply immediately after Firestore write.
class GradeEditLocalPatch {
  final String partId;
  final List<PageGradeLocalPatch> pages;
  final RecapMonthLocalPatch? recap;
  final bool isDelete;

  const GradeEditLocalPatch({
    required this.partId,
    required this.pages,
    this.recap,
    this.isDelete = false,
  });
}

List<String> _studyHistoryList(dynamic raw) {
  if (raw is List) {
    return raw.map((e) => e.toString()).toList();
  }
  if (raw is String && raw.isNotEmpty) {
    return raw.split(',').where((e) => e.isNotEmpty).toList();
  }
  return [];
}

Map<String, dynamic> patchStudentPartsLocally(
  Map<String, dynamic> parts,
  GradeEditLocalPatch patch,
) {
  final partsCopy = Map<String, dynamic>.from(parts);
  final partEntry = Map<String, dynamic>.from(
    partsCopy[patch.partId] as Map<String, dynamic>? ?? {
      'partID': patch.partId,
      'pages': <String, dynamic>{},
    },
  );
  final pages = Map<String, dynamic>.from(
    partEntry['pages'] as Map<String, dynamic>? ?? {},
  );

  for (final pagePatch in patch.pages) {
    if (patch.isDelete) {
      final existing = pages[pagePatch.pageId];
      if (existing is! Map) continue;

      final target = GradeOfflineSync.fromPendingEntry(pagePatch.dateWithPrefix);
      final studyHistory = _studyHistoryList(existing['studyHistory'])
        ..removeWhere(
          (entry) => GradeOfflineSync.fromPendingEntry(entry) == target,
        );

      if (studyHistory.isEmpty) {
        pages.remove(pagePatch.pageId);
      } else {
        final pageData = Map<String, dynamic>.from(existing);
        pageData['studyHistory'] = studyHistory;
        final lastEntry = studyHistory.last;
        final prefixEnd = lastEntry.indexOf('-');
        if (prefixEnd >= 0 && prefixEnd < lastEntry.length - 1) {
          pageData['lastData'] = lastEntry.substring(prefixEnd + 1);
        }
        pages[pagePatch.pageId] = pageData;
      }
      continue;
    }

    final existing = pages[pagePatch.pageId];
    final studyHistory = existing is Map
        ? _studyHistoryList(existing['studyHistory'])
        : <String>[];

    if (!studyHistory.contains(pagePatch.dateWithPrefix)) {
      studyHistory.add(pagePatch.dateWithPrefix);
    }

    final pageData = <String, dynamic>{
      'lastData': pagePatch.selectedDate,
      'studyHistory': List<String>.from(studyHistory),
    };
    if (pagePatch.toAya != null) pageData['toAya'] = pagePatch.toAya;
    if (pagePatch.pageNumber != null) {
      pageData['pagenumber'] = pagePatch.pageNumber;
    }
    pages[pagePatch.pageId] = pageData;
  }

  partEntry['pages'] = pages;
  partEntry['partID'] = patch.partId;
  partsCopy[patch.partId] = partEntry;
  return partsCopy;
}

Map<String, dynamic> patchStudentRecapLocally(
  Map<String, dynamic> recap,
  RecapMonthLocalPatch patch,
) {
  final recapCopy = Map<String, dynamic>.from(recap);
  final yearMap = Map<String, dynamic>.from(
    recapCopy[patch.year] as Map<String, dynamic>? ?? {},
  );

  final monthKey = patch.month;
  final existing = yearMap[monthKey]?.toString() ?? '';

  if (existing.isEmpty || existing == 'null') {
    if (patch.remove) {
      yearMap.remove(monthKey);
    } else {
      yearMap[monthKey] = '${patch.norr}-${patch.pageCount}';
    }
  } else {
    yearMap[monthKey] = updateRecapstringOneMonth(
      existing,
      patch.pageCount,
      patch.norr,
      patch.remove,
    );
  }

  recapCopy[patch.year] = yearMap;
  return recapCopy;
}

Student applyGradeEditPatch(Student student, GradeEditLocalPatch patch) {
  var parts = patchStudentPartsLocally(student.studentParts, patch);
  var recap = student.studentRecap;
  if (patch.recap != null) {
    recap = patchStudentRecapLocally(recap, patch.recap!);
  }
  return Student(
    studentInfo: Map<String, dynamic>.from(student.studentInfo),
    studentParts: parts,
    studentAttendances: Map<String, dynamic>.from(student.studentAttendances),
    studentHomeworks: Map<String, dynamic>.from(student.studentHomeworks),
    studentRecap: recap,
  );
}

bool serverPartPagesCoverLocal(
  Map<String, dynamic> localPages,
  Map<String, dynamic> serverPages,
) {
  for (final entry in localPages.entries) {
    final localPage = entry.value;
    if (localPage is! Map) continue;
    final localHistory = _studyHistoryList(localPage['studyHistory']);
    if (localHistory.isEmpty) continue;

    final serverPage = serverPages[entry.key];
    if (serverPage is! Map) return false;
    final serverHistory = _studyHistoryList(serverPage['studyHistory']);
    for (final item in localHistory) {
      if (!serverHistory.contains(item)) return false;
    }
  }
  return true;
}
