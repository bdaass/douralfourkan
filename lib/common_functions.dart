import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'dart:async';
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;
import 'package:flutter/foundation.dart';
import 'dart:math' as math;
import 'package:url_launcher/url_launcher.dart';
import 'static_classes.dart';
import 'SQLITE.dart';
import 'app_session_service.dart';
import 'grade_offline_sync.dart';
import 'firebase_lookup.dart';
import 'firebase_auth_session.dart';
import 'teacher_session_cache.dart';
import 'supervisor_session_cache.dart';
import 'student_session_cache.dart';
import 'director_session_cache.dart';
import 'notification_service.dart';
import 'messaging_service.dart';
import 'pages/dashboard.dart';



final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;

List<String>? _branchesCache;
DateTime? _branchesCacheAt;
const Duration _branchesCacheTtl = Duration(hours: 6);
bool _offlinePersistenceEnabled = false;
bool _branchesServerRefreshInFlight = false;
final _branchesUpdates = StreamController<List<String>>.broadcast();

List<String> _sortedBranchNames(Iterable<String> names) {
  final list = names.map((name) => name.trim()).where((name) => name.isNotEmpty).toList();
  list.sort((a, b) => a.compareTo(b));
  return list;
}

void _storeBranchesCache(List<String> branches) {
  final sorted = _sortedBranchNames(branches);
  if (_branchesCache != null &&
      _branchesCache!.length == sorted.length &&
      _listsEqual(_branchesCache!, sorted)) {
    return;
  }
  _branchesCache = sorted;
  _branchesCacheAt = DateTime.now();
  if (!_branchesUpdates.isClosed) {
    _branchesUpdates.add(List<String>.from(sorted));
  }
}

bool _listsEqual(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

List<String> _parseBranchNames(firestore.QuerySnapshot snapshot) {
  final names = <String>[];
  for (final doc in snapshot.docs) {
    final data = doc.data() as Map<String, dynamic>;
    final name = data['name'];
    if (name != null) names.add(name.toString());
  }
  return names;
}

Future<void> _refreshBranchesFromServer() async {
  if (_branchesServerRefreshInFlight) return;
  _branchesServerRefreshInFlight = true;
  try {
    final snapshot = await firestore.FirebaseFirestore.instance
        .collection('brancheslist')
        .get(const firestore.GetOptions(source: firestore.Source.server));
    final names = _parseBranchNames(snapshot);
    if (names.isNotEmpty) {
      _storeBranchesCache(names);
    }
  } catch (e) {
    debugPrint('Background branch refresh failed: $e');
  } finally {
    _branchesServerRefreshInFlight = false;
  }
}

/// Minimum interval before pull-to-refresh triggers a network sync again.
const Duration syncRefreshCooldown = Duration(minutes: 5);

bool isSyncStale(
  DateTime? lastUpdate, {
  Duration cooldown = syncRefreshCooldown,
}) {
  if (lastUpdate == null) return true;
  return DateTime.now().difference(lastUpdate) >= cooldown;
}

Future<bool> hasNetworkConnection() async {
  final result = await Connectivity().checkConnectivity();
  return result != ConnectivityResult.none;
}

Future<List<String>> fetchBranchesData({bool forceRefresh = false}) async {
  if (!forceRefresh &&
      _branchesCache != null &&
      _branchesCacheAt != null &&
      DateTime.now().difference(_branchesCacheAt!) < _branchesCacheTtl) {
    return List<String>.from(_branchesCache!);
  }

  if (!forceRefresh) {
    try {
      final cachedSnapshot = await firestore.FirebaseFirestore.instance
          .collection('brancheslist')
          .get(const firestore.GetOptions(source: firestore.Source.cache));
      final cachedNames = _parseBranchNames(cachedSnapshot);
      if (cachedNames.isNotEmpty) {
        _storeBranchesCache(cachedNames);
        unawaited(_refreshBranchesFromServer());
        return List<String>.from(_branchesCache!);
      }
    } catch (_) {}
  }

  List<String> fetchedBranches = [];
  try {
    final querySnapshot = await firestore.FirebaseFirestore.instance
        .collection('brancheslist')
        .get(const firestore.GetOptions(source: firestore.Source.server));

    fetchedBranches = _parseBranchNames(querySnapshot);
    _storeBranchesCache(fetchedBranches);
  } catch (e) {
    debugPrint('Error fetching branches: $e');
    if (_branchesCache != null) return List<String>.from(_branchesCache!);
  }

  return List<String>.from(_branchesCache ?? fetchedBranches);
}

/// Live branch list updates from Firestore.
Stream<List<String>> watchBranches() {
  return firestore.FirebaseFirestore.instance
      .collection('brancheslist')
      .snapshots()
      .map((snapshot) {
        final names = _sortedBranchNames(_parseBranchNames(snapshot));
        if (names.isNotEmpty) {
          _storeBranchesCache(names);
        }
        return names;
      });
}

/// Force-refresh the branch list from the server and notify listeners.
Future<List<String>> refreshBranchesData() async {
  invalidateBranchesCache();
  return fetchBranchesData(forceRefresh: true);
}

/// Warm branch list cache early (e.g. from dashboard).
void prefetchBranchesData() {
  unawaited(fetchBranchesData());
}

void invalidateBranchesCache() {
  _branchesCache = null;
  _branchesCacheAt = null;
}
String getTimeDifference(DateTime lastUpdate) {
  final now = DateTime.now();
  final difference = now.difference(lastUpdate);

  // First 10 seconds, show "الآن"
  if (difference.inSeconds < 10) return "الآن";

  // Time difference in Arabic
  if (difference.inSeconds < 60) return "${difference.inSeconds} ثواني مضت";
  if (difference.inMinutes < 60) return "${difference.inMinutes} دقائق مضت";
  if (difference.inHours < 24) return "${difference.inHours} ساعات مضت";
  return "${difference.inDays} أيام مضت";
}

void showToast(String message) {
  Fluttertoast.showToast(
    msg: message,
    toastLength: Toast.LENGTH_SHORT, // Duration: SHORT or LONG
    gravity: ToastGravity.BOTTOM,   // Position: BOTTOM, CENTER, or TOP
    backgroundColor: const Color.fromARGB(221, 8, 134, 97), // Background color of the toast
    textColor: Colors.white,        // Text color
    fontSize: 16.0,                 // Font size
  );
}

int safeCalculateAge(dynamic birthDateRaw, {int fallback = 0}) {
  if (birthDateRaw == null) return fallback;
  final birthDateStr = birthDateRaw.toString().trim();
  if (birthDateStr.isEmpty) return fallback;

  try {
    final parts = birthDateStr.replaceAll('/', '-').split('-');
    if (parts.length < 3) return fallback;

    final day = int.parse(parts[2].trim());
    final month = int.parse(parts[1].trim());
    final year = int.parse(parts[0].trim());
    final birthDate = DateTime(year, month, day);

    final currentDate = DateTime.now();
    var age = currentDate.year - birthDate.year;
    if (currentDate.month < birthDate.month ||
        (currentDate.month == birthDate.month &&
            currentDate.day < birthDate.day)) {
      age--;
    }
    return age < 0 ? fallback : age;
  } catch (_) {
    return fallback;
  }
}

int calculateAge(String birthDateStr) {
  return safeCalculateAge(birthDateStr);
}

// Offline login logout
Future<void> saveAccountCredentials(
  String username,
  String password,
  String userType,
  String userBranch, {
  String? section,
  String? docId,
}) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setString('username', username);
  await prefs.setString('password', password);
  await prefs.setString('userType', userType);
  await prefs.setString('userBranch', userBranch);
  if (section != null && section.isNotEmpty) {
    await prefs.setString('userSection', section);
  }
  if (docId != null && docId.isNotEmpty) {
    await prefs.setString('userDocId', docId);
  }
}
Future<void> removeAccountCredentials() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.remove('username');
  await prefs.remove('password');
  await prefs.remove('userType');
  await prefs.remove('userBranch');
  await prefs.remove('userSection');
  await prefs.remove('userDocId');
  await prefs.remove('lastupdate');
}

Future<String?> getCachedUserSection() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('userSection');
}

Future<String?> getCachedStudentDocId() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('userDocId');
}

Future<void> deleteLocalDatabase() async {
  try {
    final dbPath = await getDatabasesPath();
    final dbFile = p.join(dbPath, 'sql_database.db');

    // Delete the database file
    await deleteDatabase(dbFile);
        // Reset the database reference in the helper class
    sqlDatabaseHelper.resetDatabaseReference();

  } catch (e) {
      showToast("خطأ في حذف قاعدة البيانات المحلية: $e");
     }
}

Future<String?> getSection({
  required String username,
}) async {
  try {
    final branch = globalcurrentuserbranch.trim();
    if (branch.isEmpty) {
      showToast('اسم الفرع غير محدد');
      return null;
    }

    if (globalcurrentusername == username) {
      final cached = await getCachedUserSection();
      if (cached != null && cached.isNotEmpty) return cached;
    }

    final collection =
        globalcurrentusertype == 'student' ? 'students' : 'teachers';
    final record = await findUserInBranch(
      branch: branch,
      username: username,
      collection: collection,
    );
    if (record != null) return record.section;
    showToast('الطالب غير موجود في أي حلقة.');
  } catch (e) {
    showToast('خطأ في جلب حلقة الطالب: $e');
  }
  return null;
}

///////////////////////////////////// Sup/Dir statistics numbers
bool filterByAge(Map<String, dynamic> studentInfo, String ageFilter) {
  final age = safeCalculateAge(studentInfo['birthday']);
  switch (ageFilter) {
    case 'أقل من 6 سنوات':
      return age < 6;
    case 'أقل من 8 سنوات':
      return age < 8;
    case 'أقل من 10 سنوات':
      return age < 10;
    case 'أقل من 12 سنة':
      return age < 12;
    case 'أقل من 15 سنة':
      return age < 15;
    case 'أقل من 20 سنة':
      return age < 20;
    case 'أكثر من 20 سنة':
      return age >= 20;
    default: // 'الكل'
      return true; // Show all students
  }
}
bool filterByLevel(int pages, String levelFilter) {
  switch (levelFilter) {
    case 'جزءين أو أقل': // Up to 2 parts (40 pages)
      return pages <= 2 * 20;
    case 'بين جزءين و 5 أجزاء': // Between 2 and 5 parts (40 to 100 pages)
      return pages > 2 * 20 && pages <= 5 * 20;
    case 'بين 5 و 10 أجزاء': // Between 5 and 10 parts (100 to 200 pages)
      return pages > 5 * 20 && pages <= 10 * 20;
    case 'بين 10 و 15 جزء': // Between 10 and 15 parts (200 to 300 pages)
      return pages > 10 * 20 && pages <= 15 * 20;
    case 'بين 15 و 20 جزء': // Between 15 and 20 parts (300 to 400 pages)
      return pages > 15 * 20 && pages <= 20 * 20;
    case 'أكثر من 20 جزء': // More than 20 parts (400+ pages)
      return pages > 20 * 20;
    case 'القرآن الكريم كاملاً': // Exactly 30 parts (600 pages)
      return pages == 30 * 20;
    default: // 'الكل'
      return true; // Show all students
  }
}

List <int> recap2levels(
  Map<String, dynamic> studentRecap, {
  String? selectedYear,
  String? selectedMonth,
}) {
  int totalN = 0;
  int totalR = 0;

  // Map Arabic month names to their corresponding numeric values
  Map<String, String> arabicMonthToNumber = {
    "كانون الثاني": "01",
    "شباط": "02",
    "آذار": "03",
    "نيسان": "04",
    "أيار": "05",
    "حزيران": "06",
    "تموز": "07",
    "آب": "08",
    "أيلول": "09",
    "تشرين الأول": "10",
    "تشرين الثاني": "11",
    "كانون الأول": "12",
  };

  // Convert the selected Arabic month to its corresponding number
  String? selectedMonthNumber = selectedMonth != null && selectedMonth != "كل الأشهر"
      ? arabicMonthToNumber[selectedMonth]
      : null;

  // Iterate over all years in the recap map
  studentRecap.forEach((year, monthsData) {
    // Include all years if "كل السنوات" is selected, otherwise filter by selected year
    if (selectedYear != null && selectedYear != "كل السنوات" && year != selectedYear) {
      return;
    }

    if (monthsData is! Map) return;

    // Iterate over all months for the current year
    monthsData.forEach((month, textData) {
      if (textData == null) return;
      final text = textData.toString();

      // Normalize the month to handle "1", "01", etc.
      final monthKey = month.toString();
      String normalizedMonth = monthKey.padLeft(2, '0');

      // Include all months if "كل الأشهر" is selected, otherwise filter by selected month
      if (selectedMonthNumber != null && normalizedMonth != selectedMonthNumber) {
        return;
      }

      // Check if the textData contains the 'N' value
      final regExp = RegExp(r'N-([\d.]+)');
      final match = regExp.firstMatch(text);
      if (match != null) {
        totalN += double.parse(match.group(1)!).ceil();
      }

      final regExpR = RegExp(r'R-([\d.]+)');
      final matchR = regExpR.firstMatch(text);
      if (matchR != null) {
        totalR += double.parse(matchR.group(1)!).ceil();
      }
    });
  });
  return [totalN, totalR];
}

List<int> recap2absence(
  Map<String, dynamic> studentRecap, {
  String? selectedYear,
  String? selectedMonth,
}) {
  int totalA = 0;  // Total Absence
  int totalP = 0;  // Total Present

  // Map Arabic month names to their corresponding numeric values
  Map<String, String> arabicMonthToNumber = {
    "كانون الثاني": "01",
    "شباط": "02",
    "آذار": "03",
    "نيسان": "04",
    "أيار": "05",
    "حزيران": "06",
    "تموز": "07",
    "آب": "08",
    "أيلول": "09",
    "تشرين الأول": "10",
    "تشرين الثاني": "11",
    "كانون الأول": "12",
  };

  // Convert the selected Arabic month to its corresponding number
  String? selectedMonthNumber = selectedMonth != null && selectedMonth != "كل الأشهر"
      ? arabicMonthToNumber[selectedMonth]
      : null;

  // Iterate over all years in the recap map
  studentRecap.forEach((year, monthsData) {
    // Include all years if "كل السنوات" is selected, otherwise filter by selected year
    if (selectedYear != null && selectedYear != "كل السنوات" && year != selectedYear) {
      return;
    }

    // Iterate over all months for the current year
    monthsData.forEach((month, textData) {
      // Normalize the month to handle "1", "01", etc.
      String normalizedMonth = month.padLeft(2, '0');

      // Include all months if "كل الأشهر" is selected, otherwise filter by selected month
      if (selectedMonthNumber != null && normalizedMonth != selectedMonthNumber) {
        return;
      }

      // Check for the 'A' (absence) and 'P' (present) markers in the textData
      RegExp regExpA = RegExp(r'A-(\d+)'); // For absence
      RegExp regExpP = RegExp(r'P-(\d+)'); // For present

      var matchA = regExpA.firstMatch(textData);
      var matchP = regExpP.firstMatch(textData);

      if (matchA != null) {
        // If an absence match is found, add it to totalA
        totalA += int.parse(matchA.group(1)!);
      }

      if (matchP != null) {
        // If a present match is found, add it to totalP
        totalP += int.parse(matchP.group(1)!);
      }
    });
  });

  // Calculate totalAPlusP by adding totalP to totalA
  int totalAPlusP = totalA + totalP;

  // Calculate the third value: 1 if totalA is more than 50% of totalAPlusP, otherwise 0
  int percentageFlag = 0;
  if (totalAPlusP > 0 && totalA / totalAPlusP > 0.5) {
    percentageFlag = 1;
  }

  // Return the totals as a list [totalA, totalA+P, percentageFlag]
  return [totalA, totalAPlusP, percentageFlag];
}

