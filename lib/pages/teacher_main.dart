import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../app_theme.dart';
import '../common_functions.dart';
import '../teacher_session_cache.dart';
import '../static_classes.dart';
import '../SQLITE.dart';
import '../web.dart';
import 'student_grade.dart';
import 'student_homeworks.dart';
import 'student_attendance.dart';
import 'modify_password.dart';
import '../widget/teacher_topmenu.dart';
import '../widget/teacher_section_panel.dart';
import '../widget/teacher_student_manage_panel.dart';
import '../widget/teacher_dashboard_widgets.dart';
import 'messages_page.dart';
import '../messaging_service.dart';
import '../notification_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';


final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;


class TeacherPage extends StatefulWidget {
  final String teacherName;
  final String branch;
  final bool isRightButtonSelected;
  final String? selectedStudent;
  final String? initialSection;

  const TeacherPage({
    super.key,
    required this.teacherName,
    required this.branch,
    this.isRightButtonSelected = true,
    this.selectedStudent,
    this.initialSection,
  });

  @override
  _TeacherPageState createState() => _TeacherPageState();
}

class _TeacherPageState extends State<TeacherPage> {
  Map<String, dynamic> studentInfo = {};
  Map<String, dynamic> studentParts = {}; 
  Map<String, dynamic> studentHomeworks = {}; 
  List <String> studentsNames = [];
  List<Student> studentsList = [];

    DateTime? lastUpdateTime;
  int _requestsRefreshToken = 0;


  //late Student _student = Student(studentInfo: studentInfo, studentParts: studentParts, studentHomeworks: studentHomeworks);
  late Teacher _teacher = Teacher(teacherInfo: teacherInfo, studentsNames : studentsNames,studentsList: studentsList);

  Map<String, dynamic> teacherInfo = {};
  String section = "";
  String? selectedStudent;
  bool _isLoading = false;
  bool _isSyncing = false;


  @override
  void dispose() {
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "teacher";
    //    _checkAdLimit();

    globalcurrentuserbranch = widget.branch;
    globalcurrentusername = widget.teacherName;
    selectedStudent = widget.selectedStudent;
    _initializeLastUpdate();


    _initializeTeacherData();
    unawaited(NotificationService.bindUser(
      role: 'teacher',
      name: widget.teacherName,
      branch: widget.branch,
      section: widget.initialSection,
    ));
  }

  void _applyTeacherData(Map<String, dynamic> teacherInformation) {
    teacherInfo = Map<String, dynamic>.from(teacherInformation['teacherInfo'] ?? {});
    studentsNames = List<String>.from(teacherInformation['studentsNames'] ?? []);
    studentsList = List<Student>.from(teacherInformation['studentsList'] ?? []);
    section = teacherInfo['sectionName']?.toString() ?? section;
    _teacher = Teacher(
      teacherInfo: teacherInfo,
      studentsNames: studentsNames,
      studentsList: studentsList,
    );
    unawaited(NotificationService.bindUser(
      role: 'teacher',
      name: widget.teacherName,
      branch: widget.branch,
      section: section,
    ));
  }

  void _cacheTeacherData(Map<String, dynamic> teacherInformation) {
    TeacherSessionCache.write(
      widget.branch,
      widget.teacherName,
      teacherInformation,
    );
  }

