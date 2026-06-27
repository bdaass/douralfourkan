import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../SQLITE.dart';
import '../web.dart';
import 'student_grade.dart';
import 'student_homeworks.dart';
import 'student_attendance.dart';
import 'modify_password.dart';
import 'messages_page.dart';
import '../messaging_service.dart';
import '../notification_service.dart';
import '../student_session_cache.dart';
import '../widget/student_topmenu.dart';
import '../widget/student_home_widgets.dart';
import '../responsive_layout.dart';
import '../widget/role_home_widgets.dart';

class StudentPage extends StatefulWidget {
  final String studentName;
  final String branch;
  final String? initialSection;

  const StudentPage({
    super.key,
    required this.studentName,
    required this.branch,
    this.initialSection,
  });

  @override
  StudentPageState createState() => StudentPageState();
}

class StudentPageState extends State<StudentPage> {
  Map<String, dynamic> studentInfo = {};
  Map<String, dynamic> studentParts = {};
  Map<String, dynamic> studentHomeworks = {};
  Map<String, dynamic> studentAttendances = {};
  bool _isLoading = false;
  bool _isSyncing = false;

  DateTime? lastUpdateTime;
  Timer? updateTimer;
  String lastUpdateString = '...';

  late Student _student = Student(
    studentInfo: studentInfo,
    studentParts: studentParts,
    studentAttendances: studentAttendances,
    studentHomeworks: {},
    studentRecap: {},
  );

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = 'student';
    globalcurrentuserbranch = widget.branch;
    globalcurrentusername = widget.studentName;
    _initializeLastUpdate();
    _initializeStudentData();
    unawaited(NotificationService.bindUser(
      role: 'student',
      name: widget.studentName,
      branch: widget.branch,
      section: widget.initialSection,
    ));
  }

  @override
  void dispose() {
    updateTimer?.cancel();
    super.dispose();
  }

  bool get _isReady =>
      _student.studentInfo['studentName'] != null &&
      _student.studentInfo['studentName'].toString().isNotEmpty;

  Future<void> _initializeStudentData() async {
    try {
      final cached = StudentSessionCache.read(widget.branch, widget.studentName);
      if (cached != null &&
          (cached['studentInfo'] as Map?)?.isNotEmpty == true) {
        _applyStudentPayload(cached);
        unawaited(_backgroundLightSync());
        return;
      }

      Map<String, dynamic>? studentInformation;
      var loadedFromServer = false;

      if (!kIsWeb) {
        studentInformation =
            await _getStudentDataFromLocalDatabase(widget.studentName);
      }

      if (studentInformation != null && studentInformation.isNotEmpty) {
        _applyStudentPayload(studentInformation);
        if (!await hasNetworkConnection()) return;
        unawaited(_backgroundLightSync());
        return;
      }

      setState(() => _isLoading = true);

      String? studentSection = widget.initialSection;
      studentSection ??= await getSection(username: widget.studentName);
      if (studentSection == null) {
        showToast('حدث خطأ');
        return;
      }

      studentInformation = await downloadStudentDatabase(
        section: studentSection,
        studentName: widget.studentName,
        studentId: await getCachedStudentDocId(),
        mode: StudentSyncMode.light,
        clearLocal: !kIsWeb,
        existingParts: studentParts,
      );
      loadedFromServer = true;
      _refreshAndRestartTimer();

      if (studentInformation.isEmpty) {
        showToast('حدث خطأ');
        return;
      }

      _applyStudentPayload(studentInformation);
    } catch (e) {
      showToast('خطأ في تحديث البيانات: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyStudentPayload(Map<String, dynamic> payload) {
    final processedStudentInfo =
        Map<String, dynamic>.from(payload['studentInfo'] ?? {});
    final processedStudentParts =
        Map<String, dynamic>.from(payload['studentParts'] ?? {});
    final processedStudentAttendances =
        Map<String, dynamic>.from(payload['studentAttendances'] ?? {});
    final processedHomeworks =
        Map<String, dynamic>.from(payload['studentHomeworks'] ?? {});

    if (!mounted) return;
    setState(() {
      studentInfo = processedStudentInfo;
      studentParts = processedStudentParts;
      studentAttendances = processedStudentAttendances;
      studentHomeworks = processedHomeworks.isNotEmpty
          ? processedHomeworks
          : studentHomeworks;
      _student = Student(
        studentInfo: studentInfo,
        studentParts: studentParts,
        studentAttendances: studentAttendances,
        studentHomeworks: studentHomeworks,
        studentRecap: {},
      );
    });

    StudentSessionCache.write(widget.branch, widget.studentName, {
      'studentInfo': processedStudentInfo,
      'studentParts': processedStudentParts,
      'studentAttendances': processedStudentAttendances,
      'studentHomeworks': studentHomeworks,
    });

    final sectionName = processedStudentInfo['sectionName']?.toString() ?? '';
    unawaited(NotificationService.bindUser(
      role: 'student',
      name: widget.studentName,
      branch: widget.branch,
      section: sectionName.isNotEmpty ? sectionName : widget.initialSection,
    ));
  }

  Future<void> _backgroundLightSync() async {
    try {
      if (!await hasNetworkConnection()) return;
      final studentSection =
          widget.initialSection ?? await getSection(username: widget.studentName);
      if (studentSection == null) return;

      final payload = await downloadStudentDatabase(
        section: studentSection,
        studentName: widget.studentName,
        studentId: _student.studentInfo['studentID']?.toString() ??
            await getCachedStudentDocId(),
        mode: StudentSyncMode.light,
        clearLocal: false,
        existingParts: studentParts,
      );
      if (!mounted) return;
      _applyStudentPayload(payload);
      _refreshAndRestartTimer();
    } catch (_) {}
  }

  Future<void> _syncFromServer() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      final studentSection =
          widget.initialSection ?? await getSection(username: widget.studentName);
      if (studentSection == null) {
        showToast('تعذر تحديد الحلقة');
        return;
      }

      final studentInformation = await downloadStudentDatabase(
        section: studentSection,
        studentName: widget.studentName,
        studentId: _student.studentInfo['studentID']?.toString() ??
            await getCachedStudentDocId(),
        mode: StudentSyncMode.light,
        clearLocal: false,
        existingParts: studentParts,
      );

      if (!mounted) return;
      _applyStudentPayload(studentInformation);
      _refreshAndRestartTimer();
      showToast('تم تحديث البيانات');
    } catch (e) {
      showToast('هناك خطأ: $e');
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _openGrades() {
    if (!_isReady) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GradesPage(
          studentName: widget.studentName,
          branch: widget.branch,
          student: _student,
          userType: 'student',
        ),
      ),
    ).then((_) => _reloadFromSessionCache());
  }

  void _openAttendance() {
    if (!_isReady) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AttendancePage(
          studentName: widget.studentName,
          student: _student,
        ),
      ),
    ).then((_) => _reloadFromSessionCache());
  }

  void _openHomeworks() {
    if (!_isReady) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HomeworksPage(
          student: _student,
          studentHomeworks: studentHomeworks,
        ),
      ),
    ).then((_) => _reloadFromSessionCache());
  }

  void _reloadFromSessionCache() {
    if (!mounted) return;
    final cached = StudentSessionCache.read(widget.branch, widget.studentName);
    if (cached != null) _applyStudentPayload(cached);
  }

  void _openMessages() {
    final section = _student.studentInfo['sectionName']?.toString() ?? '';
    openMessagesPage(
      context,
      userRole: 'student',
      userName: widget.studentName,
      branch: widget.branch,
      section: section,
    );
  }

  @override
  Widget build(BuildContext context) {
    String section = '';
    String ageText = '';
    String teacherName = '';
    String studentBirthday = '';
    String gender = '';

    if (_student.studentInfo.isNotEmpty) {
      section = _student.studentInfo['sectionName'] ?? '';
      studentBirthday = _student.studentInfo['birthday'] ?? '';
      teacherName = _student.studentInfo['teacherName'] ?? '';
      gender = _student.studentInfo['gender']?.toString() ?? '';
    }

    if (studentBirthday.isNotEmpty) {
      try {
        final age = calculateAge(studentBirthday);
        final yearLabel = (age < 11 || age >= 100) ? 'سنوات' : 'سنة';
        ageText = '$age $yearLabel';
      } catch (_) {
        ageText = '';
      }
    }

    final genderIcon = AppAssets.genderIcon(gender);
    final homeworkCount = studentHomeworks.length;
    final partsCount = studentParts.length;
    final studentId = _student.studentInfo['studentID']?.toString() ?? '';
    final userKey = MessagingService.userKey(
      role: 'student',
      name: widget.studentName,
      branch: widget.branch,
    );

    return ResponsiveScaffold(
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          await showLogoutConfirmation(studentId);
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: [
              Column(
                children: [
                  TopMenu(
                    usertype: 'طالب',
                    studentName: widget.studentName,
                    teacherName: teacherName,
                    branch: globalcurrentuserbranch,
                    section: section,
                    modifyPassword: modifyPassword,
                    logout: logout,
                    studentID: studentId,
                    showBackArrow: false,
                    showMenu: true,
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: _syncFromServer,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            StudentHomeHeader(
                              studentName: widget.studentName,
                              ageText: ageText,
                              section: section,
                              teacherName: teacherName,
                              branch: widget.branch,
                              genderIcon: genderIcon,
                              homeworkCount: homeworkCount,
                              partsCount: partsCount,
                            ),
                            RoleSyncBar(
                              isLoading: _isSyncing,
                              isRecapSyncing: false,
                              lastUpdateText: lastUpdateString,
                            ),
                            const StudentSectionTitle(
                              title: 'خدماتي',
                              subtitle: 'اسحب للأسفل للتحديث · اختر ما تريد متابعته',
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final crossAxisCount =
                                      context.responsive.gridColumns;
                                  return StreamBuilder<Set<String>>(
                                    stream: MessagingService.watchReadIds(userKey),
                                    builder: (context, readSnap) {
                                      final readIds = readSnap.data ?? {};
                                      return StreamBuilder<List<Announcement>>(
                                        stream: MessagingService.watchInbox(
                                          role: 'student',
                                          branch: widget.branch,
                                          section: section,
                                        ),
                                        builder: (context, inboxSnap) {
                                          final unread = (inboxSnap.data ?? [])
                                              .where(
                                                (m) => !readIds.contains(m.id),
                                              )
                                              .length;
                                          return GridView.count(
                                            shrinkWrap: true,
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            crossAxisCount: crossAxisCount,
                                            mainAxisSpacing: 12,
                                            crossAxisSpacing: 12,
                                            childAspectRatio: 0.92,
                                            children: [
                                              RoleActionTile(
                                                icon: Icons.menu_book_rounded,
                                                label: 'متابعة الحفظ',
                                                color: AppColors.primary,
                                                onTap: _openGrades,
                                              ),
                                              RoleActionTile(
                                                icon: Icons.event_available_rounded,
                                                label: 'متابعة الحضور',
                                                color: const Color(0xFF29B6F6),
                                                onTap: _openAttendance,
                                              ),
                                              RoleActionTile(
                                                icon: Icons.assignment_rounded,
                                                label: 'الواجبات',
                                                color: const Color(0xFFFF9800),
                                                onTap: _openHomeworks,
                                              ),
                                              RoleActionTile(
                                                icon: Icons.mail_rounded,
                                                label: 'الرسائل',
                                                color: const Color(0xFF7E57C2),
                                                badgeCount:
                                                    unread > 0 ? unread : null,
                                                onTap: _openMessages,
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                            if (!_isReady && !_isLoading)
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: AppColors.warningBanner,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.orange.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        color: Colors.orange.shade800,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'اسحب للأسفل لتحميل بياناتك',
                                          style: TextStyle(
                                            color: Colors.orange.shade900,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_isLoading) const RoleLoadingOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _initializeLastUpdate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final lastUpdateStr = prefs.getString('lastUpdate');
    lastUpdateTime = lastUpdateStr != null
        ? DateTime.tryParse(lastUpdateStr)
        : DateTime.now();

    setState(() {
      lastUpdateString = getTimeDifference(lastUpdateTime!);
    });

    _startTimer();
  }

  Future<void> _refreshAndRestartTimer() async {
    final prefs = await SharedPreferences.getInstance();
    lastUpdateTime = DateTime.now();
    await prefs.setString('lastUpdate', lastUpdateTime!.toIso8601String());
    await prefs.reload();

    setState(() => lastUpdateString = 'الآن');
    _startTimer();
  }

  void _startTimer() {
    updateTimer?.cancel();
    updateTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || lastUpdateTime == null) {
        timer.cancel();
        return;
      }
      setState(() {
        lastUpdateString = getTimeDifference(lastUpdateTime!);
      });
    });
  }

  Future<Map<String, dynamic>?> _getStudentDataFromLocalDatabase(
    String studentName,
  ) async {
    try {
      final studentRecords =
          await sqlDatabaseHelper.getStudentInfoByName(studentName);
      if (studentRecords.isEmpty) return null;
      final info = studentRecords.first;

      final studentPartsRecords =
          await sqlDatabaseHelper.getStudentParts(info['studentID']);

      final Map<String, dynamic> studentPartsMap = {};
      for (final part in studentPartsRecords) {
        final partID = part['partID'];
        final pages = await sqlDatabaseHelper.getPagesForPart(
          info['studentID'],
          partID,
        );
        final Map<String, dynamic> pagesMap = {};
        for (final page in pages) {
          final pageID = page['pageID'] ?? 'Unknown';
          pagesMap[pageID] = {
            'pageID': pageID,
            'lastDate': page['lastDate'] ?? 'Unknown',
            'pagenumber': page['pagenumber'] ?? 'Unknown',
            'toAya': page['toAya'] ?? 'Unknown',
            ...page,
          };
        }
        studentPartsMap[partID] = {'partID': partID, 'pages': pagesMap};
      }

      final studentAttendancesRecords =
          await sqlDatabaseHelper.getStudentAttendances(info['studentID']);
      final Map<String, Map<String, dynamic>> studentAttendancesMap = {};

      for (final record in studentAttendancesRecords) {
        final date = record['date'];
        final year = date.split('-')[0];
        final monthDay = date.split('-').sublist(1).join('-');
        final isPresent = record['attendanceText'] == 'true';
        studentAttendancesMap
            .putIfAbsent(year, () => {})
            [monthDay] = isPresent;
      }

      return {
        'studentInfo': Map<String, dynamic>.from(info),
        'studentParts': Map<String, dynamic>.from(studentPartsMap),
        'studentAttendances':
            Map<String, dynamic>.from(studentAttendancesMap),
      };
    } catch (e) {
      showToast('Error fetching student data from local database: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> _getHomeworkDataFromLocalDatabase({
    required String studentID,
  }) async {
    try {
      final homeworkRecords =
          await sqlDatabaseHelper.getStudentHomeworks(studentID);
      final Map<String, dynamic> homeworks = {};
      for (final record in homeworkRecords) {
        final date = record['date'] ?? '';
        final homeworkID = record['homeworkID'] ?? '';
        final homeworkText = record['homeworkText'] ?? '';
        if (date.isEmpty || homeworkID.isEmpty || homeworkText.isEmpty) {
          continue;
        }

        homeworks.putIfAbsent(date, () => {
              'date': date,
              'homeworks': <String, Map<String, dynamic>>{},
            });
        homeworks[date]['homeworks'][homeworkID] = {
          'homeworkID': homeworkID,
          'homeworkText': homeworkText,
        };
      }
      return homeworks;
    } catch (e) {
      showToast('Error fetching student data from local database: $e');
      return {};
    }
  }
}