/// Counts absent/total days from per-day attendance records (day-month keys).
List<int> absenceStatsFromAttendances(
  Map<String, dynamic> attendance, {
  String? selectedYear,
  String? selectedMonth,
}) {
  int present = 0;
  int total = 0;

  final selectedMonthNumber = selectedMonth != null && selectedMonth != 'كل الأشهر'
      ? _arabicMonthNameToNumber[selectedMonth]
      : null;

  attendance.forEach((year, monthDayValue) {
    if (selectedYear != null && selectedYear != 'كل السنوات' && year != selectedYear) {
      return;
    }
    if (monthDayValue is! Map) return;

    monthDayValue.forEach((dayMonth, isPresent) {
      final parts = dayMonth.toString().split('-');
      if (parts.length != 2) return;
      final recordMonth = parts[1].padLeft(2, '0');
      if (selectedMonthNumber != null && recordMonth != selectedMonthNumber) {
        return;
      }
      total++;
      if (isPresent == true || isPresent.toString().toLowerCase() == 'true') {
        present++;
      }
    });
  });

  return [total - present, total];
}

/// Section gender filter values: [all], [ذكر], or [أنثى].
bool studentMatchesGenderFilter(
  Map<String, dynamic> studentInfo,
  String genderFilter,
) {
  if (genderFilter == 'all') return true;
  return (studentInfo['studentGender']?.toString() ?? '') == genderFilter;
}

int teacherStudentCountForGender(Teacher teacher, String genderFilter) {
  if (genderFilter == 'all') return teacher.studentsList.length;
  return teacher.studentsList
      .where((s) => studentMatchesGenderFilter(s.studentInfo, genderFilter))
      .length;
}

bool teacherVisibleForGenderFilter(Teacher teacher, String genderFilter) {
  if (genderFilter == 'all') return teacher.studentsList.isNotEmpty;
  return teacher.studentsList.any(
    (s) => studentMatchesGenderFilter(s.studentInfo, genderFilter),
  );
}

/// Prefer daily attendance; fall back to monthly recap aggregates.
List<int> absenceStatsForStudent(
  Student student, {
  String? selectedYear,
  String? selectedMonth,
}) {
  if (student.studentAttendances.isNotEmpty) {
    return absenceStatsFromAttendances(
      student.studentAttendances,
      selectedYear: selectedYear,
      selectedMonth: selectedMonth,
    );
  }

  final recap = recap2absence(
    student.studentRecap,
    selectedYear: selectedYear,
    selectedMonth: selectedMonth,
  );
  return [recap[0], recap[1]];
}

/// Pre-fill attendance checkboxes from existing records for a date.
List<bool> attendanceFlagsForDate(List<Student> students, DateTime date) {
  final year = date.year.toString();
  final monthDay = '${date.day}-${date.month}';
  return students.map((student) {
    final yearMap = student.studentAttendances[year];
    if (yearMap is Map && yearMap.containsKey(monthDay)) {
      final value = yearMap[monthDay];
      return value == true || value.toString().toLowerCase() == 'true';
    }
    return false;
  }).toList();
}

bool attendanceHasRecordsForDate(List<Student> students, DateTime date) {
  final year = date.year.toString();
  final monthDay = '${date.day}-${date.month}';
  return students.any((student) {
    final yearMap = student.studentAttendances[year];
    return yearMap is Map && yearMap.containsKey(monthDay);
  });
}

/// Keep in-memory recap aligned with daily attendance after a teacher save.
/// Preserves existing N/R grade totals for the month (do not wipe them).
void patchStudentRecapFromAttendance(
  Student student,
  int year,
  int month,
  Map<String, dynamic> yearAttendanceMap,
) {
  var present = 0;
  var absent = 0;
  _countAttendanceForMonth(yearAttendanceMap, month, onCounted: (p, a) {
    present = p;
    absent = a;
  });

  final yearStr = year.toString();
  final monthStr = month.toString().padLeft(2, '0');
  final recap = student.studentRecap.putIfAbsent(
    yearStr,
    () => <String, dynamic>{},
  ) as Map<String, dynamic>;
  final existing = recap[monthStr]?.toString() ?? recap[month.toString()]?.toString();
  final value = mergeAttendanceIntoRecapMonth(existing, present, absent);
  if (value.isEmpty) {
    recap.remove(monthStr);
    recap.remove(month.toString());
  } else {
    recap[monthStr] = value;
    recap.remove(month.toString());
  }
}

const Map<String, String> _arabicMonthNameToNumber = {
  'كانون الثاني': '01',
  'شباط': '02',
  'آذار': '03',
  'نيسان': '04',
  'أيار': '05',
  'حزيران': '06',
  'تموز': '07',
  'آب': '08',
  'أيلول': '09',
  'تشرين الأول': '10',
  'تشرين الثاني': '11',
  'كانون الأول': '12',
};

Widget buildTableHeader(String text) {
  return Container(
    alignment: Alignment.center,
    padding: EdgeInsets.symmetric(vertical: 5, horizontal: 5),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: Colors.grey, width: 1)),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
    ),
  );
}
Widget buildTableCell(String text) {
  return Container(
    alignment: Alignment.center,
    padding: EdgeInsets.symmetric(vertical: 5, horizontal: 5),
    child: Text(
      text,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
    ),
  );
}
class GenderDistributionPainter extends CustomPainter {
  final double malePercentage;
  final double femalePercentage;

  GenderDistributionPainter(this.malePercentage, this.femalePercentage);

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2;
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Paints with gradient for a 3D effect
    final Paint malePaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.blue.shade700, Colors.blue.shade300],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final Paint femalePaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.pink.shade700, Colors.pink.shade300],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    // Shadow effect for 3D look
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.1)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10);

    // Calculate the sweep angles for the arcs
    final double maleSweepAngle = (malePercentage / 100) * 2 * math.pi;
    final double femaleSweepAngle = (femalePercentage / 100) * 2 * math.pi;

    // Shadow layer
    canvas.drawCircle(center, radius + 10, shadowPaint);

    // Draw male arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start at the top
      maleSweepAngle,
      true, // Filled arc
      malePaint,
    );

    // Draw female arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + maleSweepAngle, // Start where the male arc ends
      femaleSweepAngle,
      true, // Filled arc
      femalePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true; // Always repaint for dynamic updates
  }
}
/////////////////////////////
List<String> getYears() {
  int currentYear = DateTime.now().year;
  return List<String>.generate(2, (index) => (currentYear - index).toString());
}
List<String> getArabicMonths() {
  return [
    "كانون الثاني",
    "شباط",
    "آذار",
    "نيسان",
    "أيار",
    "حزيران",
    "تموز",
    "آب",
    "أيلول",
    "تشرين الأول",
    "تشرين الثاني",
    "كانون الأول",
  ];
}

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////// LOG out

Future<void> logout(String studentID) async {
  await showLogoutConfirmation(studentID);
}

Future<bool?> showLogoutConfirmation(String studentID) async {
  if (navigatorKey.currentContext != null) {
    return showDialog<bool>(
      context: navigatorKey.currentContext!,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('تأكيد تسجيل الخروج'),
          content: Text('هل فعلا تريد تسجيل الخروج؟'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: Text('كلا'),
            ),
            TextButton(
              onPressed: () async {
                await removeAccountCredentials();
                await FirebaseAuthSession.signOut();
                TeacherSessionCache.clearAll();
                SupervisorSessionCache.clearAll();
                DirectorSessionCache.clearAll();
                StudentSessionCache.clearAll();
                if (!kIsWeb) {
                  await deleteLocalDatabase();
                }

                globalcurrentusername = '';
                globalcurrentuserbranch = '';
                globalcurrentusertype = '';
                AppSessionService.clearActiveSession();

                await NotificationService.unbindUser();
                MessagingService.clearInboxCache();

                if (!context.mounted) return;
                Navigator.of(context).pop(false);
                navigatorKey.currentState?.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const DashboardPage()),
                  (route) => false,
                );
              },
              child: Text('نعم'),
            ),
          ],
        );
      },
    );
  }
  return false;
}

//Enable Firestore's offline persistence (firestore)
void enableOfflinePersistence() {
  if (_offlinePersistenceEnabled) return;
  _offlinePersistenceEnabled = true;
  firestore1.settings = const firestore.Settings(
    persistenceEnabled: true,
    cacheSizeBytes: firestore.Settings.CACHE_SIZE_UNLIMITED,
  );
}

///////////////////////////////////////////////////////////////////////////////////////////////// Student / teacher widget
Widget buildCardButton(BuildContext context, {required Widget icon, required String label, required VoidCallback onPressed, required double width, required double height, required double iconSize}){
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: width,
          height: height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

            SizedBox(
              width: iconSize,
              height: iconSize,
              child: icon is Image
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(5), // Optional styling for images
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: icon,
                      ),
                    )
                  : icon, // Pass icon directly if it's not an Image
            ),
              const SizedBox(height: 5),
              Text(
                label,
                style: const TextStyle(fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

//ٍ grade level
Widget buildProgressBar(
  int itemNumber,
  Map<String, dynamic> studentParts, {
  bool showPendingLocal = true,
}) {
  final borders = AllPartsBorders();
  final border = borders.getBorders(itemNumber);
  final segmentCount = (border['end']! - border['start']! + 1).toInt();
  final pageslevels = List<String>.filled(segmentCount, '0');

  studentParts.forEach((partKey, partValue) {
    if (partValue is! Map<String, dynamic>) return;

    final partIdRaw = partValue['partID']?.toString() ?? '';
    final partId = partIdRaw.isNotEmpty ? partIdRaw : partKey.toString();
    final partIndex = int.tryParse(partId.replaceAll(RegExp(r'\D'), '')) ?? 0;

    if (partIndex == itemNumber) {
      final Map<String, dynamic> pages = partValue['pages'] ?? {};

      pages.forEach((pageKey, pageDoc) {
        if (pageDoc is Map<String, dynamic>) {
          final String lastDate = pageDoc['lastData']?.toString() ?? '0';
          final history = pageDoc['studyHistory'];
          final hasPending = history is List
              ? history.any(
                  (e) => GradeOfflineSync.isPendingEntry(e.toString()),
                )
              : history is String &&
                  history.split(',').any(GradeOfflineSync.isPendingEntry);

          final int pageIndex =
              int.tryParse(pageKey.replaceAll(RegExp(r'\D'), '')) ?? 0;

          if (pageIndex >= border['start']! && pageIndex <= border['end']!) {
            final adjustedIndex = pageIndex - border['start']!.toInt();
            if (adjustedIndex >= 0 && adjustedIndex < pageslevels.length) {
              if (hasPending && showPendingLocal) {
                pageslevels[adjustedIndex] = 'pending';
              } else {
                pageslevels[adjustedIndex] = lastDate;
              }
            }
          }
        }
      });
    }
  });

  final processedLevels = pageslevels.map((pageLevel) {
    if (pageLevel == 'pending') return 4;
    return pageLevel == '0' ? 0 : getLevelFromDate(pageLevel);
  }).toList();

  final sumOfNonZeroSegments =
      processedLevels.where((level) => level > 0).length;

  return SizedBox(
    width: 70,
    height: 70,
    child: Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: const Size(70, 70),
          painter: CustomPainterWithMethod(processedLevels),
        ),
        Text(
          '$sumOfNonZeroSegments',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    ),
  );
}
Color getColorForLevel(
  Map<String, dynamic> studentParts,
  String sourat,
  String juz, {
  bool showPendingLocal = true,
}) {
  String? lastData;
  int level = 0;
  bool hasPendingNew = false;
  bool hasPendingRevision = false;

  // Parcourir les données des parties de l'étudiant
  studentParts.forEach((partID, pageDoc) {
    if (juz == partID) {
      if (pageDoc is Map<String, dynamic>) {
        pageDoc["pages"].forEach((suratname, suratData) {
          if (suratname == sourat && suratData is Map<String, dynamic>) {
            final history = suratData['studyHistory'];
            final entries = history is List
                ? history.map((e) => e.toString()).toList()
                : history is String
                    ? history.split(',').where((e) => e.isNotEmpty).toList()
                    : <String>[];
            for (final entry in entries) {
              if (!GradeOfflineSync.isPendingEntry(entry)) continue;
              final normalized = GradeOfflineSync.fromPendingEntry(entry);
              if (normalized.startsWith('N-')) {
                hasPendingNew = true;
              } else if (normalized.startsWith('R-')) {
                hasPendingRevision = true;
              }
            }

            lastData = suratData["lastData"];
            if (lastData != null) {
              // Diviser la chaîne de date en année, mois, jour
              List<String> dateParts = lastData!.split('-');
              int year = int.parse(dateParts[0]);
              int month = int.parse(dateParts[1]);
              int day = int.parse(dateParts[2]);

              // Créer un objet DateTime à partir des valeurs parsées
              DateTime parsedDate = DateTime(year, month, day);
              DateTime currentDate = DateTime.now();

              // Calculer la différence en jours
              int daysDifference = currentDate.difference(parsedDate).inDays;
              // Définir le niveau en fonction de la différence
              if (daysDifference < 30) {
                level = 1; // Less than 30 days
              } else if (daysDifference <= 60) {
                level = 2; // Between 31 and 60 days
              } else {
                level = 3; // More than 60 days
              }
            }
          }
        });
      }
    }
  });

  if (showPendingLocal) {
    if (hasPendingNew) {
      return const Color(0xFFFF9800);
    }
    if (hasPendingRevision) {
      return const Color(0xFFFF7043);
    }
  }

  // Retourner la couleur correspondante au niveau
  switch (level) {
    case 0:
      return const Color.fromARGB(255, 235, 235, 235); // Gris pour niveau 0
    case 1:
      return const Color.fromARGB(255, 181, 253, 183); // Vert pour niveau 1
    case 2:
      return const Color.fromARGB(255, 250, 216, 165); // Orange pour niveau 2
    case 3:
      return const Color.fromARGB(255, 255, 152, 144); // Rouge pour niveau 3
    default:
      return const Color.fromARGB(255, 2, 1, 1); // Couleur par défaut (gris foncé)
  }
}
Color _getothersColorForLevel(int level) {
  switch (level) {
    case 0:
      return const Color.fromARGB(255, 235, 235, 235);
    case 1:
      return const Color.fromARGB(255, 2, 151, 7);
    case 2:
      return const Color.fromARGB(255, 245, 193, 135);
    case 3:
      return const Color.fromARGB(255, 250, 36, 20);
    case 4:
      return const Color(0xFFFF9800);
    default:
      return const Color.fromARGB(255, 2, 1, 1);
  }
}
int getLevelFromDate(String dateString) {
    try {
      // Split the date string into year, month, day
      List<String> dateParts = dateString.split('-');
      int year = int.parse(dateParts[0]);
      int month = int.parse(dateParts[1]);
      int day = int.parse(dateParts[2]);
      // Create DateTime object from the parsed values
      DateTime parsedDate = DateTime(year, month, day);
        DateTime currentDate = DateTime.now();
      // Calculate the difference in months

              // Calculer la différence en jours
      int daysDifference = currentDate.difference(parsedDate).inDays;

      // Determine the level based on the difference
      // Déterminer le niveau en fonction de la différence en jours
      if (daysDifference < 30) {
        return 1; // Moins de 30 jours
      } else if (daysDifference >= 30 && daysDifference <= 60) {
        return 2; // Entre 31 et 60 jours
      } else {
        return 3; // Plus de 60 jours
      }
    } catch (e) {
      // If the date is invalid, return level 3 as a fallback
      return 3;
    }
  }
void _paintSegmentedCircularProgressBar(Canvas canvas, Size size, List<int> levels) {
  final double centerX = size.width / 2;
  final double centerY = size.height / 2;
  final double radius = size.width / 2;
  final double strokeWidth = 8;

  final Paint paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.butt;

  final int totalSegments = levels.isEmpty ? 1 : levels.length;
  final double sweepAngle = (2 * 3.14159265359) / totalSegments;
  final double startAngleOffset = -3.14159265359 / 2;

  for (int i = 0; i < totalSegments; i++) {
    paint.color = _getothersColorForLevel(levels[i]);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(centerX, centerY), radius: radius - strokeWidth / 2),
      startAngleOffset + i * sweepAngle,
      sweepAngle - 0.01,
      false,
      paint,
    );
  }
}
class CustomPainterWithMethod extends CustomPainter {
  final List<int> levels;