  Future<void> _initializeTeacherData() async {
    try {
      final cached = TeacherSessionCache.read(widget.branch, widget.teacherName);
      if (cached != null && (cached['studentsList'] as List).isNotEmpty) {
        setState(() => _applyTeacherData(cached));
        unawaited(_backgroundRosterSync());
        return;
      }

      Map<String, dynamic>? teacherInformation;
      if (!kIsWeb) {
        teacherInformation = await _getTeacherDataFromLocalDatabase(widget.teacherName);
      }

      if (teacherInformation != null && teacherInformation.isNotEmpty) {
        _cacheTeacherData(teacherInformation);
        setState(() => _applyTeacherData(teacherInformation!));
        unawaited(_backgroundRosterSync());
        return;
      }

      setState(() => _isLoading = true);

      String? studentSection = widget.initialSection;
      studentSection ??= await getSection(username: widget.teacherName);
      section = studentSection ?? '';

      if (studentSection == null) {
        showToast('تعذر تحديد الحلقة');
        return;
      }

      teacherInformation = await downloadTeacherDatabase(
        section: studentSection,
        teacherName: widget.teacherName,
        mode: TeacherSyncMode.full,
        clearLocal: !kIsWeb,
        showCompletionToast: true,
      );

      if (teacherInformation.isEmpty) {
        showToast('لم يتم العثور على بيانات');
        return;
      }

      _cacheTeacherData(teacherInformation);
      setState(() => _applyTeacherData(teacherInformation!));
      await _refreshAndRestartTimer();
    } catch (e) {
      showToast('خطأ في تحديث البيانات: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _reloadFromCache() {
    final cached = TeacherSessionCache.read(widget.branch, widget.teacherName);
    if (cached == null || !mounted) return;
    setState(() => _applyTeacherData(cached));
  }

  Future<void> _backgroundRosterSync() async {
    if (_isSyncing || _isLoading) return;
    try {
      if (!await hasNetworkConnection()) return;
      await _syncFromServer(
        mode: TeacherSyncMode.roster,
        showSuccessToast: false,
      );
    } catch (_) {}
  }

  /// Pull: instant cache reload; network roster sync only when data is stale.
  Future<void> _pullToRefresh() async {
    _reloadFromCache();
    if (!isSyncStale(lastUpdateTime)) return;
    if (!await hasNetworkConnection()) return;
    await _syncFromServer(
      mode: TeacherSyncMode.roster,
      showSuccessToast: false,
    );
  }

  Future<void> _syncFromServer({
    String message = 'جاري تحميل البيانات...',
    bool showDialog = false,
    bool showSuccessToast = false,
    TeacherSyncMode mode = TeacherSyncMode.light,
  }) async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    if (showDialog) showLoadingDialog(context, message: message);
    try {
      String? studentSection = widget.initialSection ?? section;
      if (studentSection.isEmpty) {
        studentSection = await getSection(username: widget.teacherName);
      }
      if (studentSection == null || studentSection.isEmpty) {
        showToast('تعذر تحديد الحلقة');
        return;
      }

      final teacherInformation = await downloadTeacherDatabase(
        section: studentSection,
        teacherName: widget.teacherName,
        mode: mode,
        existingStudents: studentsList,
        clearLocal: false,
        showCompletionToast: showSuccessToast,
      );

      if (!mounted) return;
      _cacheTeacherData(teacherInformation);
      setState(() {
        section = studentSection!;
        _applyTeacherData(teacherInformation);
      });
      await _refreshAndRestartTimer();
      _requestsRefreshToken++;
      if (showSuccessToast) showToast('تم تحديث البيانات');
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      if (mounted) {
        if (showDialog) hideLoadingDialog(context);
        setState(() => _isSyncing = false);
      }
    }
  }
  
// LAST update
  Future<void> _initializeLastUpdate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final lastUpdateStr = prefs.getString('lastUpdate');
    lastUpdateTime =
        lastUpdateStr != null ? DateTime.tryParse(lastUpdateStr) : DateTime.now();

    if (mounted) setState(() {});
  }

  Future<void> _refreshAndRestartTimer() async {
    final prefs = await SharedPreferences.getInstance();
    lastUpdateTime = DateTime.now();
    await prefs.setString('lastUpdate', lastUpdateTime!.toIso8601String());
    if (mounted) setState(() {});
  }
  Future<Map<String, dynamic>?> _getTeacherDataFromLocalDatabase(String teacherName) async {
    try {
      // Fetch data info from SQLite
      final List<Map<String, dynamic>> teacherINFO = await sqlDatabaseHelper.getSectionInfoByteacherName(teacherName);
      if (teacherINFO.isEmpty) {
        return null;
      }

      final teacherInfo = {
        'teacherID': "",
        'teacherName': teacherINFO.first["teacherName"] ?? '',
        'teacherGender': teacherINFO.first["teacherGender"] ?? '',
        'sectionName': teacherINFO.first["sectionName"] ?? '',
      };


    // studentsNames
      
    List<String> studentsNAMES = await sqlDatabaseHelper.getstudentsNAMES(teacherINFO.first["sectionName"]);

    // students list

    // Fetch students from SQLite
    List<Student> studentsList = await sqlDatabaseHelper.getStudentsforteacher(teacherINFO.first["sectionName"]);
          
      // Combine all data into a single map
    return {
      'teacherInfo': teacherInfo, // Teacher info
      'studentsNames': studentsNAMES,
      'studentsList': studentsList,
    };
  
    } catch (e) {
      // Handle exceptions and display error
      showToast('Error fetching teacher data from local database: $e');
      return null;
    }
  }

  Student? _findSelectedStudent() {
    if (selectedStudent == null || selectedStudent == 'اختر طالبًا') return null;
    for (final student in _teacher.studentsList) {
      if (student.studentInfo['studentName'] == selectedStudent) return student;
    }
    return null;
  }

