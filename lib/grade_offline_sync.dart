import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'SQLITE.dart';
import 'common_functions.dart';
import 'grade_local_patch.dart';
import 'static_classes.dart';
import 'teacher_session_cache.dart';

/// Local-only prefix on studyHistory entries until Firestore sync completes.
class GradeOfflineSync {
  GradeOfflineSync._();

  static const pendingMarker = '~';
  static StreamSubscription<ConnectivityResult>? _connectivitySub;
  static final ValueNotifier<int> pendingCount = ValueNotifier(0);
  static final ValueNotifier<Set<String>> syncedStudentIds =
      ValueNotifier<Set<String>>({});

  static void init() {
    if (kIsWeb) return;
    _connectivitySub?.cancel();
    _connectivitySub = Connectivity().onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none) {
        unawaited(syncAll());
      }
    });
    unawaited(refreshPendingCount());
  }

  static void dispose() {
    _connectivitySub?.cancel();
    _connectivitySub = null;
  }

  static bool isPendingEntry(String entry) =>
      entry.startsWith(pendingMarker);

  static String toPendingEntry(String dateWithPrefix) {
    if (isPendingEntry(dateWithPrefix)) return dateWithPrefix;
    return '$pendingMarker$dateWithPrefix';
  }

  static String fromPendingEntry(String entry) {
    if (isPendingEntry(entry)) {
      return entry.substring(pendingMarker.length);
    }
    return entry;
  }

  static String pendingNorr(String dateWithPrefix) {
    final normalized = fromPendingEntry(dateWithPrefix);
    return normalized.split('-').first;
  }

  static bool isAmmaTabarakPart(String partId) =>
      partId == 'AMMA' || partId == 'TABARAK';

  static int surahAyatCount(String partId, String suratName) {
    final items =
        partId == 'AMMA' ? AMMAItem().items : TABARAKItem().items;
    for (final item in items) {
      final parts = item.split('-');
      if (parts.isNotEmpty && parts[0] == suratName) {
        return int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
      }
    }
    return 0;
  }

  static Student normalizeStudent(Student student) {
    return Student(
      studentInfo: Map<String, dynamic>.from(student.studentInfo),
      studentParts: normalizePartsMap(student.studentParts),
      studentAttendances:
          Map<String, dynamic>.from(student.studentAttendances),
      studentHomeworks: Map<String, dynamic>.from(student.studentHomeworks),
      studentRecap: Map<String, dynamic>.from(student.studentRecap),
    );
  }

  static Future<Map<String, dynamic>> loadStudentPartsFromSqlite(
    String studentId,
  ) async {
    if (kIsWeb || studentId.isEmpty) return {};

    final partsRecords = await sqlDatabaseHelper.getStudentParts(studentId);
    if (partsRecords.isEmpty) return {};

    final partsMap = <String, dynamic>{};
    for (final part in partsRecords) {
      final partID = part['partID']?.toString() ?? '';
      if (partID.isEmpty) continue;
      final pages = await sqlDatabaseHelper.getPagesForPart(studentId, partID);
      final pagesMap = <String, dynamic>{};
      for (final page in pages) {
        final pageID = page['pageID']?.toString() ?? '';
        if (pageID.isEmpty) continue;
        final history = _historyList(page['studyHistory'])
            .map(fromPendingEntry)
            .toList();
        pagesMap[pageID] = {
          'pageID': pageID,
          'lastData': page['lastData']?.toString() ?? '',
          'pagenumber': page['pagenumber']?.toString() ?? pageID,
          'toAya': page['toAya']?.toString() ?? '',
          'studyHistory': history,
        };
      }
      partsMap[partID] = {'partID': partID, 'pages': pagesMap};
    }
    return normalizePartsMap(partsMap);
  }

  static Future<void> patchTeacherCacheStudent({
    required String branch,
    required String teacherName,
    required String studentId,
    required Map<String, dynamic> parts,
  }) async {
    if (parts.isEmpty) return;
    final cached = TeacherSessionCache.read(branch, teacherName);
    final existing = TeacherSessionCache.findStudent(cached, studentId);
    if (existing == null) return;

    TeacherSessionCache.patchStudent(
      branch,
      teacherName,
      Student(
        studentInfo: Map<String, dynamic>.from(existing.studentInfo),
        studentParts: parts,
        studentAttendances:
            Map<String, dynamic>.from(existing.studentAttendances),
        studentHomeworks: Map<String, dynamic>.from(existing.studentHomeworks),
        studentRecap: Map<String, dynamic>.from(existing.studentRecap),
      ),
    );
  }

  static Future<void> refreshPendingCount() async {
    if (kIsWeb) {
      pendingCount.value = 0;
      return;
    }
    pendingCount.value = await sqlDatabaseHelper.countPendingGradeOps();
  }

  static Future<GradeEditLocalPatch?> buildOfflineAddPatch({
    required String partId,
    required String selectedDate,
    required String selectedType,
    required List<String> pageIds,
    double pageCountPerPage = 1.0,
    Map<String, PageGradeLocalPatch>? pageDetails,
    double? forcedRecapTotal,
  }) async {
    if (pageIds.isEmpty) return null;

    final norr = selectedType == 'AddNew' ? 'N' : 'R';
    final dateWithPrefix = toPendingEntry('$norr-$selectedDate');
    final dateParts = selectedDate.split('-');
    var recapTotal = 0.0;
    final pagePatches = <PageGradeLocalPatch>[];

    for (final pageId in pageIds) {
      final detail = pageDetails?[pageId];
      pagePatches.add(
        detail ??
            PageGradeLocalPatch(
              pageId: pageId,
              selectedDate: selectedDate,
              dateWithPrefix: dateWithPrefix,
            ),
      );
      recapTotal += detail != null
          ? (double.tryParse(detail.pageNumber ?? '') ?? pageCountPerPage)
          : pageCountPerPage;
    }

    final recapValue = forcedRecapTotal ?? recapTotal;

    return GradeEditLocalPatch(
      partId: partId,
      pages: pagePatches,
      recap: dateParts.length >= 2 && recapValue > 0
          ? RecapMonthLocalPatch(
              year: dateParts[0],
              month: dateParts[1],
              norr: norr,
              pageCount: recapValue,
            )
          : null,
    );
  }

  static Future<GradeEditLocalPatch?> enqueueAdd({
    required String branch,
    required String section,
    required String studentId,
    required String partId,
    required String selectedDate,
    required String selectedType,
    required List<String> pageIds,
    double pageCountPerPage = 1.0,
    String? toAya,
    String? pageNumber,
    double recapPageCount = 0,
  }) async {
    if (kIsWeb || pageIds.isEmpty) return null;

    final norr = selectedType == 'AddNew' ? 'N' : 'R';
    final dateWithPrefix = toPendingEntry('$norr-$selectedDate');
    final pageDetails = <String, PageGradeLocalPatch>{};

    for (final pageId in pageIds) {
      final recapContribution = isAmmaTabarakPart(partId)
          ? (recapPageCount > 0
              ? recapPageCount
              : double.tryParse(pageNumber ?? '') ?? 0)
          : pageCountPerPage;

      await sqlDatabaseHelper.insertPendingGradeOp({
        'studentID': studentId,
        'branch': branch,
        'section': section,
        'partID': partId,
        'pageID': pageId,
        'opType': 'add',
        'norr': norr,
        'selectedDate': selectedDate,
        'pageCount': recapContribution > 0 ? recapContribution : pageCountPerPage,
        if (toAya != null) 'toAya': toAya,
        if (pageNumber != null) 'pagenumber': pageNumber,
      });

      pageDetails[pageId] = PageGradeLocalPatch(
        pageId: pageId,
        selectedDate: selectedDate,
        dateWithPrefix: dateWithPrefix,
        toAya: toAya,
        pageNumber: pageNumber,
      );
    }
    await refreshPendingCount();
    return buildOfflineAddPatch(
      partId: partId,
      selectedDate: selectedDate,
      selectedType: selectedType,
      pageIds: pageIds,
      pageCountPerPage: pageCountPerPage,
      pageDetails: pageDetails.isEmpty ? null : pageDetails,
      forcedRecapTotal: isAmmaTabarakPart(partId) ? recapPageCount : null,
    );
  }

  static Future<GradeEditLocalPatch?> enqueueAmmaTabarakBulk({
    required String branch,
    required String section,
    required String studentId,
    required String partId,
    required String selectedDate,
    required String selectedType,
    required List<String> itemSpecs,
  }) async {
    if (kIsWeb || itemSpecs.isEmpty) return null;

    final norr = selectedType == 'AddNew' ? 'N' : 'R';
    final dateWithPrefix = toPendingEntry('$norr-$selectedDate');
    final dateParts = selectedDate.split('-');
    final pagePatches = <PageGradeLocalPatch>[];
    var totalRecap = 0.0;

    for (final item in itemSpecs) {
      final parts = item.split('-');
      if (parts.length < 3) continue;
      final suratName = parts[0];
      final toAya = parts[1];
      final pageNumber = parts[2];
      final pageCount = double.tryParse(pageNumber) ?? 1.0;

      await sqlDatabaseHelper.insertPendingGradeOp({
        'studentID': studentId,
        'branch': branch,
        'section': section,
        'partID': partId,
        'pageID': suratName,
        'opType': 'add',
        'norr': norr,
        'selectedDate': selectedDate,
        'pageCount': pageCount,
        'toAya': toAya,
        'pagenumber': pageNumber,
      });

      pagePatches.add(
        PageGradeLocalPatch(
          pageId: suratName,
          selectedDate: selectedDate,
          dateWithPrefix: dateWithPrefix,
          toAya: toAya,
          pageNumber: pageNumber,
        ),
      );
      totalRecap += pageCount;
    }

    if (pagePatches.isEmpty) return null;
    await refreshPendingCount();

    return GradeEditLocalPatch(
      partId: partId,
      pages: pagePatches,
      recap: dateParts.length >= 2
          ? RecapMonthLocalPatch(
              year: dateParts[0],
              month: dateParts[1],
              norr: norr,
              pageCount: totalRecap,
            )
          : null,
    );
  }

  static Future<bool> enqueueDelete({
    required String branch,
    required String section,
    required String studentId,
    required String partId,
    required String pageId,
    required String selectedDate,
    required String dateWithPrefix,
    required double pageCount,
  }) async {
    if (kIsWeb) return false;

    if (isPendingEntry(dateWithPrefix)) {
      final norr = pendingNorr(dateWithPrefix);
      await sqlDatabaseHelper.deletePendingGradeOp(
        studentID: studentId,
        partID: partId,
        pageID: pageId,
        opType: 'add',
        norr: norr,
        selectedDate: selectedDate,
      );
      await refreshPendingCount();
      return true;
    }

    await sqlDatabaseHelper.insertPendingGradeOp({
      'studentID': studentId,
      'branch': branch,
      'section': section,
      'partID': partId,
      'pageID': pageId,
      'opType': 'delete',
      'norr': fromPendingEntry(dateWithPrefix).split('-').first,
      'selectedDate': selectedDate,
      'pageCount': pageCount,
    });
    await refreshPendingCount();
    return true;
  }

  static Map<String, dynamic> normalizePartsMap(Map<String, dynamic> parts) {
    final copy = <String, dynamic>{};
    parts.forEach((partKey, partVal) {
      if (partVal is! Map) {
        copy[partKey] = partVal;
        return;
      }
      final partCopy = Map<String, dynamic>.from(partVal);
      final pages = partVal['pages'];
      if (pages is! Map) {
        copy[partKey] = partCopy;
        return;
      }
      final pagesCopy = <String, dynamic>{};
      pages.forEach((pageKey, pageVal) {
        if (pageVal is! Map) {
          pagesCopy[pageKey.toString()] = pageVal;
          return;
        }
        final pageCopy = Map<String, dynamic>.from(pageVal);
        final history = _historyList(pageCopy['studyHistory'])
            .map(fromPendingEntry)
            .toList();
        pageCopy['studyHistory'] = history;
        if (history.isNotEmpty) {
          final last = history.last;
          final idx = last.indexOf('-');
          if (idx >= 0 && idx < last.length - 1) {
            pageCopy['lastData'] = last.substring(idx + 1);
          }
        }
        pagesCopy[pageKey.toString()] = pageCopy;
      });
      partCopy['pages'] = pagesCopy;
      copy[partKey] = partCopy;
    });
    return copy;
  }

  static List<String> _historyList(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String && raw.isNotEmpty) {
      return raw.split(',').where((e) => e.isNotEmpty).toList();
    }
    return [];
  }

  static Future<int> syncAll() async {
    if (kIsWeb || !await hasNetworkConnection()) return 0;

    final ops = await sqlDatabaseHelper.getPendingGradeOps();
    if (ops.isEmpty) return 0;

    var synced = 0;
    final touchedStudents = <String>{};

    for (final op in ops) {
      final ok = await _pushOpToFirestore(op);
      if (!ok) continue;
      final id = op['id'] as int?;
      if (id != null) {
        await sqlDatabaseHelper.deletePendingGradeOpById(id);
      }
      synced++;
      final studentId = op['studentID']?.toString() ?? '';
      if (studentId.isNotEmpty) touchedStudents.add(studentId);
    }

    for (final studentId in touchedStudents) {
      await _normalizeStudentLocalParts(studentId);
    }

    await refreshPendingCount();

    if (touchedStudents.isNotEmpty) {
      syncedStudentIds.value = Set<String>.from(touchedStudents);
    }

    return synced;
  }

  static Future<void> _normalizeStudentLocalParts(String studentId) async {
    final partsRecords = await sqlDatabaseHelper.getStudentParts(studentId);
    if (partsRecords.isEmpty) return;

    final partsMap = <String, dynamic>{};
    for (final part in partsRecords) {
      final partID = part['partID']?.toString() ?? '';
      if (partID.isEmpty) continue;
      final pages = await sqlDatabaseHelper.getPagesForPart(studentId, partID);
      final pagesMap = <String, dynamic>{};
      for (final page in pages) {
        final pageID = page['pageID']?.toString() ?? '';
        if (pageID.isEmpty) continue;
        final history = _historyList(page['studyHistory'])
            .map(fromPendingEntry)
            .toList();
        pagesMap[pageID] = {
          'pageID': pageID,
          'lastData': page['lastData']?.toString() ?? '',
          'pagenumber': page['pagenumber']?.toString() ?? pageID,
          'toAya': page['toAya']?.toString() ?? '',
          'studyHistory': history,
        };
      }
      partsMap[partID] = {'partID': partID, 'pages': pagesMap};
    }

    final normalized = normalizePartsMap(partsMap);
    await persistStudentGradePartsLocally(
      studentId: studentId,
      studentParts: normalized,
    );
  }

  static Future<bool> _pushOpToFirestore(Map<String, dynamic> op) async {
    final branch = op['branch']?.toString() ?? '';
    final section = op['section']?.toString() ?? '';
    final studentId = op['studentID']?.toString() ?? '';
    final partId = op['partID']?.toString() ?? '';
    final pageId = op['pageID']?.toString() ?? '';
    final selectedDate = op['selectedDate']?.toString() ?? '';
    final norr = op['norr']?.toString() ?? 'N';
    final pageCount = (op['pageCount'] as num?)?.toDouble() ?? 1.0;
    final opType = op['opType']?.toString() ?? '';

    if (branch.isEmpty ||
        section.isEmpty ||
        studentId.isEmpty ||
        partId.isEmpty ||
        pageId.isEmpty ||
        selectedDate.isEmpty) {
      return false;
    }

    final db = firestore.FirebaseFirestore.instance;
    final partDocRef = db
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
        .collection('students')
        .doc(studentId)
        .collection('parts')
        .doc(partId);
    final pageDocRef = partDocRef.collection('pages').doc(pageId);
    final recapDocRef = db
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
        .collection('students')
        .doc(studentId)
        .collection('recap')
        .doc(selectedDate.split('-')[0]);
    final dateWithPrefix = '$norr-$selectedDate';

    try {
      if (opType == 'add') {
        if (isAmmaTabarakPart(partId)) {
          return await _pushAmmaTabarakAdd(
            partDocRef: partDocRef,
            pageDocRef: pageDocRef,
            recapDocRef: recapDocRef,
            partId: partId,
            pageId: pageId,
            selectedDate: selectedDate,
            dateWithPrefix: dateWithPrefix,
            norr: norr,
            pageCount: pageCount,
            toAya: op['toAya']?.toString() ?? '',
            pageNumber: op['pagenumber']?.toString() ?? '',
          );
        }
        return await _pushAdd(
          partDocRef: partDocRef,
          pageDocRef: pageDocRef,
          recapDocRef: recapDocRef,
          selectedDate: selectedDate,
          dateWithPrefix: dateWithPrefix,
          norr: norr,
          pageCount: pageCount,
        );
      }
      if (opType == 'delete') {
        return await updatepartsAndRecapafterdelete(
          pageDocRef: pageDocRef,
          recapDocRef: recapDocRef,
          selectedDate: selectedDate,
          dateWithPrefix: dateWithPrefix,
          pageCount: pageCount.toString(),
          showSuccessToast: false,
          allowAlreadyApplied: true,
        );
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  static Future<bool> _pushAdd({
    required firestore.DocumentReference partDocRef,
    required firestore.DocumentReference pageDocRef,
    required firestore.DocumentReference recapDocRef,
    required String selectedDate,
    required String dateWithPrefix,
    required String norr,
    required double pageCount,
  }) async {
    await partDocRef.set({'partID': partDocRef.id}, firestore.SetOptions(merge: true));

    final pageDoc = await pageDocRef.get();
    if (!pageDoc.exists) {
      await pageDocRef.set({
        'lastData': selectedDate,
        'studyHistory': [dateWithPrefix],
      });
      await _updateRecapAdd(
        recapDocRef: recapDocRef,
        selectedDate: selectedDate,
        norr: norr,
        pageCount: pageCount,
      );
      return true;
    }

    final data = pageDoc.data() as Map<String, dynamic>? ?? {};
    final studyHistory =
        List<String>.from(data['studyHistory'] ?? []).map((e) => e.toString()).toList();
    if (studyHistory.contains(dateWithPrefix)) return true;

    studyHistory.add(dateWithPrefix);
    await pageDocRef.update({
      'lastData': selectedDate,
      'studyHistory': studyHistory,
    });
    await _updateRecapAdd(
      recapDocRef: recapDocRef,
      selectedDate: selectedDate,
      norr: norr,
      pageCount: pageCount,
    );
    return true;
  }

  static Future<bool> _pushAmmaTabarakAdd({
    required firestore.DocumentReference partDocRef,
    required firestore.DocumentReference pageDocRef,
    required firestore.DocumentReference recapDocRef,
    required String partId,
    required String pageId,
    required String selectedDate,
    required String dateWithPrefix,
    required String norr,
    required double pageCount,
    required String toAya,
    required String pageNumber,
  }) async {
    final parsedToAya = int.tryParse(toAya) ?? 0;
    final surahAyat = surahAyatCount(partId, pageId);

    final partDoc = await partDocRef.get();
    if (!partDoc.exists) {
      await partDocRef.set({'createdAt': DateTime.now().toString()});
    } else {
      await partDocRef.set({'partID': partId}, firestore.SetOptions(merge: true));
    }

    final pageDoc = await pageDocRef.get();
    var saved = false;
    var recapPages = 0.0;

    if (!pageDoc.exists) {
      await pageDocRef.set({
        'lastData': selectedDate,
        'studyHistory': [dateWithPrefix],
        'toAya': toAya,
        'pagenumber': pageNumber,
      });
      saved = true;
      if (parsedToAya > 0 && (parsedToAya == surahAyat)) {
        recapPages = double.tryParse(pageNumber) ?? pageCount;
      }
    } else {
      final data = pageDoc.data() as Map<String, dynamic>? ?? {};
      final studyHistory = List<String>.from(data['studyHistory'] ?? [])
          .map((e) => e.toString())
          .toList();
      final previousToAya = int.tryParse(data['toAya']?.toString() ?? '') ?? 0;
      final isRevision = norr == 'R';

      if ((!studyHistory.contains(dateWithPrefix) &&
              !studyHistory.any((entry) => entry.startsWith('N'))) ||
          (isRevision && !studyHistory.contains(dateWithPrefix)) ||
          (previousToAya < surahAyat)) {
        if (previousToAya < surahAyat && !isRevision) {
          final updatedStudyHistory = studyHistory
              .where((entry) => !entry.toString().startsWith('N'))
              .toList();
          await pageDocRef.update({'studyHistory': updatedStudyHistory});
        }

        await pageDocRef.update({
          'lastData': selectedDate,
          'studyHistory': firestore.FieldValue.arrayUnion([dateWithPrefix]),
          'toAya': toAya,
          if (pageNumber.isNotEmpty) 'pagenumber': pageNumber,
        });
        saved = true;
        if (parsedToAya == surahAyat) {
          recapPages = double.tryParse(pageNumber) ?? pageCount;
        }
      } else if (studyHistory.contains(dateWithPrefix)) {
        return true;
      } else {
        return false;
      }
    }

    if (recapPages > 0) {
      await _updateRecapAdd(
        recapDocRef: recapDocRef,
        selectedDate: selectedDate,
        norr: norr,
        pageCount: recapPages,
      );
    }

    return saved;
  }

  static Future<void> _updateRecapAdd({
    required firestore.DocumentReference recapDocRef,
    required String selectedDate,
    required String norr,
    required double pageCount,
  }) async {
    final month = selectedDate.split('-')[1];
    final recapSnapshot = await recapDocRef.get();
    if (!recapSnapshot.exists) {
      await recapDocRef.set({month: '$norr-$pageCount'});
      return;
    }
    final data = recapSnapshot.data() as Map<String, dynamic>? ?? {};
    if (!data.containsKey(month)) {
      await recapDocRef.update({month: '$norr-$pageCount'});
      return;
    }
    final lastRecap = data[month].toString();
    final newRecap =
        updateRecapstringOneMonth(lastRecap, pageCount, norr, false);
    await recapDocRef.update({month: newRecap});
  }
}