  CustomPainterWithMethod(this.levels);

  @override
  void paint(Canvas canvas, Size size) {
    _paintSegmentedCircularProgressBar(canvas, size, levels);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
//ٍ grade history
Widget buildStudyHistoryDisplay(Map<String, dynamic> studentParts) {
  final groupedCounts = getGroupedCounts(studentParts);

  if (groupedCounts.isEmpty) {
    return Text(
      'لا توجد بيانات متاحة', // Arabic for "No data available"
      style: TextStyle(fontSize: 16.0, color: Colors.black),
      textDirection: TextDirection.rtl, // Set text direction to RTL
    );
  }

  return SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.all(1.0),
      
      child: Directionality(
        textDirection: TextDirection.rtl, // Overall direction set to RTL
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
        
        
          children:
          
           groupedCounts.entries.map((yearEntry) {
            final year = yearEntry.key;
            final months = yearEntry.value;

            // Calculate maxCount for the current year
            int maxCount = 1;
             months.forEach((month, counts) {
              maxCount = [
                maxCount,
                (counts['N'] ?? 0.0).round(), // Convert to int after rounding
                (counts['R'] ?? 0.0).round(), // Convert to int after rounding
              ].reduce((a, b) => a > b ? a : b);
            });

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  year,
                  style: TextStyle(
                    fontSize: 20.0,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 8.0),
                // Month data
                ...months.entries.map((monthEntry) {
                  final month = monthEntry.key;
                  final monthName = arabicMonthNames[month] ?? month;
                  final counts = monthEntry.value;
                  final nCount = counts['N'] ?? 0;
                  final rCount = counts['R'] ?? 0;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          monthName,
                          style: const TextStyle(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 6.0),
                        // New bar (only if nCount > 0)
                        if (nCount > 0)
                          Row(
                            children: [
                              SizedBox(
                                width: 70.0, // Reserve width for the label
                                child: Text(
                                  'حفظ جديد',
                                  style: TextStyle(fontSize: 14.0),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerRight,
                                  widthFactor: nCount / maxCount,
                                  child: Container(
                                    height: 12.0,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3949AB),
                                      borderRadius: BorderRadius.circular(6.0),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              SizedBox(
                                width: 70.0, // Reserve width for the number
                                child: Text(
                                  pagesToJiz2(nCount.round()),
                                  style: TextStyle(fontSize: 14.0),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 4.0),
                        // Revision bar (only if rCount > 0)
                        if (rCount > 0)
                          Row(
                            children: [
                              SizedBox(
                                width: 70.0, // Reserve width for the label
                                child: Text(
                                  'مراجعة',
                                  style: TextStyle(fontSize: 14.0),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerRight,
                                  widthFactor: rCount / maxCount,
                                  child: Container(
                                    height: 12.0,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF43A047),
                                      borderRadius: BorderRadius.circular(6.0),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              SizedBox(
                                width: 70.0, // Reserve width for the number
                                child: Text(
                                  pagesToJiz2(rCount.round()),
                                  style: TextStyle(fontSize: 14.0),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4.0),
              ],
            ),
            );
          }).toList(),
       


       
       
        ),
      ),
    ),
  );
}

String pagesToJiz2(int numberOfPages) {
  final result = numberOfPages ~/ 20; // Calculate the number of full Juz
  final remainder = numberOfPages % 20; // Calculate remaining pages

  // Determine unit for the full Juz part
  String unit = '';
  if (result == 1) {
    unit = 'جزء';
  } else if (result == 2) {
    unit = 'جزئين';
  } else if (result < 11) {
    unit = 'أجزاء';
  } else if (result >= 11) {
    unit = 'جزء';
  }

  // Determine prefix for the remaining pages
  String prefix = '';
  if (remainder == 1) {
    prefix = 'صفحة';
  } else if (remainder == 2) {
    prefix = 'صفحتين';
  } else if (remainder > 2 && remainder < 11) {
    prefix = 'صفحات';
  } else if (remainder > 10) {
    prefix = 'صفحة'; // Prefix for numbers > 10
  }

  final conjunction = (result > 0 && remainder > 0) ? 'و' : '';

  // Format the full Juz part
  String resultString;
  if (result == 1 || result == 2) {
    resultString = unit;
  } else {
    resultString = result == 0 ? '' : '$result $unit';
  }

  // Format the remaining pages part
  String remainderString;
  if (remainder == 1 || remainder == 2) {
    remainderString = prefix;
  } else {
    remainderString = remainder == 0 ? '' : '$remainder $prefix';
  }

  // Combine the full Juz part and the remaining pages part
  return remainder == 0 ? resultString : '$resultString $conjunction $remainderString';
}

const Map<String, String> arabicMonthNames = {
  "01": "كانون الثاني",
  "02": "شباط",
  "03": "آذار",
  "04": "نيسان",
  "05": "أيار",
  "06": "حزيران",
  "07": "تموز",
  "08": "آب",
  "09": "أيلول",
  "10": "تشرين الأول",
  "11": "تشرين الثاني",
  "12": "كانون الأول",
};
Map<String, Map<String, Map<String, double>>> getGroupedCounts(Map<String, dynamic> studentParts) {
  final Map<String, Map<String, Map<String, double>>> groupedCounts = {};
  studentParts.forEach((partId, partData) {

    if (partData['pages'] != null) {
      partData['pages'].forEach((pageId, pageData) {

        if (partId == "AMMA" || partId == "TABARAK") {
          List<String> items = partId == "AMMA" ? AMMAItem().items : TABARAKItem().items;
          for (String item in items) {
            List<String> parts = item.split('-');
            String souratname = parts[0];
            int numOfAyahs = int.parse(parts[1]);

            if (pageId == souratname && (int.parse(pageData['toAya'].toString()) == numOfAyahs)) {

              if (pageData['studyHistory'] != null) {
                final entries = pageData['studyHistory'] is List
                    ? List<String>.from(pageData['studyHistory'])
                    : pageData['studyHistory'] is String
                        ? pageData['studyHistory'].split(',')
                        : [];
                for (var entry in entries) {
                  final matches = RegExp(r'^(N|R)-(\d{4})-(\d{2})-(\d{2})$').allMatches(entry);

                  for (var match in matches) {

                    final type = match.group(1)!;
                    final year = match.group(2)!;
                    final month = match.group(3)!;

                    groupedCounts.putIfAbsent(year, () => {});
                    groupedCounts[year]!.putIfAbsent(month, () => {'N': 0.0, 'R': 0.0});
                    groupedCounts[year]![month]![type] =
                        (groupedCounts[year]![month]![type] ?? 0.0) + double.parse(pageData['pagenumber']);

                  }
                }
              }
            }
          }
        } else {
          if (pageData['studyHistory'] != null) {
            final entries = pageData['studyHistory'] is List
                ? List<String>.from(pageData['studyHistory'])
                : pageData['studyHistory'] is String
                    ? pageData['studyHistory'].split(',')
                    : [];
            for (var entry in entries) {
              final matches = RegExp(r'^(N|R)-(\d{4})-(\d{2})-(\d{2})$').allMatches(entry);
              for (var match in matches) {
                final type = match.group(1)!;
                final year = match.group(2)!;
                final month = match.group(3)!;
                groupedCounts.putIfAbsent(year, () => {});
                groupedCounts[year]!.putIfAbsent(month, () => {'N': 0.0, 'R': 0.0});
                groupedCounts[year]![month]![type] = groupedCounts[year]![month]![type]! + 1.0;
              }
            }
          }
        }
      });
    }
  });
  final sortedGroupedCounts = Map.fromEntries(
    groupedCounts.entries.toList()
      ..sort((a, b) {
        final aYear = int.parse(a.key);
        final bYear = int.parse(b.key);
        if (aYear != bYear) {
          return bYear.compareTo(aYear);
        } else {
          final sortedMonthsA = a.value.keys.toList()
            ..sort((aMonth, bMonth) => int.parse(bMonth).compareTo(int.parse(aMonth)));
          final sortedMonthsB = b.value.keys.toList()
            ..sort((aMonth, bMonth) => int.parse(bMonth).compareTo(int.parse(aMonth)));
          final monthA = sortedMonthsA.first;
          final monthB = sortedMonthsB.first;
          return int.parse(monthB).compareTo(int.parse(monthA));
        }
      }),
  );

  return sortedGroupedCounts;
}

//ٍ end grade history


//ٍ grade timeline — UI in StudyTimelineDisplay (grade_page_widgets.dart)

  Future<void> detetePage(
    String branch,
    String section,
    String studentID,
    String partID,
    String pageID,
    String status,
    String date,
    String pageCount,
    BuildContext context,
    String teacherName,
    String studentName,
    String userType, {
    String? storedDateWithPrefix,
    Future<void> Function(Map<String, dynamic> change)? onGradesChanged,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(),
              SizedBox(height: 10),
              Text("جارٍ الحذف..."),
            ],
          ),
        );
      },
    );

    try {
      final dateWithPrefix = storedDateWithPrefix ??
          (status == "New" ? "N-$date" : "R-$date");

      if (GradeOfflineSync.isPendingEntry(dateWithPrefix)) {
        hideLoadingDialog(context);
        await GradeOfflineSync.enqueueDelete(
          branch: branch,
          section: section,
          studentId: studentID,
          partId: partID,
          pageId: pageID,
          selectedDate: date,
          dateWithPrefix: dateWithPrefix,
          pageCount: double.tryParse(pageCount) ?? 1.0,
        );
        if (onGradesChanged != null) {
          await onGradesChanged({
            'partId': partID,
            'pageId': pageID,
            'selectedDate': date,
            'dateWithPrefix': dateWithPrefix,
            'pageCount': double.tryParse(pageCount) ?? 1.0,
            'isDelete': true,
          });
        }
        showToast('تم إلغاء التغيير المحلي');
        return;
      }

      if (!await hasNetworkConnection()) {
        hideLoadingDialog(context);
        await GradeOfflineSync.enqueueDelete(
          branch: branch,
          section: section,
          studentId: studentID,
          partId: partID,
          pageId: pageID,
          selectedDate: date,
          dateWithPrefix: dateWithPrefix,
          pageCount: double.tryParse(pageCount) ?? 1.0,
        );
        if (onGradesChanged != null) {
          await onGradesChanged({
            'partId': partID,
            'pageId': pageID,
            'selectedDate': date,
            'dateWithPrefix': dateWithPrefix,
            'pageCount': double.tryParse(pageCount) ?? 1.0,
            'isDelete': true,
          });
        }
        showToast('تم الحذف محليًا — سيتم المزامنة عند الاتصال');
        return;
      }

      final firestore.FirebaseFirestore firestore1 =
          firestore.FirebaseFirestore.instance;

      final partDocRef = firestore1
          .collection("branches")
          .doc(branch)
          .collection("sections")
          .doc(section)
          .collection("students")
          .doc(studentID)
          .collection("parts")
          .doc(partID);

      final recapDocRef = firestore1
          .collection("branches")
          .doc(branch)
          .collection("sections")
          .doc(section)
          .collection("students")
          .doc(studentID)
          .collection("recap")
          .doc(date.split('-')[0]);

      final pageDocRef = partDocRef.collection("pages").doc(pageID);
      final deleted = await updatepartsAndRecapafterdelete(
        pageDocRef: pageDocRef,
        recapDocRef: recapDocRef,
        selectedDate: date,
        dateWithPrefix: dateWithPrefix,
        pageCount: pageCount,
      );

      if (!deleted) {
        hideLoadingDialog(context);
        return;
      }

      if (onGradesChanged != null) {
        await onGradesChanged({
          'partId': partID,
          'pageId': pageID,
          'selectedDate': date,
          'dateWithPrefix': dateWithPrefix,
          'pageCount': double.tryParse(pageCount) ?? 1.0,
          'isDelete': true,
        });
      } else {
        hideLoadingDialog(context);
      }
    } catch (e) {
      hideLoadingDialog(context);
      showToast('خطأ أثناء الحذف: $e');
    }
  }
  
  Future<bool> updatepartsAndRecapafterdelete({
  required firestore.DocumentReference pageDocRef,
  required firestore.DocumentReference recapDocRef,
  required String selectedDate,
  required String dateWithPrefix,
  required String pageCount,
  bool showSuccessToast = true,
  bool allowAlreadyApplied = false,
}) async {

  final pageDoc = await pageDocRef.get();

  if (pageDoc.exists) {
    final data = pageDoc.data() as Map<String, dynamic>?; // Cast explicite à Map<String, dynamic>
    final studyHistory = List<String>.from(data?['studyHistory'] ?? []);

    // Vérifier si dateWithPrefix est présent dans studyHistory
    if (studyHistory.contains(dateWithPrefix)) {
      studyHistory.remove(dateWithPrefix); // Supprimer dateWithPrefix




      
      /*
      if (studyHistory.isEmpty) {
        await pageDocRef.delete(); // Supprimer le document si studyHistory est vide
      } else {
        await pageDocRef.update({'studyHistory': studyHistory}); // Mettre à jour studyHistory
      }
      */
       if (studyHistory.isEmpty) {
        await pageDocRef.delete(); // Supprimer le document si studyHistory est vide
      } else {
        // Extraire la dernière date sans le préfixe et mettre à jour lastData
        String? lastDate;
        if (studyHistory.isNotEmpty) {
          String lastEntry = studyHistory.last; // Dernier élément de la liste
          List<String> parts = lastEntry.split('-');
          if (parts.length > 1) {
            lastDate = parts.sublist(1).join('-'); // Supprime le premier élément (préfixe)
          }
        }

        final Map<String, dynamic> updateData = {'studyHistory': studyHistory};
        if (lastDate != null) {
          updateData['lastData'] = lastDate;
        }

        await pageDocRef.update(updateData);
      }









      // Mettre à jour le récapitulatif après suppression
      await updaterecapafterdelete(
        selectedDate,
        dateWithPrefix,
        recapDocRef,
        double.tryParse(pageCount) ?? 1,
      );

      if (showSuccessToast) {
        showToast("تم حذف الصفحة بنجاح");
      }
      return true;
    } else {
      if (allowAlreadyApplied) return true;
      if (showSuccessToast) {
        showToast("التاريخ غير موجود في السجل");
      }
      return false;
    }

  } else {
    if (allowAlreadyApplied) return true;
    if (showSuccessToast) {
      showToast("المستند غير موجود");
    }
    return false;
  }
}

  Future<void> deleteTimelinePagesBatch({
    required String branch,
    required String section,
    required String studentID,
    required List<Map<String, dynamic>> items,
    required BuildContext context,
    required String teacherName,
    required String studentName,
    required String userType,
    Future<void> Function(List<Map<String, dynamic>> changes)?
        onBatchGradesChanged,
  }) async {
    if (items.isEmpty) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 10),
              Text('جارٍ حذف ${items.length} صفحة...'),
            ],
          ),
        );
      },
    );

    final changes = <Map<String, dynamic>>[];

    try {
      if (!await hasNetworkConnection()) {
        for (final item in items) {
          final partID = item['partId']?.toString() ?? '';
          final pageID = item['pageId']?.toString() ?? '';
          final status = item['status']?.toString() ?? 'New';
          final date = item['selectedDate']?.toString() ?? '';
          final pageCount = item['pageCount']?.toString() ?? '1';
          if (partID.isEmpty || pageID.isEmpty || date.isEmpty) continue;

          final dateWithPrefix = item['dateWithPrefix']?.toString() ??
              (status == 'New' ? 'N-$date' : 'R-$date');

          await GradeOfflineSync.enqueueDelete(
            branch: branch,
            section: section,
            studentId: studentID,
            partId: partID,
            pageId: pageID,
            selectedDate: date,
            dateWithPrefix: dateWithPrefix,
            pageCount: double.tryParse(pageCount) ?? 1.0,
          );
          changes.add({
            'partId': partID,
            'pageId': pageID,
            'selectedDate': date,
            'dateWithPrefix': dateWithPrefix,
            'pageCount': double.tryParse(pageCount) ?? 1.0,
            'isDelete': true,
          });
        }

        hideLoadingDialog(context);
        if (changes.isEmpty) {
          showToast('لم يتم حذف أي صفحة');
          return;
        }
        if (onBatchGradesChanged != null) {
          await onBatchGradesChanged(changes);
        }
        showToast('تم الحذف محليًا — سيتم المزامنة عند الاتصال');
        return;
      }

      final firestore.FirebaseFirestore firestore1 =
          firestore.FirebaseFirestore.instance;

      for (final item in items) {
        final partID = item['partId']?.toString() ?? '';
        final pageID = item['pageId']?.toString() ?? '';
        final status = item['status']?.toString() ?? 'New';
        final date = item['selectedDate']?.toString() ?? '';
        final pageCount = item['pageCount']?.toString() ?? '1';
        if (partID.isEmpty || pageID.isEmpty || date.isEmpty) continue;

        final dateWithPrefix =
            item['dateWithPrefix']?.toString() ??
                (status == 'New' ? 'N-$date' : 'R-$date');

        if (GradeOfflineSync.isPendingEntry(dateWithPrefix)) {
          await GradeOfflineSync.enqueueDelete(
            branch: branch,
            section: section,
            studentId: studentID,
            partId: partID,
            pageId: pageID,
            selectedDate: date,
            dateWithPrefix: dateWithPrefix,
            pageCount: double.tryParse(pageCount) ?? 1.0,
          );
          changes.add({
            'partId': partID,
            'pageId': pageID,
            'selectedDate': date,
            'dateWithPrefix': dateWithPrefix,
            'pageCount': double.tryParse(pageCount) ?? 1.0,
            'isDelete': true,
          });
          continue;
        }

        final partDocRef = firestore1
            .collection('branches')
            .doc(branch)
            .collection('sections')
            .doc(section)
            .collection('students')
            .doc(studentID)
            .collection('parts')
            .doc(partID);

        final recapDocRef = firestore1
            .collection('branches')
            .doc(branch)
            .collection('sections')
            .doc(section)
            .collection('students')
            .doc(studentID)
            .collection('recap')
            .doc(date.split('-')[0]);

        final pageDocRef = partDocRef.collection('pages').doc(pageID);
        final deleted = await updatepartsAndRecapafterdelete(
          pageDocRef: pageDocRef,
          recapDocRef: recapDocRef,
          selectedDate: date,
          dateWithPrefix: dateWithPrefix,
          pageCount: pageCount,
          showSuccessToast: false,
        );
        if (!deleted) continue;

        changes.add({
          'partId': partID,
          'pageId': pageID,
          'selectedDate': date,
          'dateWithPrefix': dateWithPrefix,
          'pageCount': double.tryParse(pageCount) ?? 1.0,
          'isDelete': true,
        });
      }

      hideLoadingDialog(context);

      if (changes.isEmpty) {
        showToast('لم يتم حذف أي صفحة');
        return;
      }

      if (onBatchGradesChanged != null) {
        await onBatchGradesChanged(changes);
        showToast('تم حذف ${changes.length} صفحة');
      } else {
        showToast('تم حذف ${changes.length} صفحة');
      }
    } catch (e) {
      hideLoadingDialog(context);
      showToast('خطأ أثناء الحذف: $e');
    }
  }
  
  Future<void> updaterecapafterdelete(
  String selectedDate,
  String dateWithPrefix,
  firestore.DocumentReference recapDocRef,
  double pageCount,
) async {
  try {
    final month = selectedDate.split('-')[1]; // Extract month
    final norr = dateWithPrefix.split('-')[0]; // Extract prefix (N or R)
    String lastRecap = "", newRecap = "";

    final recapSnapshot = await recapDocRef.get();

    if (!recapSnapshot.exists) {
          showToast("error 1");
          return;
    } else {
      final data = recapSnapshot.data() as Map<String, dynamic>;

      if (!data.containsKey(month)) {
         showToast("Error 2");
         return;
      } else {
        // Update the recap for the month
        lastRecap = data[month] as String;
        newRecap = updateRecapstringOneMonth(lastRecap, pageCount, norr, true);
        await recapDocRef.update({
          month: newRecap,
        });
      }
    }
  } catch (e) {
    showToast("خطأ في إزالة الملخص: $e");
  }
}
  String updateRecapstringOneMonth( String lastRecap, double pageCount, String norr, bool remove ) {

      final recapParts = lastRecap
        .split(",")
        .where((part) => part.isNotEmpty)
        .toList();

  final updatedRecap = <String>[];
  bool foundNorr = false;

  for (final part in recapParts) {
    final partComponents = part.split("-");
    if (partComponents.length != 2) continue;

    final prefix = partComponents[0];
    double value = double.tryParse(partComponents[1]) ?? 0.0;

    // Handle "N" and "R" prefixes
    if ((prefix == "N" || prefix == "R") && prefix == norr) {
      foundNorr = true;
      // Only modify "N" when remove is true
      if (remove) {
        value -= pageCount;
        value = value < 0 ? 0 : value; // Don't let the value go negative
      } else {
        value += pageCount;
      }
      updatedRecap.add("$prefix-$value");
    } 
    // If the part is "A" or "P", keep it unchanged
    else if (prefix == "A" || prefix == "P") {
      updatedRecap.add(part);
    } 
    // If it's neither "N", "R", "A", nor "P", simply keep the part unchanged
    else {
      updatedRecap.add(part);
    }
  }

  // If norr was not found and remove is false, add it with an initial value
  if (!foundNorr && norr != "NA" && !remove) {
    updatedRecap.add("$norr-$pageCount");
  }

  return updatedRecap.join(",");
}
  