  void _showAttendanceDialog() {
    if (studentsNames.isEmpty) {
      showToast('لا يوجد طلاب في الحلقة');
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        final selectedFlags = List<bool>.filled(studentsNames.length, false);
        bool selectAll = false;
        DateTime selectedDate = DateTime.now();

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('تسجيل الحضور', textAlign: TextAlign.center),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today_rounded),
                      title: Text(
                        'التاريخ: ${selectedDate.year}-${selectedDate.month}-${selectedDate.day}',
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                    ),
                    const Divider(),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('اختر الكل'),
                      value: selectAll,
                      onChanged: (value) {
                        setDialogState(() {
                          selectAll = value ?? false;
                          for (var i = 0; i < selectedFlags.length; i++) {
                            selectedFlags[i] = selectAll;
                          }
                        });
                      },
                    ),
                    const Divider(),
                    ...studentsNames.asMap().entries.map((entry) {
                      final index = entry.key;
                      final name = entry.value;
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(name),
                        value: selectedFlags[index],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedFlags[index] = value ?? false;
                            if (value != true) selectAll = false;
                          });
                        },
                      );
                    }),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () {
                    final names = <String>[];
                    for (var i = 0; i < selectedFlags.length; i++) {
                      if (selectedFlags[i]) names.add(studentsNames[i]);
                    }
                    if (names.isEmpty) {
                      showToast('يرجى اختيار الطلاب أولاً');
                      return;
                    }
                    processAttendance(_teacher, names, selectedDate);
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('تأكيد'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStudentActionsGrid() {
    return Row(
      children: [
        Expanded(
          child: TeacherActionTile(
            compact: true,
            icon: Icons.assignment_rounded,
            label: 'الواجبات',
            color: const Color(0xFF00897B),
            onPressed: () {
              final student = _findSelectedStudent();
              if (student == null || student.studentInfo.isEmpty) {
                showToast('اختر طالبًا أولاً');
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => HomeworksPage(
                    student: student,
                    studentHomeworks: student.studentHomeworks,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TeacherActionTile(
            compact: true,
            icon: Icons.menu_book_rounded,
            label: 'الحفظ',
            color: const Color(0xFF1976D2),
            onPressed: () {
              final student = _findSelectedStudent();
              if (student == null || student.studentInfo.isEmpty) {
                showToast('اختر طالبًا أولاً');
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => GradesPage(
                    studentName: selectedStudent.toString(),
                    branch: widget.branch,
                    student: student,
                    userType: 'teacher',
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TeacherActionTile(
            compact: true,
            icon: Icons.event_available_rounded,
            label: 'الحضور',
            color: const Color(0xFF7B1FA2),
            onPressed: () {
              final student = _findSelectedStudent();
              if (student == null || student.studentInfo.isEmpty) {
                showToast('اختر طالبًا أولاً');
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AttendancePage(
                    studentName: student.studentInfo['studentName'],
                    student: student,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMessagesCard() {
    final userKey = MessagingService.userKey(
      role: 'teacher',
      name: widget.teacherName,
      branch: widget.branch,
    );

    return StreamBuilder<Set<String>>(
      stream: MessagingService.watchReadIds(userKey),
      builder: (context, readSnap) {
        final readIds = readSnap.data ?? {};
        return StreamBuilder<List<Announcement>>(
          stream: MessagingService.watchInbox(
            role: 'teacher',
            branch: widget.branch,
            section: section,
          ),
          builder: (context, inboxSnap) {
            final unread = (inboxSnap.data ?? [])
                .where((m) => !readIds.contains(m.id))
                .length;
            return Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => openMessagesPage(
                  context,
                  userRole: 'teacher',
                  userName: widget.teacherName,
                  branch: widget.branch,
                  section: section,
                ),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.08),
                        Colors.white,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.mail_rounded,
                              color: AppColors.primary,
                              size: 28,
                            ),
                          ),
                          if (unread > 0)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFE53935),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  unread > 9 ? '9+' : '$unread',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'الرسائل',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              unread > 0
                                  ? '$unread رسالة غير مقروءة'
                                  : 'إرسال واستقبال رسائل الحلقة',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_left_rounded,
                        color: Colors.grey.shade400,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUnifiedContent() {
    final names = studentsNames.toSet().toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildMessagesCard(),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _showAttendanceDialog,
            icon: const Icon(Icons.fact_check_rounded),
            label: const Text('تسجيل الحضور'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TeacherCollapsibleCard(
          title: 'جدول الحلقة',
          icon: Icons.table_chart_rounded,
          subtitle: '${studentsNames.length} طالب — اضغط للعرض',
          initiallyExpanded: false,
          child: TeacherSectionPanel(teacher: _teacher),
        ),
        TeacherSectionCard(
          title: 'متابعة الطالب',
          icon: Icons.person_search_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                value: names.contains(selectedStudent) ? selectedStudent : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'اختر طالبًا',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                hint: const Text('اختر طالبًا'),
                items: names
                    .map(
                      (name) => DropdownMenuItem(
                        value: name,
                        child: Text(name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => selectedStudent = value),
              ),
              const SizedBox(height: 16),
              _buildStudentActionsGrid(),
            ],
          ),
        ),
        TeacherCollapsibleCard(
          title: 'إدارة الطلاب',
          icon: Icons.manage_accounts_rounded,
          subtitle: '${studentsNames.length} طالب — اضغط للعرض',
          initiallyExpanded: false,
          child: section.isEmpty
              ? const Text(
                  'تعذر تحديد الحلقة',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                )
              : TeacherStudentManagePanel(
                  teacherName: widget.teacherName,
                  branch: widget.branch,
                  section: section,
                  studentsNames: studentsNames,
                  studentsList: studentsList,
                  requestsRefreshToken: _requestsRefreshToken,
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_teacher.teacherInfo.isNotEmpty) {
      section = _teacher.teacherInfo['sectionName'] ?? section;
    }

    return WillPopScope(
      onWillPop: () async {
        return await showLogoutConfirmation('studentid') ?? false;
      },
      child: ResponsiveScaffold(
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: Stack(
              children: [
                Column(
                  children: [
                    TopMenuTeacher(
                      usertype: 'أستاذ',
                      teacherName: widget.teacherName,
                      section: section,
                      modifyPassword: modifyPassword,
                      logout: logout,
                      teacherID: 'studentid',
                      showBackArrow: false,
                    ),
                    TeacherStatusBar(
                      section: section,
                      studentCount: studentsNames.length,
                      lastUpdateTime: lastUpdateTime,
                      isSyncing: _isSyncing,
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _pullToRefresh,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                          child: _buildUnifiedContent(),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_isLoading)
                  Container(
                    color: Colors.black.withValues(alpha: 0.45),
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }



void processAttendance(Teacher teacher, List<String> selectedStudents, DateTime date) async {
  final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;
  // Check connectivity
  ConnectivityResult connectivityResult = await Connectivity().checkConnectivity();
  if (connectivityResult == ConnectivityResult.none) {
    showToast("غير متصل بالانترنت");
    return;
  }
  // Loop through all students in the teacher's studentsList
  for (Student student in teacher.studentsList) {
    final Map<String, dynamic> studentInfo = student.studentInfo;

    // Ensure required fields exist
    if (studentInfo.containsKey('studentName') &&
        studentInfo.containsKey('sectionName') &&
        studentInfo.containsKey('studentID')) {
      final String studentName = studentInfo['studentName'];
      final String sectionName = studentInfo['sectionName']; // Trim spaces
      final String studentID = studentInfo['studentID'];

      // Check if the student is in the selected list for attendance
      bool isPresent = selectedStudents.contains(studentName);

      // Construct Firestore path for the year document (trim spaces from all parts of the path)
      String path = "branches/$globalcurrentuserbranch/sections/$sectionName/students/$studentID/attendance";

      // Validate the constructed path
      if (path.isNotEmpty && !path.contains('//')) {
        try {
              String year = date.year.toString();
              String monthDay = "${date.day}-${date.month}"; // Format month-day as "MM-DD"

              // Construct the Firestore path
              String path = "branches/$globalcurrentuserbranch/sections/$sectionName/students/$studentID/attendance/$year";
              final attendanceDocRef = firestore1.doc(path);
              try {
                await attendanceDocRef.set({
                  monthDay: isPresent,
                }, firestore.SetOptions(merge: true));
              } catch (e) {
                showToast("Failed to update attendance for $studentName: $e");
              }

              final yearMap = student.studentAttendances.putIfAbsent(
                year,
                () => <String, dynamic>{},
              ) as Map<String, dynamic>;
              yearMap[monthDay] = isPresent;

              firestore.DocumentReference recapDocRef = firestore1
                .collection("branches")
                .doc(globalcurrentuserbranch)
                .collection("sections")
                .doc(sectionName)
                .collection("students")
                .doc(studentID)
                .collection("recap")
                .doc(year);

              await updateAttendanceRecap(
                recapDocRef,
                date.month,
                isPresent,
                attendanceYearDocRef: attendanceDocRef,
              );
              
        } catch (e) {
          showToast("Failed to update attendance for $studentName: $e");
        }
      } else {
        showToast("Invalid path for student $studentName: $path");
      }
    } else {
      showToast("Student info is incomplete for: $studentInfo");
    }
  
  }
  showToast("تم تسجيل الحضور");

  if (mounted) {
    _cacheTeacherData({
      'teacherInfo': teacherInfo,
      'studentsNames': studentsNames,
      'studentsList': studentsList,
    });
    setState(() {
      _teacher = Teacher(
        teacherInfo: teacherInfo,
        studentsNames: studentsNames,
        studentsList: studentsList,
      );
    });
  }
}

}


