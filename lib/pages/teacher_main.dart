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
import '../widget/web_layout.dart';
import 'student_grade.dart';
import 'student_homeworks.dart';
import 'student_attendance.dart';
import 'modify_password.dart';
import '../widget/teacher_topmenu.dart';
import 'teacher_section_detail.dart';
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
        TeacherSessionCache.invalidateAllGradesForTeacher(
          widget.branch,
          widget.teacherName,
        );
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
        mode: TeacherSyncMode.light,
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

  /// Keep grade/recap edits made during this session when a sync finishes.
  void _mergeSessionGradeDataIntoTeacherInfo(Map<String, dynamic> teacherInformation) {
    final liveCache = TeacherSessionCache.read(widget.branch, widget.teacherName);
    if (liveCache == null) return;

    final synced = teacherInformation['studentsList'] as List<Student>?;
    if (synced == null) return;

    for (var i = 0; i < synced.length; i++) {
      final studentId = synced[i].studentInfo['studentID']?.toString() ?? '';
      final cachedStudent = TeacherSessionCache.findStudent(liveCache, studentId);
      if (cachedStudent == null) continue;

      final cachedPages = _gradePageCount(cachedStudent);
      final cachedRecap = cachedStudent.studentRecap;
      if (cachedPages == 0 && cachedRecap.isEmpty) continue;

      synced[i] = TeacherSessionCache.cloneStudent(Student(
        studentInfo: synced[i].studentInfo,
        studentParts: cachedPages > 0
            ? cachedStudent.studentParts
            : synced[i].studentParts,
        studentAttendances: synced[i].studentAttendances,
        studentHomeworks: synced[i].studentHomeworks,
        studentRecap: cachedRecap.isNotEmpty
            ? cachedRecap
            : synced[i].studentRecap,
      ));
    }
    teacherInformation['studentsList'] = synced;
  }

  Future<void> _backgroundRosterSync() async {
    if (_isSyncing || _isLoading) return;
    try {
      if (!isSyncStale(lastUpdateTime)) return;
      if (!await hasNetworkConnection()) return;
      await _syncFromServer(
        mode: TeacherSyncMode.roster,
        showSuccessToast: false,
      );
    } catch (_) {}
  }

  /// Pull: always fetch fresh roster from the server.
  Future<void> _pullToRefresh() async {
    if (!await hasNetworkConnection()) {
      showToast('لا يوجد اتصال بالإنترنت');
      return;
    }
    await _syncFromServer(
      mode: TeacherSyncMode.roster,
      showSuccessToast: false,
      force: true,
    );
  }

  Future<void> _syncFromServer({
    String message = 'جاري تحميل البيانات...',
    bool showDialog = false,
    bool showSuccessToast = false,
    TeacherSyncMode mode = TeacherSyncMode.roster,
    bool force = false,
  }) async {
    if (_isSyncing && !force) return;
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

      final cachedStudents = TeacherSessionCache.read(
        widget.branch,
        widget.teacherName,
      );
      final existingStudents = cachedStudents != null
          ? List<Student>.from(cachedStudents['studentsList'] ?? [])
          : studentsList;

      final teacherInformation = await downloadTeacherDatabase(
        section: studentSection,
        teacherName: widget.teacherName,
        mode: mode,
        existingStudents: existingStudents,
        clearLocal: false,
        showCompletionToast: showSuccessToast,
      );

      _mergeSessionGradeDataIntoTeacherInfo(teacherInformation);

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

    Student? fromCache;
    Student? fromState;
    final cached = TeacherSessionCache.read(widget.branch, widget.teacherName);
    if (cached != null) {
      for (final student in cached['studentsList'] as List<Student>? ?? []) {
        if (student.studentInfo['studentName'] == selectedStudent) {
          fromCache = student;
          break;
        }
      }
    }
    for (final student in _teacher.studentsList) {
      if (student.studentInfo['studentName'] == selectedStudent) {
        fromState = student;
        break;
      }
    }

    if (fromCache != null &&
        _gradePageCount(fromCache) >= _gradePageCount(fromState) &&
        _gradePageCount(fromCache) > 0) {
      return fromCache;
    }
    if (fromState != null && _gradePageCount(fromState) > 0) return fromState;
    return fromCache ?? fromState;
  }

  int _gradePageCount(Student? student) {
    if (student == null) return 0;
    var count = 0;
    for (final entry in student.studentParts.values) {
      if (entry is! Map) continue;
      final pages = entry['pages'];
      if (pages is Map) count += pages.length;
    }
    return count;
  }

  void _showAttendanceDialog() {
    final studentList = _teacher.studentsList;
    if (studentList.isEmpty) {
      showToast('لا يوجد طلاب في الحلقة');
      return;
    }

    final pageContext = context;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        DateTime selectedDate = DateTime.now();
        var selectedFlags =
            attendanceFlagsForDate(_teacher.studentsList, selectedDate);
        var selectAll =
            selectedFlags.isNotEmpty && selectedFlags.every((flag) => flag);

        return StatefulBuilder(
          builder: (context, setDialogState) {
            final hasExisting = attendanceHasRecordsForDate(
              _teacher.studentsList,
              selectedDate,
            );

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('تسجيل الحضور', textAlign: TextAlign.center),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: AppDecorations.iconTile(AppColors.primary),
                        child: const Icon(
                          Icons.calendar_today_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        'التاريخ: ${selectedDate.year}-${selectedDate.month}-${selectedDate.day}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = picked;
                            selectedFlags = attendanceFlagsForDate(
                              _teacher.studentsList,
                              selectedDate,
                            );
                            selectAll = selectedFlags.isNotEmpty &&
                                selectedFlags.every((flag) => flag);
                          });
                        }
                      },
                    ),
                    if (hasExisting) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warningBanner,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.orange.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, color: Color(0xFFE65100)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'يوجد تسجيل سابق لهذا التاريخ — سيتم استبداله',
                                style: TextStyle(
                                  color: Color(0xFFE65100),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Divider(height: 24),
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
                    ...studentList.asMap().entries.map((entry) {
                      final index = entry.key;
                      final student = entry.value;
                      final name =
                          student.studentInfo['studentName']?.toString() ?? 'طالب';
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(name),
                        value: index < selectedFlags.length
                            ? selectedFlags[index]
                            : false,
                        onChanged: (value) {
                          setDialogState(() {
                            if (index >= selectedFlags.length) return;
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
                  onPressed: () async {
                    final names = <String>[];
                    for (var i = 0; i < selectedFlags.length; i++) {
                      if (!selectedFlags[i] || i >= studentList.length) continue;
                      final name =
                          studentList[i].studentInfo['studentName']?.toString();
                      if (name != null && name.isNotEmpty) names.add(name);
                    }
                    if (names.isEmpty) {
                      showToast('يرجى اختيار الطلاب أولاً');
                      return;
                    }

                    final absentCount = studentList.length - names.length;
                    if (absentCount > 0) {
                      final confirmed = await showDialog<bool>(
                        context: dialogContext,
                        builder: (confirmContext) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          title: const Text('تأكيد الحضور'),
                          content: Text(
                            'لم يتم اختيار $absentCount طالب/طلاب — سيتم تسجيلهم كغائبين.\nهل تريد المتابعة؟',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(confirmContext).pop(false),
                              child: const Text('إلغاء'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.of(confirmContext).pop(true),
                              child: const Text('متابعة'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                    }

                    if (!pageContext.mounted) return;
                    Navigator.of(dialogContext).pop();
                    await processAttendance(
                      pageContext,
                      _teacher,
                      names,
                      selectedDate,
                    );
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
            onPressed: () async {
              final student = _findSelectedStudent();
              if (student == null || student.studentInfo.isEmpty) {
                showToast('اختر طالبًا أولاً');
                return;
              }
              final result = await Navigator.push(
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
              if (!mounted) return;
              if (result is Student) {
                TeacherSessionCache.patchStudent(
                  widget.branch,
                  widget.teacherName,
                  result,
                );
              }
              _reloadFromCache();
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

  Widget _buildSectionTableCard() {
    final disabled = section.isEmpty;

    return TeacherNavCard(
      title: 'جدول الحلقة',
      subtitle: disabled
          ? 'تعذر تحديد الحلقة'
          : '${studentsNames.length} طالب — الغياب والحفظ والمراجعة',
      icon: Icons.table_chart_rounded,
      accentColor: const Color(0xFF1565C0),
      onTap: disabled
          ? null
          : () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TeacherSectionDetailPage(
                    teacherName: widget.teacherName,
                    branch: widget.branch,
                    section: section,
                    teacher: _teacher,
                  ),
                ),
              );
              if (mounted) {
                _reloadFromCache();
                await _refreshAndRestartTimer();
              }
            },
    );
  }

  Widget _buildAttendanceCard() {
    return TeacherNavCard(
      title: 'تسجيل الحضور',
      subtitle: studentsNames.isEmpty
          ? 'لا يوجد طلاب في الحلقة'
          : 'تسجيل حضور ${studentsNames.length} طالب',
      icon: Icons.fact_check_rounded,
      accentColor: AppColors.primary,
      onTap: studentsNames.isEmpty ? null : _showAttendanceDialog,
    );
  }

  Widget _buildMessagesCard() {
    final userKey = MessagingService.userKey(
      role: 'teacher',
      name: widget.teacherName,
      branch: widget.branch,
    );

    return StreamBuilder<int>(
      stream: MessagingService.watchUnreadCount(
        userKey: userKey,
        role: 'teacher',
        branch: widget.branch,
        section: section,
      ),
      builder: (context, unreadSnap) {
        final unread = unreadSnap.data ?? 0;
        return TeacherNavCard(
          title: 'الرسائل',
          subtitle: unread > 0
              ? '$unread رسالة غير مقروءة'
              : 'إرسال واستقبال رسائل الحلقة',
          icon: Icons.mail_rounded,
          accentColor: const Color(0xFF6A1B9A),
          onTap: () => openMessagesPage(
            context,
            userRole: 'teacher',
            userName: widget.teacherName,
            branch: widget.branch,
            section: section,
          ),
          trailing: unread > 0
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE53935),
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _buildUnifiedContent() {
    final names = studentsNames.toSet().toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TeacherPageSectionHeader(
          title: 'إجراءات الحلقة',
          icon: Icons.bolt_rounded,
          color: AppColors.primary,
        ),
        _buildAttendanceCard(),
        const SizedBox(height: 12),
        _buildSectionTableCard(),
        const SizedBox(height: 22),
        const TeacherPageSectionHeader(
          title: 'التواصل',
          icon: Icons.forum_rounded,
          color: Color(0xFF6A1B9A),
        ),
        _buildMessagesCard(),
        const SizedBox(height: 22),
        const TeacherPageSectionHeader(
          title: 'متابعة طالب',
          icon: Icons.person_search_rounded,
          color: Color(0xFF1565C0),
        ),
        TeacherSectionCard(
          title: 'اختر طالبًا للمتابعة',
          icon: Icons.school_rounded,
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
        const SizedBox(height: 6),
        const TeacherPageSectionHeader(
          title: 'إدارة الحلقة',
          icon: Icons.manage_accounts_rounded,
          color: Color(0xFFEF6C00),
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
            backgroundColor: WebLayout.pageBackground(context),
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

  Future<void> processAttendance(
    BuildContext pageContext,
    Teacher teacher,
    List<String> selectedStudents,
    DateTime date,
  ) async {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      showToast('غير متصل بالانترنت');
      return;
    }

    if (!pageContext.mounted) return;

    await AppDialogs.showLoading(
      pageContext,
      message: 'جاري تسجيل الحضور...',
    );

    final year = date.year.toString();
    final monthDay = '${date.day}-${date.month}';
    final sqliteBatch = <Map<String, dynamic>>[];
    final attendanceWrites = <Map<String, dynamic>>[];
    final recapJobs = <Future<void>>[];

    try {
    for (final student in teacher.studentsList) {
      final studentInfo = student.studentInfo;
      if (!studentInfo.containsKey('studentName') ||
          !studentInfo.containsKey('sectionName') ||
          !studentInfo.containsKey('studentID')) {
        continue;
      }

      final studentName = studentInfo['studentName']?.toString() ?? '';
      final sectionName = studentInfo['sectionName']?.toString() ?? '';
      final studentID = studentInfo['studentID']?.toString() ?? '';
      if (sectionName.isEmpty || studentID.isEmpty) continue;

      final isPresent = selectedStudents.contains(studentName);
      final path =
          'branches/$globalcurrentuserbranch/sections/$sectionName/students/$studentID/attendance/$year';

      try {
        final attendanceDocRef = firestore1.doc(path);
        attendanceWrites.add({
          'ref': attendanceDocRef,
          'data': {monthDay: isPresent},
        });

        final yearMap = student.studentAttendances.putIfAbsent(
          year,
          () => <String, dynamic>{},
        ) as Map<String, dynamic>;
        yearMap[monthDay] = isPresent;
        patchStudentRecapFromAttendance(student, date.year, date.month, yearMap);

        final recapDocRef = firestore1
            .collection('branches')
            .doc(globalcurrentuserbranch)
            .collection('sections')
            .doc(sectionName)
            .collection('students')
            .doc(studentID)
            .collection('recap')
            .doc(year);

        recapJobs.add(
          syncAttendanceRecapForMonthFromMap(
            recapDocRef: recapDocRef,
            attendanceYearMap: Map<String, dynamic>.from(yearMap),
            month: date.month,
          ),
        );

        if (!kIsWeb) {
          final attendanceId = '$year-$monthDay';
          sqliteBatch.add({
            'attendanceID': '$attendanceId-$studentID',
            'studentID': studentID,
            'date': attendanceId,
            'attendanceText': isPresent.toString(),
          });
        }
      } catch (e) {
        showToast('فشل تحديث حضور $studentName: $e');
      }
    }

    const batchSize = 400;
    for (var i = 0; i < attendanceWrites.length; i += batchSize) {
      final chunk = attendanceWrites.skip(i).take(batchSize).toList();
      final batch = firestore1.batch();
      for (final write in chunk) {
        batch.set(
          write['ref'] as firestore.DocumentReference,
          write['data'] as Map<String, dynamic>,
          firestore.SetOptions(merge: true),
        );
      }
      await batch.commit();
    }

    if (recapJobs.isNotEmpty) {
      await Future.wait(recapJobs);
    }

    if (!kIsWeb && sqliteBatch.isNotEmpty) {
      await sqlDatabaseHelper.insertAttendanceBulk(sqliteBatch);
    }

    showToast('تم تسجيل الحضور');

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
    } catch (e) {
      showToast('فشل تسجيل الحضور: $e');
    } finally {
      AppDialogs.hideLoading(pageContext);
    }
  }
}