//ٍ end grade timeline

// Attendance recap — derived from per-day attendance (one entry per day).
// Month strings look like: "N-12.5,R-3,P-10,A-2". Attendance must only
// replace P/A — never wipe N/R (supervisor/director stats depend on them).

String _attendanceRecapMonthValue(int present, int absent) {
  final segments = <String>[];
  if (present > 0) segments.add('P-$present');
  if (absent > 0) segments.add('A-$absent');
  return segments.join(',');
}

/// Keep non-attendance segments (N/R/…) and replace P/A with fresh counts.
String mergeAttendanceIntoRecapMonth(
  String? existingMonthValue,
  int present,
  int absent,
) {
  final kept = <String>[];
  if (existingMonthValue != null && existingMonthValue.isNotEmpty) {
    for (final part in existingMonthValue.split(',')) {
      if (part.isEmpty) continue;
      final prefix = part.split('-').first;
      if (prefix == 'P' || prefix == 'A') continue;
      kept.add(part);
    }
  }
  final attendancePart = _attendanceRecapMonthValue(present, absent);
  if (attendancePart.isEmpty) return kept.join(',');
  if (kept.isEmpty) return attendancePart;
  return '${kept.join(',')},$attendancePart';
}

/// Replace N/R with page-derived totals; keep existing P/A (and other) segments.
String mergeLevelsIntoRecapMonth(
  String? existingMonthValue,
  double nCount,
  double rCount,
) {
  final kept = <String>[];
  if (existingMonthValue != null && existingMonthValue.isNotEmpty) {
    for (final part in existingMonthValue.split(',')) {
      if (part.isEmpty) continue;
      final prefix = part.split('-').first;
      if (prefix == 'N' || prefix == 'R') continue;
      kept.add(part);
    }
  }
  if (nCount > 0) {
    kept.insert(0, nCount == nCount.roundToDouble() ? 'N-${nCount.toInt()}' : 'N-$nCount');
  }
  if (rCount > 0) {
    final rSeg =
        rCount == rCount.roundToDouble() ? 'R-${rCount.toInt()}' : 'R-$rCount';
    final nIndex = kept.indexWhere((s) => s.startsWith('N-'));
    if (nIndex >= 0) {
      kept.insert(nIndex + 1, rSeg);
    } else {
      kept.insert(0, rSeg);
    }
  }
  return kept.join(',');
}

bool recapMonthMissingLevels(String? monthValue) {
  if (monthValue == null || monthValue.isEmpty) return true;
  return !RegExp(r'(^|,)N-').hasMatch(monthValue) &&
      !RegExp(r'(^|,)R-').hasMatch(monthValue);
}

void _countAttendanceForMonth(
  Map<String, dynamic> attendanceYearMap,
  int month, {
  required void Function(int present, int absent) onCounted,
}) {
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

Future<void> syncAttendanceRecapForMonth({
  required firestore.DocumentReference recapDocRef,
  required firestore.DocumentReference attendanceYearDocRef,
  required int month,
}) async {
  final snap = await attendanceYearDocRef.get();
  final rawData = snap.data();
  final attendanceMap = rawData is Map
      ? Map<String, dynamic>.from(rawData)
      : <String, dynamic>{};
  await syncAttendanceRecapForMonthFromMap(
    recapDocRef: recapDocRef,
    attendanceYearMap: attendanceMap,
    month: month,
  );
}

Future<void> syncAttendanceRecapForMonthFromMap({
  required firestore.DocumentReference recapDocRef,
  required Map<String, dynamic> attendanceYearMap,
  required int month,
}) async {
  final monthString = month.toString().padLeft(2, '0');
  final unpadded = month.toString();
  var present = 0;
  var absent = 0;
  _countAttendanceForMonth(attendanceYearMap, month, onCounted: (p, a) {
    present = p;
    absent = a;
  });

  // Fail closed: never write P/A-only if we could not read existing N/R.
  String? existingMonthValue;
  try {
    final existingSnap = await recapDocRef.get();
    if (existingSnap.exists) {
      final data = existingSnap.data();
      if (data is Map) {
        existingMonthValue =
            data[monthString]?.toString() ?? data[unpadded]?.toString();
      }
    }
  } catch (e) {
    debugPrint(
      'Aborting attendance recap merge; could not read existing recap: $e',
    );
    return;
  }

  final monthValue =
      mergeAttendanceIntoRecapMonth(existingMonthValue, present, absent);
  if (monthValue.isEmpty) {
    await recapDocRef.set(
      {
        monthString: firestore.FieldValue.delete(),
        unpadded: firestore.FieldValue.delete(),
      },
      firestore.SetOptions(merge: true),
    );
  } else {
    await recapDocRef.set(
      {
        monthString: monthValue,
        // Normalize away legacy unpadded keys ("7") once padded ("07") is set.
        if (unpadded != monthString) unpadded: firestore.FieldValue.delete(),
      },
      firestore.SetOptions(merge: true),
    );
  }
}

Future<void> syncAttendanceRecapForYear({
  required firestore.DocumentReference recapDocRef,
  required Map<String, dynamic> attendanceYearMap,
}) async {
  // Fail closed: never rebuild a year of P/A if existing N/R could not be read.
  Map<String, dynamic> existingMonths = {};
  try {
    final existingSnap = await recapDocRef.get();
    if (existingSnap.exists) {
      final data = existingSnap.data();
      if (data is Map) {
        existingMonths = Map<String, dynamic>.from(data);
      }
    }
  } catch (e) {
    debugPrint(
      'Aborting yearly attendance recap merge; could not read existing recap: $e',
    );
    return;
  }

  final update = <String, dynamic>{};

  for (var month = 1; month <= 12; month++) {
    var present = 0;
    var absent = 0;
    _countAttendanceForMonth(attendanceYearMap, month, onCounted: (p, a) {
      present = p;
      absent = a;
    });

    final monthString = month.toString().padLeft(2, '0');
    final unpadded = month.toString();
    final existing = existingMonths[monthString]?.toString() ??
        existingMonths[unpadded]?.toString();
    final monthValue = mergeAttendanceIntoRecapMonth(existing, present, absent);
    if (monthValue.isEmpty) {
      if (existingMonths.containsKey(monthString) ||
          existingMonths.containsKey(unpadded)) {
        update[monthString] = firestore.FieldValue.delete();
        if (unpadded != monthString) {
          update[unpadded] = firestore.FieldValue.delete();
        }
      }
    } else {
      update[monthString] = monthValue;
      if (unpadded != monthString && existingMonths.containsKey(unpadded)) {
        update[unpadded] = firestore.FieldValue.delete();
      }
    }
  }

  if (update.isEmpty) return;
  await recapDocRef.set(update, firestore.SetOptions(merge: true));
}

/// Repair wiped N/R on recap months from page studyHistory, keeping P/A.
/// Only writes months that currently lack N/R but pages have grade counts.
Future<Map<String, dynamic>> healRecapNrFromParts({
  required String branch,
  required String section,
  required String studentID,
  required Map<String, dynamic> partsData,
  Map<String, dynamic>? inMemoryRecap,
}) async {
  final grouped = getGroupedCounts(partsData);
  if (grouped.isEmpty) return inMemoryRecap ?? {};

  final studentRef = firestore.FirebaseFirestore.instance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(section)
      .collection('students')
      .doc(studentID);

  final healed = inMemoryRecap == null
      ? <String, dynamic>{}
      : Map<String, dynamic>.from(inMemoryRecap);

  for (final yearEntry in grouped.entries) {
    final year = yearEntry.key;
    final recapRef = studentRef.collection('recap').doc(year);
    Map<String, dynamic> existingMonths = {};
    try {
      final snap = await recapRef.get();
      if (snap.exists && snap.data() is Map) {
        existingMonths = Map<String, dynamic>.from(snap.data() as Map);
      }
    } catch (e) {
      debugPrint('healRecapNrFromParts read failed $studentID/$year: $e');
      continue;
    }

    final update = <String, dynamic>{};
    yearEntry.value.forEach((monthRaw, counts) {
      final month = monthRaw.toString().padLeft(2, '0');
      final unpadded = int.tryParse(month)?.toString() ?? monthRaw.toString();
      final n = (counts['N'] ?? 0).toDouble();
      final r = (counts['R'] ?? 0).toDouble();
      if (n <= 0 && r <= 0) return;

      final existing = existingMonths[month]?.toString() ??
          existingMonths[unpadded]?.toString();
      if (!recapMonthMissingLevels(existing)) return;

      final merged = mergeLevelsIntoRecapMonth(existing, n, r);
      if (merged.isEmpty) return;
      update[month] = merged;
      if (unpadded != month) {
        update[unpadded] = firestore.FieldValue.delete();
      }
    });

    if (update.isEmpty) continue;
    try {
      await recapRef.set(update, firestore.SetOptions(merge: true));
      final yearMap = healed.putIfAbsent(year, () => <String, dynamic>{})
          as Map<String, dynamic>;
      update.forEach((key, value) {
        if (value is firestore.FieldValue) {
          yearMap.remove(key);
        } else {
          yearMap[key] = value;
        }
      });
    } catch (e) {
      debugPrint('healRecapNrFromParts write failed $studentID/$year: $e');
    }
  }

  return healed;
}

Future<void> updateAttendanceRecap(
  firestore.DocumentReference recapDocRef,
  int month,
  bool isPresent, {
  firestore.DocumentReference? attendanceYearDocRef,
}) async {
  if (attendanceYearDocRef != null) {
    await syncAttendanceRecapForMonth(
      recapDocRef: recapDocRef,
      attendanceYearDocRef: attendanceYearDocRef,
      month: month,
    );
    return;
  }

  // Legacy fallback: increment (avoid for new code paths).
  final recapSnapshot = await recapDocRef.get();
  final monthString = month.toString().padLeft(2, '0');
  final aorp = isPresent ? 'P' : 'A';
  if (!recapSnapshot.exists) {
    await recapDocRef.set({monthString: '$aorp-1'});
  } else {
    final data = recapSnapshot.data() as Map<String, dynamic>;
    if (!data.containsKey(monthString)) {
      await recapDocRef.update({monthString: '$aorp-1'});
    } else {
      final lastrecap = '${data[monthString]}';
      final newrecap = updatestringAttendanceRecap(lastrecap, aorp);
      await recapDocRef.update({monthString: newrecap});
    }
  }
}
String updatestringAttendanceRecap(String lastrecap, String aorp) {
  // Case 1: If lastrecap is empty, return "$aorp-1"
  if (lastrecap.isEmpty) {
    return "$aorp-1";
  }

  // Split the lastrecap into parts by commas
  List<String> parts = lastrecap.split(',');

  bool foundCategory = false;

  // Loop through the parts to find and update the corresponding category
  for (int i = 0; i < parts.length; i++) {
    List<String> partComponents = parts[i].split('-');
    
    // Ensure the part has two components (category and number)
    if (partComponents.length == 2) {
      String category = partComponents[0];
      double count = double.parse(partComponents[1]);      
      // If the category matches the aorp, increment the count
      if (category == aorp) {
        parts[i] = "$category-${count + 1}";
        foundCategory = true;
        break;
      }
    }
  }

  // If the category wasn't found, add it with "-1"
  if (!foundCategory) {
    parts.add("$aorp-1");
  }

  // Return the updated string, joining all parts back together with commas
  return parts.join(',');
}
// Helper function to convert month number to Arabic month name
String getMonthNameInArabic(String month) {
    month = month.padLeft(2, '0');
  switch (month) {
    case '01' :
      return 'كانون الثاني';
    case '02':
      return 'شباط';
    case '03':
      return 'آذار';
    case '04':
      return 'نيسان';
    case '05':
      return 'أيار';
    case '06':
      return 'حزيران';
    case '07':
      return 'تموز';
    case '08':
      return 'آب';
    case '09':
      return 'أيلول';
    case '10':
      return 'تشرين الأول';
    case '11':
      return 'تشرين الثاني';
    case '12':
      return 'كانون الأول';
    default:
      return '';
  }
}

// Helper function to get day name in Arabic
String getDayNameInArabic(String daymonth, String year) {
  // Ensure the monthDay format is correct (e.g., "5-8" becomes "2025-05-08")
  List<String> parts = daymonth.split('-');
  String formattedDay = parts[0].padLeft(2, '0'); // Ensure month has two digits
  String formattedMonth = parts[1].padLeft(2, '0'); // Ensure day has two digits

  // Create a properly formatted date string
  String formattedDate = "$year-$formattedMonth-$formattedDay";

  // Parse the formatted date
  DateTime date = DateTime.parse(formattedDate);

  // Return the day of the week in Arabic with the day number
  String dayName = '';
  switch (date.weekday) {
    case DateTime.monday:
      dayName = "الاثنين";
      break;
    case DateTime.tuesday:
      dayName = "الثلاثاء";
      break;
    case DateTime.wednesday:
      dayName = "الأربعاء";
      break;
    case DateTime.thursday:
      dayName = "الخميس";
      break;
    case DateTime.friday:
      dayName = "الجمعة";
      break;
    case DateTime.saturday:
      dayName = "السبت";
      break;
    case DateTime.sunday:
      dayName = "الأحد";
      break;
    default:
      return ''; // Default case for unexpected input
  }

  // Return the day name and the day number (e.g., "الاثنين 8")
  return "$dayName ${int.parse(formattedDay)}";
}
/// Lightweight refresh after a grade edit — parts + recap only (no attendance/homework).
Future<Map<String, dynamic>> refreshStudentGradeData({
  required String branch,
  required String section,
  required String studentId,
  required String studentName,
  String? partId,
  String? recapYear,
}) async {
  if (partId != null) {
    final pagesFuture = fetchPagesForPart(
      branch: branch,
      section: section,
      studentDocId: studentId,
      partDocId: partId,
      sqlDatabaseHelper: sqlDatabaseHelper,
    );
    final recapFuture = recapYear != null
        ? fetchStudentRecapYear(
            branch: branch,
            section: section,
            studentId: studentId,
            year: recapYear,
          )
        : Future<Map<String, dynamic>>.value({});

    final results = await Future.wait([pagesFuture, recapFuture]);
    final pages = results[0] as Map<String, dynamic>;
    final yearRecap = results[1] as Map<String, dynamic>;

    return {
      'partId': partId,
      'pages': pages,
      if (recapYear != null && yearRecap.isNotEmpty) 'recapYear': recapYear,
      if (recapYear != null) 'recap': {recapYear: yearRecap},
    };
  }

  final results = await Future.wait([
    fetchAndSaveParts(
      branch: branch,
      section: section,
      studentID: studentId,
      sqlDatabaseHelper: sqlDatabaseHelper,
    ),
    fetchAndSaveRecap(
      studentname: studentName,
      studentid: studentId,
      sectionName: section,
      branch: branch,
      preferCache: false,
    ),
  ]);

  return {
    'studentParts': results[0] as Map<String, dynamic>,
    'studentRecap': results[1] as Map<String, dynamic>,
  };
}

Future<void> persistStudentGradePartsLocally({
  required String studentId,
  required Map<String, dynamic> studentParts,
}) async {
  if (kIsWeb || studentId.isEmpty) return;
  await sqlDatabaseHelper.replaceStudentGradePartsInSqlite(
    studentID: studentId,
    studentParts: studentParts,
  );
}

/// Fetches recap for a single school year only.
Future<Map<String, dynamic>> fetchStudentRecapYear({
  required String branch,
  required String section,
  required String studentId,
  required String year,
}) async {
  final doc = await firestore.FirebaseFirestore.instance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(section)
      .collection('students')
      .doc(studentId)
      .collection('recap')
      .doc(year)
      .get();

  if (!doc.exists) return {};
  return Map<String, dynamic>.from(doc.data() ?? {});
}

void showLoadingDialog(
  BuildContext context, {
  String message = 'جاري التحميل...',
  String? subtitle,
}) {
  unawaited(AppDialogs.showLoading(
    context,
    message: message,
    subtitle: subtitle,
  ));
}

void hideLoadingDialog(BuildContext context) {
  AppDialogs.hideLoading(context);
}

/// Closes grade-edit overlays without popping the grades page route.
void closeGradeEditOverlays(
  BuildContext context, {
  bool closeLoading = true,
  bool closeFormDialog = true,
}) {
  if (closeLoading) {
    hideLoadingDialog(context);
  }
  if (!closeFormDialog) return;
  final navigator = Navigator.of(context, rootNavigator: true);
  if (navigator.canPop()) {
    navigator.pop();
  }
}
bool isBranchDropdownVisible(String selectedUserType) {
   return selectedUserType != 'مسؤول البيانات' &&
       selectedUserType != 'المدراء' &&
       selectedUserType != 'المشرفون';
 }
Future<List<String>> fetchSectionsData(String selectedBranch) async {
  List<String> fetchedSections = [];
  try {
    // Get the reference to the 'sections' collection for the selected branch
    firestore.QuerySnapshot sectionsSnapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(selectedBranch)
        .collection('sections')
        .get();

    // Check if there are any sections under this branch
    if (sectionsSnapshot.docs.isNotEmpty) {
      // Iterate through the section documents and add the section names (document IDs)
      for (var sectionDoc in sectionsSnapshot.docs) {
        String sectionName = sectionDoc.id; // The document ID is the section name
        if (sectionName.isNotEmpty && !fetchedSections.contains(sectionName)) {
          fetchedSections.add(sectionName);
        }
      }
    } else {
      debugPrint('No sections found for the branch: $selectedBranch.');
    }
  } catch (e) {
    debugPrint('Error fetching sections: $e');
  }

  return fetchedSections;
}



    double calculateFontSize(BuildContext context, String text) {
    double maxFontSize = 25;
    double minFontSize = 14;
    double availableWidth = MediaQuery.of(context).size.width * 0.6;

    TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: maxFontSize, fontWeight: FontWeight.bold),
      ),
      maxLines: 1,
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: availableWidth);

    if (painter.didExceedMaxLines) {
      while (painter.didExceedMaxLines && maxFontSize > minFontSize) {
        maxFontSize -= 1;
        painter.text = TextSpan(
          text: text,
          style: TextStyle(fontSize: maxFontSize, fontWeight: FontWeight.bold),
        );
        painter.layout(maxWidth: availableWidth);
      }
    }

    return maxFontSize;
  }
////////////////////////////////////////////////////////////////////////////////////////////////// download SQL database
/// Student

Future<Map<String, dynamic>> downloadStudentDatabase({
  required String section,
  required String studentName,
  String? studentId,
  StudentSyncMode mode = StudentSyncMode.full,
  bool clearLocal = false,
  Map<String, dynamic>? existingParts,
  bool includeHomeworks = true,
}) async {
  try {
    if (!await hasNetworkConnection()) {
      throw Exception('غير متصل بالانترنت');
    }

    if (!kIsWeb && clearLocal) {
      await deleteLocalDatabase();
    }

    final db = firestore.FirebaseFirestore.instance;
    final branchRef = db
        .collection('branches')
        .doc(globalcurrentuserbranch)
        .collection('sections')
        .doc(section);

    studentId ??= await getCachedStudentDocId();

    firestore.DocumentSnapshot<Map<String, dynamic>> studentDoc;
    firestore.DocumentSnapshot<Map<String, dynamic>>? teacherDoc;

    if (studentId != null && studentId.isNotEmpty) {
      final results = await Future.wait([
        branchRef.collection('students').doc(studentId).get(),
        branchRef.collection('teachers').limit(1).get(),
      ]);
      studentDoc = results[0] as firestore.DocumentSnapshot<Map<String, dynamic>>;
      final teacherSnap = results[1] as firestore.QuerySnapshot<Map<String, dynamic>>;
      teacherDoc =
          teacherSnap.docs.isNotEmpty ? teacherSnap.docs.first : null;
      if (!studentDoc.exists) {
        throw Exception('لم يتم العثور على الطالب');
      }
    } else {
      final results = await Future.wait([
        branchRef
            .collection('students')
            .where('name', isEqualTo: studentName)
            .limit(1)
            .get(),
        branchRef.collection('teachers').limit(1).get(),
      ]);
      final studentSnap =
          results[0] as firestore.QuerySnapshot<Map<String, dynamic>>;
      final teacherSnap =
          results[1] as firestore.QuerySnapshot<Map<String, dynamic>>;
      if (studentSnap.docs.isEmpty) {
        throw Exception('لم يتم العثور على الطالب');
      }
      studentDoc = studentSnap.docs.first;
      teacherDoc =
          teacherSnap.docs.isNotEmpty ? teacherSnap.docs.first : null;
      studentId = studentDoc.id;
    }

    final studentInfo = {
      'studentID': studentDoc.id,
      'studentName': studentDoc.data()?['name'] ?? studentName,
      'birthday': studentDoc.data()?['birthday'] ?? '',
      'studentGender': studentDoc.data()?['gender'] ?? '',
      'sectionName': section,
      'teacherName': teacherDoc?.data()?['name'] ?? '',
      'studentPhone': studentDoc.data()?['phone'] ?? '',
    };

    if (!kIsWeb) {
      await sqlDatabaseHelper.insertStudent(studentInfo);
    }

    final syncFutures = <Future<dynamic>>[
      fetchAndSaveAttendances(
        studentID: studentDoc.id,
        sectionName: section,
      ),
    ];

    if (includeHomeworks) {
      syncFutures.add(
        fetchAndSaveHomeworks(
          studentid: studentDoc.id,
          studentname: studentInfo['studentName']?.toString() ?? studentName,
          sectionName: section,
        ),
      );
    }

    if (mode == StudentSyncMode.full) {
      syncFutures.insert(
        0,
        fetchAndSaveParts(
          branch: globalcurrentuserbranch,
          section: section,
          studentID: studentDoc.id,
          sqlDatabaseHelper: sqlDatabaseHelper,
        ),
      );
    }

    final syncResults = await Future.wait(syncFutures);

    Map<String, dynamic> partsData;
    Map<String, dynamic> attendancesData;
    Map<String, dynamic> homeworkData;

    if (mode == StudentSyncMode.full) {
      partsData = syncResults[0] as Map<String, dynamic>;
      attendancesData = syncResults[1] as Map<String, dynamic>;
      homeworkData = includeHomeworks
          ? syncResults[2] as Map<String, dynamic>
          : <String, dynamic>{};
    } else {
      partsData = existingParts ?? <String, dynamic>{};
      attendancesData = syncResults[0] as Map<String, dynamic>;
      homeworkData = includeHomeworks
          ? syncResults[1] as Map<String, dynamic>
          : <String, dynamic>{};
    }

    studentHomeworks = homeworkData;

    final payload = {
      'studentInfo': studentInfo,
      'studentParts': partsData,
      'studentAttendances': attendancesData,
      'studentHomeworks': homeworkData,
    };

    StudentSessionCache.write(
      globalcurrentuserbranch,
      studentName,
      payload,
    );

    return payload;
  } catch (e) {
    showToast('خطأ في تحميل بيانات الطالب: $e');
    rethrow;
  }
}

Future<Map<String, dynamic>> fetchAndSaveParts({
  required String branch,
  required String section,
  required String studentID,
  required SQLDatabaseHelper sqlDatabaseHelper,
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

  final Map<String, dynamic> partsData = {};
  if (partsSnapshot.docs.isEmpty) return partsData;

  final partResults = await mapConcurrent(
    partsSnapshot.docs,
    (partDoc) async {
      final pagesData = await fetchPagesForPart(
        branch: branch,
        section: section,
        studentDocId: studentID,
        partDocId: partDoc.id,
        sqlDatabaseHelper: sqlDatabaseHelper,
      );

      return {
        'partRow': {'partID': partDoc.id, 'studentID': studentID},
        'partEntry': {
          partDoc.id: {
            'partID': partDoc.id,
            'pages': pagesData,
          },
        },
      };
    },
    concurrency: supervisorFetchConcurrency,
  );

  final partDataBatch = partResults.map((r) => r['partRow'] as Map<String, dynamic>).toList();
  for (final result in partResults) {
    partsData.addAll(result['partEntry'] as Map<String, dynamic>);
  }

  if (!kIsWeb && partDataBatch.isNotEmpty) {
    await sqlDatabaseHelper.insertPartsBulk(partDataBatch);
  }

  return partsData;
}

Future<Map<String, dynamic>> fetchPagesForPart({
  required String branch,
  required String section,
  required String studentDocId,
  required String partDocId,
  required SQLDatabaseHelper sqlDatabaseHelper,
}) async {
  final pagesSnapshot = await firestore.FirebaseFirestore.instance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(section)
      .collection('students')
      .doc(studentDocId)
      .collection('parts')
      .doc(partDocId)
      .collection('pages')
      .get();

  final Map<String, dynamic> pagesData = {};

  if (pagesSnapshot.docs.isEmpty) return pagesData;

  final pageResults = await Future.wait(
    pagesSnapshot.docs.map((pageDoc) async {
      final pageData = pageDoc.data();
      final pageDataToSave = {
        'pageID': pageDoc.id,
        'partID': partDocId,
        'studentID': studentDocId,
        'lastData': pageData['lastData'],
        'studyHistory': pageData['studyHistory']?.join(","),
        'toAya': pageData['toAya'],
        'pagenumber': pageData['pagenumber'],
      };

      return {
        'row': pageDataToSave,
        'entry': {
          pageDoc.id: {
            'lastData': pageData['lastData'],
            'studyHistory': pageData['studyHistory'] ?? [],
            'pagenumber': pageData['pagenumber'],
            'toAya': pageData['toAya'],
          },
        },
      };
    }),
  );

  final pageDataBatch =
      pageResults.map((r) => r['row'] as Map<String, dynamic>).toList();
  for (final result in pageResults) {
    pagesData.addAll(result['entry'] as Map<String, dynamic>);
  }

  if (!kIsWeb && pageDataBatch.isNotEmpty) {
    await sqlDatabaseHelper.insertPagesBulk(pageDataBatch);
  }

  return pagesData;
}

Future<Map<String, dynamic>> fetchAndSaveHomeworks({
  required String studentname,
  required String studentid,
  required String sectionName,
  bool clearBeforeInsert = false,
}) async {
  final Map<String, dynamic> studentHomeworksMap = {};
  final List<Map<String, dynamic>> homeworkBatch = [];

  // Reference to the specific student's homework in the Realtime Database
  final studentHomeworkRef = realtimedatabase.FirebaseDatabase.instance.ref()
      .child('homeworks')
      .child('branches')
      .child(globalcurrentuserbranch) // Ensure `globalcurrentuserbranch` is defined
      .child('sections')
      .child(sectionName)
      .child('students')
      .child(studentid)
      .child(studentname);

  // Fetch homework data from the Realtime Database
  final realtimedatabase.DataSnapshot studentHomeworkSnapshot =
      await studentHomeworkRef.get();
  if (!kIsWeb && clearBeforeInsert) {
    await sqlDatabaseHelper.clearAllHomeworks(studentid);
  }
  if (studentHomeworkSnapshot.exists) {
    final studentHomeworks = studentHomeworkSnapshot.value;
    
    if (studentHomeworks is Map) {
      // Iterate over each date in the homework data
      for (final dateEntry in studentHomeworks.entries) {
        final String date = dateEntry.key?.toString() ?? ''; // Date string (e.g., '2025-01-06')
        if (date.isEmpty) continue; // Skip if date is invalid

        final dynamic homeworksForDate = dateEntry.value;
        if (homeworksForDate == null) continue; // Skip if the value is null
        
        if (homeworksForDate is List) {
          // Handle list of homeworks for the specific date
          for (int i = 0; i < homeworksForDate.length; i++) {
            final homeworkText = homeworksForDate[i]?.toString() ?? '';
            if (homeworkText.isEmpty) continue; // Skip null or empty homework entries

            final String homeworkID = '$date-$i-$studentid'; // Unique homework ID
            final Map<String, dynamic> homeworkData = {
              'homeworkID': homeworkID,
              'studentID': studentid,
              'date': date,
              'homeworkText': homeworkText,
            };
            homeworkBatch.add(homeworkData);

            // Ensure the date entry exists in the map
            studentHomeworksMap.putIfAbsent(date, () => {
              'date': date,
              'homeworks': <String, Map<String, dynamic>>{},
            });

            // Add homework to the corresponding date in the map
            studentHomeworksMap[date]['homeworks'][homeworkID] = {
              'homeworkID': homeworkID,
              'homeworkText': homeworkText,
            };
          }
        } else if (homeworksForDate is Map) {
          // Handle map of homeworks for the specific date
          for (final homeworkEntry in homeworksForDate.entries) {
            final String homeworkID = homeworkEntry.key?.toString() ?? ''; // Unique homework ID
            final homeworkText = homeworkEntry.value?.toString() ?? '';
            if (homeworkText.isEmpty || homeworkID.isEmpty) continue; // Skip invalid entries

            final Map<String, dynamic> homeworkData = {
              'homeworkID': homeworkID,
              'studentID': studentid,
              'date': date,
              'homeworkText': homeworkText,
            };
            homeworkBatch.add(homeworkData);
            // Ensure the date entry exists in the map
            studentHomeworksMap.putIfAbsent(date, () => {
              'date': date,
              'homeworks': <String, Map<String, dynamic>>{},
            });

            // Add homework to the corresponding date in the map
            studentHomeworksMap[date]['homeworks'][homeworkID] = {
              'homeworkID': homeworkID,
              'homeworkText': homeworkText,
            };
          }
        }
      }
    }
  }

  if (!kIsWeb && homeworkBatch.isNotEmpty) {
    await sqlDatabaseHelper.insertHomeworksBulk(homeworkBatch);
  }

  // Sort the map by date keys in reverse order (most recent first)
  final sortedStudentHomeworksMap = Map.fromEntries(
    studentHomeworksMap.entries.toList()
      ..sort((a, b) {
        final dateA = DateTime.tryParse(a.key) ?? DateTime(1970); // Default to epoch for invalid dates
        final dateB = DateTime.tryParse(b.key) ?? DateTime(1970);
        return dateB.compareTo(dateA); // Reverse sorting: recent dates first
      }),
  );
  return sortedStudentHomeworksMap;
}

List<int> _recentSchoolYears({int count = 2}) {
  final current = DateTime.now().year;
  return List.generate(count, (i) => current - i);
}

Future<Map<String, dynamic>> fetchAndSaveRecap({
  required String studentname,
  required String studentid,
  required String sectionName,
  required String branch,
  bool recentYearsOnly = true,
  List<Map<String, dynamic>>? sqlBatchOut,
  bool writeSql = true,
  bool preferCache = false,
}) async {
  final normalizedBranch = branch.trim();
  final normalizedSection = sectionName.trim();
  final normalizedStudentId = studentid.trim();
  if (normalizedBranch.isEmpty ||
      normalizedSection.isEmpty ||
      normalizedStudentId.isEmpty) {
    return {};
  }

  final Map<String, Map<String, dynamic>> recapData = {};
  final recapBatch = <Map<String, dynamic>>[];

  final firestore1 = firestore.FirebaseFirestore.instance;
  final studentRecapRef = firestore1
      .collection('branches')
      .doc(normalizedBranch)
      .collection('sections')
      .doc(normalizedSection)
      .collection('students')
      .doc(normalizedStudentId)
      .collection('recap');

  void processYearDoc(String year, Map<String, dynamic> recapMap) {
    final recapsForYear = recapData.putIfAbsent(year, () => {});
    recapMap.forEach((month, recaptext) {
      final recapID = '$year-$month';
      recapBatch.add({
        'recapID': '$recapID-$studentid',
        'studentID': studentid,
        'date': recapID,
        'recapText': recaptext,
      });
      recapsForYear[month] = recaptext;
    });
  }

  if (recentYearsOnly) {
    final years = _recentSchoolYears();
    if (preferCache) {
      final cacheDocs = await Future.wait(
        years.map(
          (year) => studentRecapRef.doc(year.toString()).get(
            const firestore.GetOptions(source: firestore.Source.cache),
          ),
        ),
      );
      final missingYears = <int>[];
      for (var i = 0; i < years.length; i++) {
        final doc = cacheDocs[i];
        if (doc.exists) {
          processYearDoc(doc.id, doc.data() ?? {});
        } else {
          missingYears.add(years[i]);
        }
      }
      if (missingYears.isNotEmpty) {
        final serverDocs = await Future.wait(
          missingYears.map((year) => studentRecapRef.doc(year.toString()).get()),
        );
        for (final doc in serverDocs) {
          if (!doc.exists) continue;
          processYearDoc(doc.id, doc.data() ?? {});
        }
      }
    } else {
      final yearDocs = await Future.wait(
        years.map((year) => studentRecapRef.doc(year.toString()).get()),
      );
      for (final doc in yearDocs) {
        if (!doc.exists) continue;
        processYearDoc(doc.id, doc.data() ?? {});
      }
    }
  } else {
    final recapSnapshots = await studentRecapRef.get();
    for (final doc in recapSnapshots.docs) {
      processYearDoc(doc.id, doc.data());
    }
  }

  if (!kIsWeb && recapBatch.isNotEmpty) {
    if (sqlBatchOut != null) {
      sqlBatchOut.addAll(recapBatch);
    } else if (writeSql) {
      await sqlDatabaseHelper.batchInsertRecap(recapBatch);
    }
  }

  return recapData;
}

bool studentRecapIsEmpty(Map<String, dynamic>? recap) {
  if (recap == null || recap.isEmpty) return true;
  for (final yearData in recap.values) {
    if (yearData is Map && yearData.isNotEmpty) return false;
  }
  return true;
}

Map<String, dynamic> mergeStudentRecap(
  Map<String, dynamic>? memory,
  Map<String, dynamic>? sqlite,
) {
  if (!studentRecapIsEmpty(memory)) {
    return Map<String, dynamic>.from(memory!);
  }
  if (!studentRecapIsEmpty(sqlite)) {
    return Map<String, dynamic>.from(sqlite!);
  }
  return Map<String, dynamic>.from(memory ?? {});
}

/// Merges locally cached recap rows into an in-memory supervisor roster.
Future<List<Teacher>> hydrateTeachersRecapFromSqlite(
  List<Teacher> teachers,
) async {
  if (kIsWeb || teachers.isEmpty) return teachers;

  final allStudentIds = <String>[];
  for (final teacher in teachers) {
    for (final student in teacher.studentsList) {
      final id = student.studentInfo['studentID']?.toString() ?? '';
      if (id.isNotEmpty) allStudentIds.add(id);
    }
  }
  if (allStudentIds.isEmpty) return teachers;

  final sqliteRecaps = await loadRecapsFromSqliteForStudents(allStudentIds);

  return teachers.map((teacher) {
    final studentsList = teacher.studentsList.map((student) {
      final studentId = student.studentInfo['studentID']?.toString() ?? '';
      final merged = mergeStudentRecap(
        student.studentRecap,
        sqliteRecaps[studentId],
      );
      if (mapEquals(merged, student.studentRecap)) return student;
      return Student(
        studentInfo: student.studentInfo,
        studentParts: student.studentParts,
        studentAttendances: student.studentAttendances,
        studentHomeworks: student.studentHomeworks,
        studentRecap: Map<String, dynamic>.from(merged),
      );
    }).toList();

    return Teacher(
      teacherInfo: teacher.teacherInfo,
      studentsNames: teacher.studentsNames,
      studentsList: studentsList,
    );
  }).toList();
}

const int _firestoreGetAllBatchSize = 30;

/// Fetches many student recap year-docs in batched [getAll] calls (30 refs each).
Future<Map<String, Map<String, dynamic>>> fetchRecapsBulkFromFirestore({
  required List<Map<String, String>> jobs,
  List<Map<String, dynamic>>? sqlBatchOut,
}) async {
  if (jobs.isEmpty) return {};

  final years = _recentSchoolYears();
  final studentIds = <String>[];
  final yearsForRef = <String>[];
  final refs = <firestore.DocumentReference<Map<String, dynamic>>>[];

  for (final job in jobs) {
    final studentId = job['studentId'] ?? '';
    final sectionName = job['sectionName'] ?? '';
    final branch = (job['branch'] ?? globalcurrentuserbranch).trim();
    if (studentId.isEmpty || sectionName.isEmpty || branch.isEmpty) continue;

    final recapCollection = firestore1
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(sectionName)
        .collection('students')
        .doc(studentId)
        .collection('recap');

    for (final year in years) {
      studentIds.add(studentId);
      yearsForRef.add(year.toString());
      refs.add(recapCollection.doc(year.toString()));
    }
  }

  if (refs.isEmpty) return {};

  final recapByStudent = <String, Map<String, Map<String, dynamic>>>{};
  final recapBatch = <Map<String, dynamic>>[];

  void processYearDoc(String studentId, String year, Map<String, dynamic> recapMap) {
    final recapsForYear =
        recapByStudent.putIfAbsent(studentId, () => {}).putIfAbsent(year, () => {});
    recapMap.forEach((month, recaptext) {
      final recapID = '$year-$month';
      recapBatch.add({
        'recapID': '$recapID-$studentId',
        'studentID': studentId,
        'date': recapID,
        'recapText': recaptext,
      });
      recapsForYear[month] = recaptext;
    });
  }

  // Run a few batches in parallel to cut wall-clock time without flooding Firestore.
  const parallelBatches = 3;
  for (var i = 0; i < refs.length; i += _firestoreGetAllBatchSize * parallelBatches) {
    final batchStarts = <int>[];
    for (var b = 0; b < parallelBatches; b++) {
      final start = i + (b * _firestoreGetAllBatchSize);
      if (start >= refs.length) break;
      batchStarts.add(start);
    }

    final batchSnapshots = await Future.wait(batchStarts.map((start) async {
      final end = math.min(start + _firestoreGetAllBatchSize, refs.length);
      final batchRefs = refs.sublist(start, end);
      final snapshots = await Future.wait(batchRefs.map((ref) => ref.get()));
      return MapEntry(start, snapshots);
    }));

    for (final entry in batchSnapshots) {
      final start = entry.key;
      final snapshots = entry.value;
      for (var j = 0; j < snapshots.length; j++) {
        final doc = snapshots[j];
        if (!doc.exists) continue;
        processYearDoc(
          studentIds[start + j],
          yearsForRef[start + j],
          doc.data() ?? {},
        );
      }
    }
  }

  if (sqlBatchOut != null) {
    sqlBatchOut.addAll(recapBatch);
  }

  return recapByStudent.map(
    (studentId, yearsMap) => MapEntry(
      studentId,
      yearsMap.map((year, months) => MapEntry(year, months)),
    ),
  );
}

Future<Map<String, Map<String, dynamic>>> loadRecapsFromSqliteForStudents(
  List<String> studentIds,
) async {
  if (kIsWeb || studentIds.isEmpty) return {};
  const chunkSize = 400;
  final merged = <String, Map<String, dynamic>>{};
  for (var i = 0; i < studentIds.length; i += chunkSize) {
    final end = (i + chunkSize < studentIds.length) ? i + chunkSize : studentIds.length;
    final chunk = studentIds.sublist(i, end);
    final part = await sqlDatabaseHelper.getRecapsGroupedByStudent(chunk);
    merged.addAll(part);
  }
  return merged;
}

Future<Map<String, dynamic>> _downloadSupervisorRecapOnly({
  required List<Teacher> existingTeachers,
  required Map<String, dynamic> supervisorInfo,
  bool showCompletionToast = false,
  DateTime? startTime,
  bool forceRecapRefresh = false,
  String? sectionNameFilter,
}) async {
  final started = startTime ?? DateTime.now();
  final recapSqlBatch = <Map<String, dynamic>>[];

  final jobs = <Map<String, dynamic>>[];
  final allStudentIds = <String>[];
  for (final teacher in existingTeachers) {
    final sectionName = teacher.teacherInfo['sectionName']?.toString() ?? '';
    if (sectionNameFilter != null && sectionName != sectionNameFilter) {
      continue;
    }
    for (final student in teacher.studentsList) {
      final studentId = student.studentInfo['studentID']?.toString() ?? '';
      if (studentId.isNotEmpty) allStudentIds.add(studentId);
      jobs.add({
        'sectionName': sectionName,
        'student': student.studentInfo,
        'existingRecap': student.studentRecap,
      });
    }
  }

  final sqliteRecaps = await loadRecapsFromSqliteForStudents(allStudentIds);

  final recapLookup = <String, Map<String, dynamic>>{};
  final missingNetworkJobs = <Map<String, String>>[];

  for (final job in jobs) {
    final student = Map<String, dynamic>.from(job['student'] as Map);
    final studentId = student['studentID']?.toString() ?? '';
    if (studentId.isEmpty) continue;

    final sectionName = job['sectionName']?.toString() ?? '';
    final mergedRecap = mergeStudentRecap(
      job['existingRecap'] as Map<String, dynamic>?,
      sqliteRecaps[studentId],
    );

    if (!forceRecapRefresh && !studentRecapIsEmpty(mergedRecap)) {
      recapLookup[studentId] = mergedRecap;
      continue;
    }

    missingNetworkJobs.add({
      'studentId': studentId,
      'sectionName': sectionName,
      'branch': _resolveRecapBranch(supervisorInfo),
    });
  }

  if (missingNetworkJobs.isNotEmpty) {
    final bulkRecaps = await fetchRecapsBulkFromFirestore(
      jobs: missingNetworkJobs,
      sqlBatchOut: recapSqlBatch,
    );
    for (final entry in bulkRecaps.entries) {
      recapLookup[entry.key] = entry.value;
    }
  }

  final teacherList = existingTeachers.map((teacher) {
    final studentsList = teacher.studentsList.map((student) {
      final studentId = student.studentInfo['studentID']?.toString() ?? '';
      final recap = recapLookup[studentId] ?? student.studentRecap;
      return Student(
        studentInfo: student.studentInfo,
        studentParts: student.studentParts,
        studentAttendances: student.studentAttendances,
        studentHomeworks: student.studentHomeworks,
        studentRecap: Map<String, dynamic>.from(recap),
      );
    }).toList();

    return Teacher(
      teacherInfo: teacher.teacherInfo,
      studentsNames: studentsList
          .map((s) => s.studentInfo['studentName']?.toString() ?? '')
          .toList(),
      studentsList: studentsList,
    );
  }).toList();

  if (!kIsWeb && recapSqlBatch.isNotEmpty) {
    await sqlDatabaseHelper.batchInsertRecap(recapSqlBatch);
  }

  if (showCompletionToast) {
    final executionTime = DateTime.now().difference(started);
    showToast('تم تحديث البيانات في: ${executionTime.inSeconds} ثانية');
  }

  return {
    'teachersList': teacherList,
    'supervisorInfo': supervisorInfo,
  };
}

Map<String, dynamic> _resolveSupervisorInfo(
  Map<String, dynamic>? existingSupervisorInfo,
) {
  if (existingSupervisorInfo != null && existingSupervisorInfo.isNotEmpty) {
    return Map<String, dynamic>.from(existingSupervisorInfo);
  }
  return {
    'supervisorName': globalcurrentusername,
    'branchName': globalcurrentuserbranch,
  };
}

String _resolveRecapBranch(Map<String, dynamic> supervisorInfo) {
  final fromInfo = supervisorInfo['branchName']?.toString().trim() ?? '';
  if (fromInfo.isNotEmpty) return fromInfo;
  return globalcurrentuserbranch.trim();
}

/// Loads recap for one section only (SQLite first, then batched Firestore).
Future<List<Teacher>> syncSupervisorSectionRecap({
  required List<Teacher> teachers,
  required String sectionName,
  required Map<String, dynamic> supervisorInfo,
  String? branch,
  bool forceRecapRefresh = false,
}) async {
  final resolvedBranch = (branch ??
          supervisorInfo['branchName']?.toString() ??
          globalcurrentuserbranch)
      .trim();
  if (resolvedBranch.isNotEmpty) {
    globalcurrentuserbranch = resolvedBranch;
  }

  final hydrated = await hydrateTeachersRecapFromSqlite(teachers);
  if (!forceRecapRefresh && !_teachersNeedRecap(hydrated, sectionName)) {
    return hydrated;
  }
  if (!await hasNetworkConnection()) return hydrated;

  final result = await downloadSupervisorDatabase(
    mode: SupervisorSyncMode.recapOnly,
    existingTeachers: hydrated,
    existingSupervisorInfo: supervisorInfo,
    sectionNameFilter: sectionName,
    showCompletionToast: false,
    forceRecapRefresh: forceRecapRefresh,
  );
  return List<Teacher>.from(result['teachersList'] ?? hydrated);
}

bool _teachersNeedRecap(List<Teacher> teachers, [String? sectionName]) {
  for (final teacher in teachers) {
    final teacherSection = teacher.teacherInfo['sectionName']?.toString() ?? '';
    if (sectionName != null && teacherSection != sectionName) continue;
    for (final student in teacher.studentsList) {
      if (studentRecapIsEmpty(student.studentRecap)) return true;
    }
  }
  return false;
}

Future<Director> _downloadDirectorRecapOnly({
  required List<Supervisor> existingSupervisors,
  required Map<String, dynamic> directorInfo,
  bool forceRecapRefresh = false,
}) async {
  final recapSqlBatch = <Map<String, dynamic>>[];
  final jobs = <Map<String, dynamic>>[];
  final sqliteIdByKey = <String, String>{};

  for (final supervisor in existingSupervisors) {
    final branch = supervisor.supervisorInfo['branchName']?.toString().trim() ?? '';
    if (branch.isEmpty) continue;

    for (final teacher in supervisor.teachersList) {
      final sectionName = teacher.teacherInfo['sectionName']?.toString().trim() ?? '';
      if (sectionName.isEmpty) continue;

      for (final student in teacher.studentsList) {
        final studentId = student.studentInfo['studentID']?.toString() ?? '';
        if (studentId.isEmpty) continue;

        final key = '$branch::$studentId';
        sqliteIdByKey[key] = studentId;
        jobs.add({
          'branch': branch,
          'sectionName': sectionName,
          'student': student.studentInfo,
          'existingRecap': student.studentRecap,
        });
      }
    }
  }

  final sqliteRecaps = await loadRecapsFromSqliteForStudents(
    sqliteIdByKey.values.toSet().toList(),
  );

  final recapLookup = <String, Map<String, dynamic>>{};
  final missingNetworkJobs = <Map<String, String>>[];

  for (final job in jobs) {
    final student = Map<String, dynamic>.from(job['student'] as Map);
    final studentId = student['studentID']?.toString() ?? '';
    final branch = job['branch']?.toString().trim() ?? '';
    final sectionName = job['sectionName']?.toString().trim() ?? '';
    if (studentId.isEmpty || branch.isEmpty || sectionName.isEmpty) continue;

    final key = '$branch::$studentId';
    final mergedRecap = mergeStudentRecap(
      job['existingRecap'] as Map<String, dynamic>?,
      sqliteRecaps[studentId],
    );

    if (!forceRecapRefresh && !studentRecapIsEmpty(mergedRecap)) {
      recapLookup[key] = mergedRecap;
    } else {
      missingNetworkJobs.add({
        'studentId': studentId,
        'sectionName': sectionName,
        'branch': branch,
      });
    }
  }

  if (missingNetworkJobs.isNotEmpty) {
    final bulkRecaps = await fetchRecapsBulkFromFirestore(
      jobs: missingNetworkJobs,
      sqlBatchOut: recapSqlBatch,
    );
    for (final job in missingNetworkJobs) {
      final studentId = job['studentId'] ?? '';
      final branch = job['branch'] ?? '';
      final key = '$branch::$studentId';
      recapLookup[key] = bulkRecaps[studentId] ?? recapLookup[key] ?? {};
    }
  }

  final supervisorsList = existingSupervisors.map((supervisor) {
    final branch = supervisor.supervisorInfo['branchName']?.toString().trim() ?? '';
    final teachersList = supervisor.teachersList.map((teacher) {
      final studentsList = teacher.studentsList.map((student) {
        final studentId = student.studentInfo['studentID']?.toString() ?? '';
        final key = '$branch::$studentId';
        final recap = recapLookup[key] ?? student.studentRecap;
        return Student(
          studentInfo: student.studentInfo,
          studentParts: student.studentParts,
          studentAttendances: student.studentAttendances,
          studentHomeworks: student.studentHomeworks,
          studentRecap: Map<String, dynamic>.from(recap),
        );
      }).toList();

      return Teacher(
        teacherInfo: teacher.teacherInfo,
        studentsNames: studentsList
            .map((s) => s.studentInfo['studentName']?.toString() ?? '')
            .toList(),
        studentsList: studentsList,
      );
    }).toList();

    return Supervisor(
      supervisorInfo: supervisor.supervisorInfo,
      teachersList: teachersList,
    );
  }).toList();

  if (!kIsWeb && recapSqlBatch.isNotEmpty) {
    await sqlDatabaseHelper.batchInsertRecap(recapSqlBatch);
  }

  return Director(
    directorInfo: directorInfo,
    supervisorsList: supervisorsList,
  );
}

Future<Map<String, dynamic>> fetchAndSaveAttendances({
  required String studentID,
  required String sectionName,
  String? branch,
  bool recentYearsOnly = true,
  bool syncRecapToFirestore = false,
}) async {
  final resolvedBranch = (branch ?? globalcurrentuserbranch).trim();
  final section = sectionName.trim();
  final studentId = studentID.trim();
  if (resolvedBranch.isEmpty || section.isEmpty || studentId.isEmpty) {
    return {};
  }

  final Map<String, Map<String, dynamic>> attendanceData = {};

  final firestore1 = firestore.FirebaseFirestore.instance;
  final studentAttendanceRef = firestore1
      .collection('branches')
      .doc(resolvedBranch)
      .collection('sections')
      .doc(section)
      .collection('students')
      .doc(studentId)
      .collection('attendance');

  final List<firestore.DocumentSnapshot<Map<String, dynamic>>> docs;
  if (recentYearsOnly) {
    docs = await Future.wait(
      _recentSchoolYears().map((year) => studentAttendanceRef.doc(year.toString()).get()),
    );
  } else {
    final attendanceSnapshots = await studentAttendanceRef.get();
    if (attendanceSnapshots.docs.isEmpty) return attendanceData;
    docs = attendanceSnapshots.docs;
  }

  final attendanceBatch = <Map<String, dynamic>>[];

  for (final doc in docs) {
    if (!doc.exists) continue;
    final year = doc.id;
    final attendanceMap = doc.data() ?? {};

    final attendancesForYear = attendanceData.putIfAbsent(year, () => {});

    attendanceMap.forEach((date, isPresent) {
      final attendanceID = '$year-$date';
      attendanceBatch.add({
        'attendanceID': '$attendanceID-$studentID',
        'studentID': studentID,
        'date': attendanceID,
        'attendanceText': isPresent.toString(),
      });
      attendancesForYear[date] = isPresent;
    });

    if (syncRecapToFirestore && attendanceMap.isNotEmpty) {
      try {
        final recapRef = studentAttendanceRef.parent!
            .collection('recap')
            .doc(year);
        await syncAttendanceRecapForYear(
          recapDocRef: recapRef,
          attendanceYearMap: attendanceMap,
        );
      } catch (e) {
        debugPrint('Attendance recap sync failed for $studentID/$year: $e');
      }
    }
  }

  if (!kIsWeb && attendanceBatch.isNotEmpty) {
    await sqlDatabaseHelper.insertAttendanceBulk(attendanceBatch);
  }

  return attendanceData;
}

// Teacher

Student? _findExistingStudent(List<Student>? existing, String studentId) {
  if (existing == null) return null;
  for (final student in existing) {
    if (student.studentInfo['studentID'] == studentId) return student;
  }
  return null;
}

Future<Map<String, dynamic>> downloadTeacherDatabase({
  required String section,
  required String teacherName,
  TeacherSyncMode mode = TeacherSyncMode.full,
  List<Student>? existingStudents,
  bool clearLocal = false,
  bool showCompletionToast = false,
  bool includeHomeworks = false,
}) async {
  try {
    if (!await hasNetworkConnection()) {
      throw Exception("No internet connection.");
    }
    final branch = globalcurrentuserbranch.trim();
    final normalizedSection = section.trim();
    if (branch.isEmpty) {
      throw Exception('اسم الفرع مطلوب للمزامنة');
    }
    if (normalizedSection.isEmpty) {
      throw Exception('اسم الحلقة مطلوب للمزامنة');
    }

    final startTime = DateTime.now();

    if (!kIsWeb && clearLocal) {
      await deleteLocalDatabase();
    }

    final queries = await Future.wait([
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('sections')
          .doc(normalizedSection)
          .collection('teachers')
          .where('name', isEqualTo: teacherName)
          .limit(1)
          .get(),
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('sections')
          .doc(normalizedSection)
          .collection('students')
          .get(),
    ]);

    final teacherSnapshot = queries[0];
    final studentsSnapshot = queries[1];

    if (teacherSnapshot.docs.isEmpty) {
      throw Exception("Teacher not found in Firestore.");
    }
    final teacherDoc = teacherSnapshot.docs.first;

    final teacherInfo = {
      'teacherID': teacherDoc.id,
      'teacherName': teacherDoc['name'] ?? '',
      'teacherGender': teacherDoc['gender'] ?? '',
      'sectionName': normalizedSection,
    };

    final sectionInfo = {
      'sectionName': normalizedSection,
      'teacherName': teacherDoc['name'].toString(),
      'teacherGender': teacherDoc['gender'].toString(),
      'supervisorID': "sup",
    };

    if (!kIsWeb) {
      await sqlDatabaseHelper.insertSection(sectionInfo);
    }

    final lightSync = mode == TeacherSyncMode.light;
    final rosterOnly = mode == TeacherSyncMode.roster;

    final studentsData = await mapConcurrent(
      studentsSnapshot.docs,
      (studentDoc) async {
      final studentInfo = {
        'studentID': studentDoc.id,
        'studentName': studentDoc['name'] ?? '',
        'birthday': studentDoc['birthday'] ?? '',
        'studentGender': studentDoc['gender'] ?? '',
        'sectionName': normalizedSection,
        'teacherName': teacherName,
        'studentPhone': studentDoc['phone'] ?? '',
      };

      final existing =
          _findExistingStudent(existingStudents, studentDoc.id);

      if (rosterOnly) {
        return Student(
          studentInfo: studentInfo,
          studentParts: existing?.studentParts ?? {},
          studentAttendances: existing?.studentAttendances ?? {},
          studentHomeworks: existing?.studentHomeworks ?? {},
          studentRecap: existing?.studentRecap ?? {},
        );
      }

      if (lightSync) {
        final attendances = await fetchAndSaveAttendances(
          studentID: studentDoc.id,
          sectionName: normalizedSection,
          branch: branch,
        );
        return Student(
          studentInfo: studentInfo,
          studentParts: existing?.studentParts ?? {},
          studentAttendances: attendances,
          studentHomeworks: existing?.studentHomeworks ?? {},
          studentRecap: existing?.studentRecap ?? {},
        );
      }

      final recapFuture = fetchAndSaveRecap(
        studentname: studentDoc['name'] ?? '',
        studentid: studentDoc.id,
        sectionName: normalizedSection,
        branch: branch,
      );
      final attendanceFuture = fetchAndSaveAttendances(
        studentID: studentDoc.id,
        sectionName: normalizedSection,
        branch: branch,
      );
      final homeworkFuture = includeHomeworks
          ? fetchAndSaveHomeworks(
              studentname: studentDoc['name'],
              studentid: studentDoc.id,
              sectionName: normalizedSection,
            )
          : Future<Map<String, dynamic>>.value(existing?.studentHomeworks ?? {});

      final syncResults = await Future.wait([
        recapFuture,
        homeworkFuture,
        attendanceFuture,
      ]);

      return Student(
        studentInfo: studentInfo,
        studentParts: existing?.studentParts ?? {},
        studentAttendances: syncResults[2],
        studentHomeworks: syncResults[1],
        studentRecap: syncResults[0],
      );
    },
    );

    final studentNames =
        studentsData.map<String>((s) => s.studentInfo['studentName']).toList();

    if (!kIsWeb) {
      await sqlDatabaseHelper.batchInsertStudents(
        studentsData.map((s) => s.studentInfo).toList(),
      );
    }

    if (showCompletionToast) {
      final executionTime = DateTime.now().difference(startTime);
      showToast("تم تحديث البيانات في: ${executionTime.inSeconds} ثانية");
    }

    return {
      'teacherInfo': teacherInfo,
      'studentsNames': studentNames,
      'studentsList': studentsData,
    };
  } catch (e) {
    showToast("خطأ في تحميل البيانات : $e");
    rethrow;
  }
}

// Supervisor

Student? _findExistingSupervisorStudent(
  List<Teacher>? existingTeachers,
  String sectionName,
  String studentId,
) {
  if (existingTeachers == null) return null;
  for (final teacher in existingTeachers) {
    final teacherSection = teacher.teacherInfo['sectionName']?.toString();
    if (teacherSection != null &&
        teacherSection.isNotEmpty &&
        teacherSection != sectionName) {
      continue;
    }
    for (final student in teacher.studentsList) {
      if (student.studentInfo['studentID']?.toString() == studentId) {
        return student;
      }
    }
  }
  return null;
}

Future<Map<String, dynamic>> downloadSupervisorDatabase({
  SupervisorSyncMode mode = SupervisorSyncMode.full,
  List<Teacher>? existingTeachers,
  Map<String, dynamic>? existingSupervisorInfo,
  bool clearLocal = false,
  bool showCompletionToast = false,
  bool forceRecapRefresh = false,
  bool refreshRecap = false,
  String? sectionNameFilter,
}) async {
  try {
    if (!await hasNetworkConnection()) {
      throw Exception("No internet connection.");
    }
    final startTime = DateTime.now();
    final branchName = globalcurrentuserbranch.trim();
    if (branchName.isEmpty) {
      throw Exception('اسم الفرع مطلوب للمزامنة');
    }

    if (!kIsWeb && clearLocal) {
      await deleteLocalDatabase();
    }

    if (mode == SupervisorSyncMode.recapOnly) {
      if (existingTeachers == null || existingTeachers.isEmpty) {
        throw Exception('No existing supervisor data for recap sync.');
      }
      final supervisorInfo = _resolveSupervisorInfo(existingSupervisorInfo);
      return _downloadSupervisorRecapOnly(
        existingTeachers: existingTeachers,
        supervisorInfo: supervisorInfo,
        showCompletionToast: showCompletionToast,
        startTime: startTime,
        forceRecapRefresh: forceRecapRefresh,
        sectionNameFilter: sectionNameFilter,
      );
    }

    final supervisorName = globalcurrentusername;
    final supervisorSnapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branchName)
        .collection('supervisors')
        .where('name', isEqualTo: supervisorName)
        .limit(1)
        .get();

    if (supervisorSnapshot.docs.isEmpty) {
      throw Exception("Supervisor not found in Firestore.");
    }

    final supervisorDoc = supervisorSnapshot.docs.first;
    final supervisorInfo = {
      'supervisorID': supervisorDoc.id,
      'supervisorName': supervisorDoc['name'] ?? '',
      'branchName': branchName,
      'directorID': branchName,
    };

    if (!kIsWeb) {
      await sqlDatabaseHelper.insertSupervisor(supervisorInfo);
    }

    final sectionsSnapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branchName)
        .collection('sections')
        .get();

    final sectionData = await mapConcurrent(
      sectionsSnapshot.docs,
      (sectionDoc) async {
        final sectionName = sectionDoc.id.trim();
        if (sectionName.isEmpty) {
          return {
            'sectionName': '',
            'teachers': <Map<String, dynamic>>[],
            'students': <Map<String, dynamic>>[],
          };
        }

        final rosterQueries = await Future.wait([
          firestore.FirebaseFirestore.instance
              .collection('branches')
              .doc(branchName)
              .collection('sections')
              .doc(sectionName)
              .collection('teachers')
              .get(),
          firestore.FirebaseFirestore.instance
              .collection('branches')
              .doc(branchName)
              .collection('sections')
              .doc(sectionName)
              .collection('students')
              .get(),
        ]);

        final teachersSnapshot = rosterQueries[0];
        final studentsSnapshot = rosterQueries[1];

        final teachers = teachersSnapshot.docs.map((teacherDoc) {
          return {
            'teacherID': teacherDoc.id,
            'teacherName': teacherDoc['name'] ?? 'unknown',
            'teacherGender': teacherDoc['gender'] ?? 'unknown',
            'sectionName': sectionName,
          };
        }).toList();

        final students = studentsSnapshot.docs.map((studentDoc) {
          return {
            'studentID': studentDoc.id,
            'studentName': studentDoc['name'] ?? '',
            'birthday': studentDoc['birthday'] ?? '',
            'studentGender': studentDoc['gender'] ?? '',
            'sectionName': sectionName,
            'teacherName': teachers.isNotEmpty
                ? teachers.first['teacherName'] ?? 'unknown'
                : 'unknown',
            'studentPhone': studentDoc['phone'] ?? '',
          };
        }).toList();

        return {
          'sectionName': sectionName,
          'teachers': teachers,
          'students': students,
        };
      },
      concurrency: supervisorFetchConcurrency,
    );

    final sectionInfoBatch = <Map<String, dynamic>>[];
    final studentInfoBatch = <Map<String, dynamic>>[];

    final studentJobs = <Map<String, dynamic>>[];
    for (final section in sectionData) {
      final sectionName = section['sectionName']?.toString().trim() ?? '';
      if (sectionName.isEmpty) continue;

      final teachers = section['teachers'] as List<dynamic>;
      final students = section['students'] as List<dynamic>;
      if (teachers.isEmpty) continue;

      sectionInfoBatch.add({
        'sectionName': sectionName,
        'teacherName': teachers[0]['teacherName'],
        'teacherGender': teachers[0]['teacherGender'],
        'supervisorID': supervisorDoc.id,
      });

      for (final rawStudent in students) {
        studentJobs.add({
          'sectionName': sectionName,
          'teacher': teachers[0],
          'student': rawStudent,
        });
      }
    }

    final builtStudents = await mapConcurrent(
      studentJobs,
      (job) async {
        final sectionName = job['sectionName']?.toString() ?? '';
        final teacher = Map<String, dynamic>.from(job['teacher'] as Map);
        final student = Map<String, dynamic>.from(job['student'] as Map);
        if (student.isEmpty) return null;

        studentInfoBatch.add({
          'studentID': student['studentID'],
          'studentName': student['studentName'],
          'birthday': student['birthday'],
          'studentGender': student['studentGender'],
          'sectionName': sectionName,
          'teacherName': teacher['teacherName'],
          'studentPhone': student['studentPhone'],
        });

        final existing = _findExistingSupervisorStudent(
          existingTeachers,
          sectionName,
          student['studentID']?.toString() ?? '',
        );

        return {
          'sectionName': sectionName,
          'teacher': teacher,
          'student': Student(
            studentInfo: student,
            studentParts: {},
            studentAttendances: {},
            studentHomeworks: {},
            studentRecap: Map<String, dynamic>.from(existing?.studentRecap ?? {}),
          ),
        };
      },
      concurrency: supervisorFetchConcurrency,
    );

    final teachersBySection = <String, Teacher>{};
    for (final built in builtStudents) {
      if (built == null) continue;

      final sectionName = built['sectionName'] as String;
      final teacher = Map<String, dynamic>.from(built['teacher'] as Map);
      final student = built['student'] as Student;

      final existingTeacher = teachersBySection[sectionName];
      if (existingTeacher == null) {
        teachersBySection[sectionName] = Teacher(
          teacherInfo: teacher,
          studentsNames: [student.studentInfo['studentName']?.toString() ?? ''],
          studentsList: [student],
        );
      } else {
        existingTeacher.studentsList.add(student);
        existingTeacher.studentsNames.add(
          student.studentInfo['studentName']?.toString() ?? '',
        );
      }
    }

    for (final section in sectionData) {
      final sectionName = section['sectionName']?.toString().trim() ?? '';
      if (sectionName.isEmpty || teachersBySection.containsKey(sectionName)) {
        continue;
      }

      final teachers = section['teachers'] as List<dynamic>;
      if (teachers.isEmpty) continue;

      final teacher = Map<String, dynamic>.from(teachers.first as Map);
      teachersBySection[sectionName] = Teacher(
        teacherInfo: teacher,
        studentsNames: const [],
        studentsList: const [],
      );
    }

    final teacherList = teachersBySection.values.toList();

    if (!kIsWeb) {
      await Future.wait([
        sqlDatabaseHelper.batchInsertSections(sectionInfoBatch),
        sqlDatabaseHelper.batchInsertStudents(studentInfoBatch),
      ]);
    }

    if (showCompletionToast) {
      final executionTime = DateTime.now().difference(startTime);
      showToast('تم تحديث البيانات في: ${executionTime.inSeconds} ثانية');
    }

    return {
      'teachersList': teacherList,
      'supervisorInfo': supervisorInfo,
    };
  } catch (e) {
    showToast("خطأ في تحميل البيانات : $e");
    rethrow;
  }
}

// Director

Student? _findExistingDirectorStudent(
  List<Supervisor>? existingSupervisors,
  String branchName,
  String sectionName,
  String studentId,
) {
  if (existingSupervisors == null) return null;
  for (final supervisor in existingSupervisors) {
    if (supervisor.supervisorInfo['branchName']?.toString() != branchName) {
      continue;
    }
    for (final teacher in supervisor.teachersList) {
      if (teacher.teacherInfo['sectionName']?.toString() != sectionName) {
        continue;
      }
      for (final student in teacher.studentsList) {
        if (student.studentInfo['studentID']?.toString() == studentId) {
          return student;
        }
      }
    }
  }
  return null;
}

Future<Director> downloadDirectorDatabase({
  DirectorSyncMode mode = DirectorSyncMode.light,
  List<Supervisor>? existingSupervisors,
  Map<String, dynamic>? existingDirectorInfo,
  bool clearLocal = false,
  bool showCompletionToast = false,
  bool forceRecapRefresh = false,
  bool refreshRecap = false,
}) async {
  try {
    if (!await hasNetworkConnection()) {
      throw Exception("No internet connection.");
    }
    final startTime = DateTime.now();
    final directorName = globalcurrentusername;

    if (mode == DirectorSyncMode.recapOnly) {
      if (existingSupervisors == null || existingSupervisors.isEmpty) {
        throw Exception("No existing director data for recap sync.");
      }
      if (existingDirectorInfo == null || existingDirectorInfo.isEmpty) {
        throw Exception("Director info required for recap sync.");
      }
      return _downloadDirectorRecapOnly(
        existingSupervisors: existingSupervisors,
        directorInfo: existingDirectorInfo,
        forceRecapRefresh: forceRecapRefresh,
      );
    }

    if (!kIsWeb && clearLocal) {
      await deleteLocalDatabase();
    }

    final queries = await Future.wait([
      firestore.FirebaseFirestore.instance
          .collection('directors')
          .where('name', isEqualTo: directorName)
          .limit(1)
          .get(),
      fetchBranchesData(),
    ]);

    final directorsSnapshot = queries[0] as firestore.QuerySnapshot;
    final branchNames = List<String>.from(queries[1] as List<String>);

    if (directorsSnapshot.docs.isEmpty) {
      throw Exception("Director not found in Firestore.");
    }

    if (branchNames.isEmpty) {
      throw Exception("No branches found in Firestore.");
    }

    final directorDoc = directorsSnapshot.docs.first;
    final directorInfo = {
      'directorID': directorDoc.id,
      'directorName': directorDoc['name'],
    };

    if (!kIsWeb) {
      await sqlDatabaseHelper.insertDirector(directorInfo);
    }

    final supervisorInfoBatch = <Map<String, dynamic>>[];
    final sectionInfoBatch = <Map<String, dynamic>>[];
    final studentInfoBatch = <Map<String, dynamic>>[];

    final branchSupervisors = await mapConcurrent(
      branchNames,
      (branchName) async {
        final normalizedBranch = branchName.trim();
        if (normalizedBranch.isEmpty) return <Supervisor>[];

        final branchQueries = await Future.wait([
          firestore.FirebaseFirestore.instance
              .collection('branches')
              .doc(normalizedBranch)
              .collection('supervisors')
              .get(),
          firestore.FirebaseFirestore.instance
              .collection('branches')
              .doc(normalizedBranch)
              .collection('sections')
              .get(),
        ]);

        final supervisorSnapshot = branchQueries[0] as firestore.QuerySnapshot;
        final sectionSnapshot = branchQueries[1] as firestore.QuerySnapshot;

        if (supervisorSnapshot.docs.isEmpty) {
          return <Supervisor>[];
        }

        final sectionData = await mapConcurrent(
          sectionSnapshot.docs,
          (sectionDoc) async {
            final sectionName = sectionDoc.id.trim();
            if (sectionName.isEmpty) return null;

            final rosterQueries = await Future.wait([
              firestore.FirebaseFirestore.instance
                  .collection('branches')
                  .doc(normalizedBranch)
                  .collection('sections')
                  .doc(sectionName)
                  .collection('teachers')
                  .get(),
              firestore.FirebaseFirestore.instance
                  .collection('branches')
                  .doc(normalizedBranch)
                  .collection('sections')
                  .doc(sectionName)
                  .collection('students')
                  .get(),
            ]);

            final teachersSnapshot = rosterQueries[0] as firestore.QuerySnapshot;
            final studentsSnapshot = rosterQueries[1] as firestore.QuerySnapshot;

            if (teachersSnapshot.docs.isEmpty) {
              return null;
            }

            final firstTeacher = teachersSnapshot.docs.first;
            final teacherInfo = {
              'teacherID': firstTeacher.id,
              'teacherName': firstTeacher['name'] ?? 'unknown',
              'teacherGender': firstTeacher['gender'] ?? 'unknown',
              'sectionName': sectionName,
            };

            final students = studentsSnapshot.docs.map((studentDoc) {
              return {
                'studentID': studentDoc.id,
                'studentName': studentDoc['name'] ?? '',
                'birthday': studentDoc['birthday'] ?? '',
                'studentGender': studentDoc['gender'] ?? '',
                'sectionName': sectionName,
                'teacherName': firstTeacher['name'] ?? 'unknown',
                'studentPhone': studentDoc['phone'] ?? '',
              };
            }).toList();

            return {
              'sectionName': sectionName,
              'teacherInfo': teacherInfo,
              'students': students,
            };
          },
          concurrency: supervisorFetchConcurrency,
        );

        final branchTeachers = <Teacher>[];
        final primarySupervisorId = supervisorSnapshot.docs.first.id;

        for (final section in sectionData) {
          if (section == null) continue;

          final sectionName = section['sectionName']?.toString().trim() ?? '';
          if (sectionName.isEmpty) continue;

          final teacherInfo =
              Map<String, dynamic>.from(section['teacherInfo'] as Map);
          final students = section['students'] as List<dynamic>;

          sectionInfoBatch.add({
            'sectionName': sectionName,
            'teacherName': teacherInfo['teacherName'],
            'teacherGender': teacherInfo['teacherGender'],
            'supervisorID': primarySupervisorId,
          });

          final studentNames = <String>[];
          final studentsList = <Student>[];

          for (final rawStudent in students) {
            final student = Map<String, dynamic>.from(rawStudent as Map);
            if (student.isEmpty) continue;

            studentInfoBatch.add({
              'studentID': student['studentID'],
              'studentName': student['studentName'],
              'birthday': student['birthday'],
              'studentGender': student['studentGender'],
              'sectionName': sectionName,
              'teacherName': teacherInfo['teacherName'],
              'studentPhone': student['studentPhone'],
            });

            final existing = _findExistingDirectorStudent(
              existingSupervisors,
              normalizedBranch,
              sectionName,
              student['studentID']?.toString() ?? '',
            );

            studentsList.add(
              Student(
                studentInfo: student,
                studentParts: {},
                studentAttendances: Map<String, dynamic>.from(
                  existing?.studentAttendances ?? {},
                ),
                studentHomeworks: {},
                studentRecap: Map<String, dynamic>.from(
                  existing?.studentRecap ?? {},
                ),
              ),
            );
            studentNames.add(student['studentName']?.toString() ?? '');
          }

          branchTeachers.add(
            Teacher(
              teacherInfo: teacherInfo,
              studentsNames: List<String>.from(studentNames),
              studentsList: studentsList,
            ),
          );
        }

        final supervisorsForBranch = <Supervisor>[];
        var firstSupervisor = true;
        for (final supervisorDoc in supervisorSnapshot.docs) {
          final supervisorID = supervisorDoc.id;
          final supervisorName = supervisorDoc['name'] ?? '';

          supervisorInfoBatch.add({
            'supervisorID': supervisorID,
            'supervisorName': supervisorName,
            'branchName': normalizedBranch,
            'directorID': directorDoc.id,
          });

          supervisorsForBranch.add(
            Supervisor(
              teachersList: firstSupervisor
                  ? List<Teacher>.from(branchTeachers)
                  : [],
              supervisorInfo: {
                'supervisorID': supervisorID,
                'supervisorName': supervisorName,
                'branchName': normalizedBranch,
                'directorID': directorDoc.id,
              },
            ),
          );
          firstSupervisor = false;
        }

        return supervisorsForBranch;
      },
      concurrency: directorFetchConcurrency,
    );

    final supervisorsList =
        branchSupervisors.expand((supervisors) => supervisors).toList();

    if (!kIsWeb) {
      await Future.wait([
        sqlDatabaseHelper.batchInsertSupervisors(supervisorInfoBatch),
        sqlDatabaseHelper.batchInsertSections(sectionInfoBatch),
        sqlDatabaseHelper.batchInsertStudents(studentInfoBatch),
      ]);
    }

    if (showCompletionToast) {
      final executionTime = DateTime.now().difference(startTime);
      showToast('تم تحديث البيانات في: ${executionTime.inSeconds} ثانية');
    }

    return Director(
      supervisorsList: supervisorsList,
      directorInfo: directorInfo,
    );
  } catch (e) {
    showToast("خطأ في تحميل البيانات : $e");
    rethrow;
  }
}

Future<void> openWhatsApp(String phoneNumber) async {
  final Uri whatsappUri = Uri.parse("https://wa.me/$phoneNumber");

  if (await canLaunchUrl(whatsappUri)) {
    await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
  } else {
    debugPrint("Could not launch WhatsApp");
  }
}







