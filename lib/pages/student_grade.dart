// import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../teacher_session_cache.dart';
import 'modify_password.dart';
import '../web.dart';
import '../student_session_cache.dart';
import '../widget/grade_page_widgets.dart';
import '../widget/student_page_layout.dart';
import '../widget/student_topmenu.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../SQLITE.dart';
class GradesPage extends StatefulWidget {
  final String studentName;
  final String branch;
  final Student student;
  final String userType;
  final bool isammavisible;
  final double ammascrollposition;
  final bool istabarakvisible;
  final double tabarakscrollposition;
  final bool isotherpartsvisible;
  final double otherpartsscrollposition;
  final String ismodeButtonSelected; 

  GradesPage({
    required this.studentName,
    required this.branch,
    required this.student,
    required this.userType,
    this.isammavisible  = false,
    this.ammascrollposition = 0.0,
    this.istabarakvisible  = false,
    this.tabarakscrollposition = 0.0,
    this.isotherpartsvisible  = true,
    this.otherpartsscrollposition = 0.0,
    this.ismodeButtonSelected = "right", // Default value
  });

  @override
  _GradesPageState createState() => _GradesPageState();
}

class _GradesPageState extends State<GradesPage> {
  bool isAMMAVisible = false;
  bool isTABARAKVisible = false;
  bool isOTHERPARTSVisible = true;
  final AMMAItem ammaitems = AMMAItem();
  final TABARAKItem tabarakitem = TABARAKItem();
  late String ismodeButtonSelected; // Declare a variable to hold the value
  late Student student;
  bool _isLoading = false; // To track loading sta

  late ScrollController _ammascrollcontroller;
  late ScrollController _tabarakscrollcontroller;
  late ScrollController _otherpartscrollcontroller;
    DateTime? lastUpdateTime;
    String lastUpdateString = "...";
    Timer? updateTimer;










  Future<void> _pullRefresh() async {
    if (globalcurrentusertype != 'student') return;
    try {
      final studentSection = await getSection(username: widget.studentName);
      if (studentSection == null) return;

      final needsParts = student.studentParts.isEmpty;
      final studentInformation = await downloadStudentDatabase(
        section: studentSection,
        studentName: widget.studentName,
        studentId: student.studentInfo['studentID']?.toString(),
        mode: needsParts ? StudentSyncMode.full : StudentSyncMode.light,
        clearLocal: false,
        existingParts: student.studentParts,
      );

      if (!mounted) return;
      setState(() {
        student = Student(
          studentInfo: studentInformation['studentInfo'] ?? {},
          studentParts: studentInformation['studentParts'] ?? {},
          studentAttendances: studentInformation['studentAttendances'] ?? {},
          studentHomeworks: Map<String, dynamic>.from(
            studentInformation['studentHomeworks'] ?? {},
          ),
          studentRecap: {},
        );
      });
      await _refreshAndRestartTimer();
      StudentSessionCache.patchFromStudent(
        widget.branch,
        widget.studentName,
        student,
      );
    } catch (e) {
      showToast('هناك خطأ: $e');
    }
  }

  Future<void> _reloadAfterGradeEdit(
    BuildContext overlayContext, {
    required String section,
    required String teacherName,
    bool closeFormDialog = true,
  }) async {
    try {
      final studentData = await downloadStudentDatabase(
        section: section,
        studentName: widget.studentName,
        studentId: student.studentInfo['studentID']?.toString(),
        mode: StudentSyncMode.full,
        clearLocal: false,
      );
      if (!mounted) return;

      if (overlayContext.mounted) {
        closeGradeEditOverlays(
          overlayContext,
          closeFormDialog: closeFormDialog,
        );
      }

      final refreshed = Student(
        studentInfo: Map<String, dynamic>.from(studentData['studentInfo'] ?? {}),
        studentParts: Map<String, dynamic>.from(studentData['studentParts'] ?? {}),
        studentAttendances:
            Map<String, dynamic>.from(studentData['studentAttendances'] ?? {}),
        studentHomeworks:
            Map<String, dynamic>.from(studentData['studentHomeworks'] ?? {}),
        studentRecap: Map<String, dynamic>.from(studentData['studentRecap'] ?? {}),
      );

      setState(() => student = refreshed);
      await _refreshAndRestartTimer();

      StudentSessionCache.patchFromStudent(
        widget.branch,
        widget.studentName,
        refreshed,
      );
      if (globalcurrentusertype == 'teacher') {
        TeacherSessionCache.patchStudentData(
          widget.branch,
          teacherName,
          refreshed.studentInfo['studentID']?.toString() ?? '',
          parts: refreshed.studentParts,
        );
      }
    } catch (e) {
      if (overlayContext.mounted) {
        closeGradeEditOverlays(
          overlayContext,
          closeFormDialog: closeFormDialog,
        );
      }
      if (mounted) showToast('خطأ: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeLastUpdate();
    _initializeStudentData();


    student = widget.student; // Initialize student from the widget
    isAMMAVisible = widget.isammavisible;
    isTABARAKVisible = widget.istabarakvisible;
    isOTHERPARTSVisible = widget.isotherpartsvisible;
    ismodeButtonSelected = widget.ismodeButtonSelected;
    _ammascrollcontroller = ScrollController();
    _tabarakscrollcontroller = ScrollController();
    _otherpartscrollcontroller = ScrollController();

    if (isAMMAVisible) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
        if (ismodeButtonSelected == "right") {
          _ammascrollcontroller.jumpTo(widget.ammascrollposition);
        }
    });
    }
    if (isOTHERPARTSVisible) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ismodeButtonSelected == "right"){
      _otherpartscrollcontroller.jumpTo(widget.otherpartsscrollposition);
      }
    });
    }



  }
  
  Future<void> _initializeStudentData() async {
    try {
      Map<String, dynamic> studentInformation = {
        'studentInfo': Map<String, dynamic>.from(widget.student.studentInfo),
        'studentParts': Map<String, dynamic>.from(widget.student.studentParts),
        'studentAttendances':
            Map<String, dynamic>.from(widget.student.studentAttendances),
      };

      if (!kIsWeb) {
        final local = await _getStudentDataFromLocalDatabase(widget.studentName);
        if (local != null && local.isNotEmpty) {
          studentInformation = local;
        }
      }

      final info = Map<String, dynamic>.from(
        studentInformation['studentInfo'] as Map<String, dynamic>? ?? {},
      );
      final parts = Map<String, dynamic>.from(
        studentInformation['studentParts'] as Map<String, dynamic>? ?? {},
      );

      if (info.isEmpty) {
        setState(() => _isLoading = true);

        final studentSection = await getSection(username: widget.studentName);
        if (studentSection == null) {
          showToast('حدث خطأ');
          return;
        }

        studentInformation = await downloadStudentDatabase(
          section: studentSection,
          studentName: widget.studentName,
          studentId: info['studentID']?.toString(),
          mode: StudentSyncMode.full,
          clearLocal: false,
        );
        await _refreshAndRestartTimer();

        studentHomeworks = Map<String, dynamic>.from(
          studentInformation['studentHomeworks'] ?? {},
        );
      } else if (parts.isEmpty) {
        setState(() => _isLoading = true);

        final section = info['sectionName']?.toString() ?? '';
        final studentId = info['studentID']?.toString() ?? '';
        if (section.isNotEmpty && studentId.isNotEmpty) {
          studentInformation['studentParts'] = await fetchAndSaveParts(
            branch: widget.branch,
            section: section,
            studentID: studentId,
            sqlDatabaseHelper: sqlDatabaseHelper,
          );
        }
      }

      if (studentInformation.isEmpty) {
        showToast('حدث خطأ');
        return;
      }

      final processedStudentInfo = studentInformation['studentInfo'] ?? {};
      final processedStudentParts = studentInformation['studentParts'] ?? {};
      final processedStudentAttendances =
          studentInformation['studentAttendances'] ?? {};

      if (globalcurrentusertype == 'student') {
        final connectivityResult = await Connectivity().checkConnectivity();
        if (connectivityResult == ConnectivityResult.none) {
          studentHomeworks = await _getHomeworkDataFromLocalDatabase(
            studentID: studentInformation['studentInfo']['studentID'],
          );
        } else {
          studentHomeworks = await fetchAndSaveHomeworks(
            studentid: studentInformation['studentInfo']['studentID'],
            studentname: studentInformation['studentInfo']['studentName'],
            sectionName: studentInformation['studentInfo']['sectionName'],
          );
        }
      }

      setState(() {
        student = Student(
          studentInfo: processedStudentInfo,
          studentParts: processedStudentParts,
          studentAttendances: processedStudentAttendances,
          studentHomeworks: globalcurrentusertype == 'student'
              ? studentHomeworks
              : widget.student.studentHomeworks,
          studentRecap: widget.student.studentRecap,
        );
      });

      if (globalcurrentusertype == 'teacher' &&
          processedStudentParts.isNotEmpty) {
        TeacherSessionCache.patchStudentData(
          widget.branch,
          globalcurrentusername,
          info['studentID']?.toString() ?? '',
          parts: Map<String, dynamic>.from(processedStudentParts),
        );
      }
    } catch (e) {
      showToast('خطأ في تحديث البيانات: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<Map<String, dynamic>?> _getStudentDataFromLocalDatabase(String studentName) async {


  try {
    // Fetch student info from SQLite
    final List<Map<String, dynamic>> studentRecords = await sqlDatabaseHelper.getStudentInfoByName(studentName);
    if (studentRecords.isEmpty) {
      //showToast("Student not found in local database.");
      return null;
    }
    final studentInfo = studentRecords.first;

    // Fetch parts for student from SQLite
    final List<Map<String, dynamic>> studentPartsRecords = await sqlDatabaseHelper.getStudentParts(studentInfo['studentID']);

    final Map<String, dynamic> studentPartsMap = {};
    for (final part in studentPartsRecords) {
      final String partID = part['partID'];

      // Fetch pages for the part
      final List<Map<String, dynamic>> pages = await sqlDatabaseHelper.getPagesForPart(studentInfo['studentID'], partID);
      final Map<String, dynamic> pagesMap = {};

      // Process pages and their attributes
      for (final page in pages) {
        final String pageID = page['pageID'] ?? 'Unknown';

        // Add lastDate and other attributes to the page
        pagesMap[pageID] = {
          'pageID': pageID,
          'lastDate': page['lastDate'] ?? 'Unknown',
          'pagenumber': page['pagenumber'] ?? 'Unknown',
          'toAya': page['toAya'] ?? 'Unknown',
          ...page, // Include other page details
        };
      }

      // Add the part and its pages to the parts map
      studentPartsMap[partID] = {
        'partID': partID,
        'pages': pagesMap,
      };
    }

    // Attendances
    final List<Map<String, dynamic>> studentAttendancesRecords =
    await sqlDatabaseHelper.getStudentAttendances(studentInfo['studentID']);

    final Map<String, Map<String, dynamic>> studentAttendancesMap = {};

    for (final attendanceRecord in studentAttendancesRecords) {
      final String date = attendanceRecord['date']; // Full date (e.g., "2025-01-01")
      final String year = date.split('-')[0]; // Extract the year
      final String monthDay = date.split('-').sublist(1).join('-'); // Extract "MM-DD"
      final bool isPresent = attendanceRecord['attendanceText'] == 'true'; // Convert to boolean

      // Ensure year is initialized
      final Map<String, dynamic> attendancesForYear =
          studentAttendancesMap.putIfAbsent(year, () => {});

      // Add the attendance status for the specific date
      attendancesForYear[monthDay] = isPresent;
    }
    // Combine all data into a single map

    return {
      'studentInfo': Map<String, dynamic>.from(studentInfo), // Student info
      'studentParts': Map<String, dynamic>.from(studentPartsMap), // Parts with pages
      'studentAttendances': Map<String, dynamic>.from(studentAttendancesMap), // Homeworks grouped by date
    };
  } catch (e) {
    // Handle exceptions and display error
    showToast('Error fetching student data from local database: $e');
    return null;
  }
}

  Future<Map<String, dynamic>> _getHomeworkDataFromLocalDatabase({
    required String studentID,
  }) async {
    try {
      final List<Map<String, dynamic>> homeworkRecords = await sqlDatabaseHelper.getStudentHomeworks(studentID);
      final Map<String, dynamic> studentHomeworks = {};
      for (final record in homeworkRecords) {
        final String date = record['date'] ?? '';
        final String homeworkID = record['homeworkID'] ?? '';
        final String homeworkText = record['homeworkText'] ?? '';
        if (date.isEmpty || homeworkID.isEmpty || homeworkText.isEmpty) continue;

        studentHomeworks.putIfAbsent(date, () => {
          'date': date,
          'homeworks': <String, Map<String, dynamic>>{},
        });

        studentHomeworks[date]['homeworks'][homeworkID] = {
          'homeworkID': homeworkID,
          'homeworkText': homeworkText,
        };
      }
      return studentHomeworks;
    } catch (e) {
      showToast('Error fetching student data from local database: $e');
      return {}; // Return an empty map instead of null
    }
  }












  @override
  void dispose() {
    _ammascrollcontroller.dispose();
    _tabarakscrollcontroller.dispose();
    _otherpartscrollcontroller.dispose();
    updateTimer?.cancel(); // Stop the timer when the screen is destroyed

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
      
    String teacherName = widget.student.studentInfo["teacherName"]??"";
    String section = widget.student.studentInfo["sectionName"]??"";
    String studentId = widget.student.studentInfo["studentID"]??"";

    final layout = StudentPageLayout.of(context);
    final panelHeight = layout.mainPanelHeight();
    final ammaPanelHeight = layout.subPanelHeight(
      panelHeight: panelHeight,
      ratio: 0.48,
      min: 200,
      max: 300,
    );
    final otherPartsHeight = layout.subPanelHeight(
      panelHeight: panelHeight,
      ratio: 0.65,
      min: 260,
      max: 460,
    );
    final surahTileWidth = layout.isCompact ? 112.0 : 130.0;

    return ResponsiveScaffold(
      body: WillPopScope(
      onWillPop: () async {
        if (globalcurrentusertype == 'student') {
          Navigator.pop(context);
          return false;
        }
        if (globalcurrentusertype == 'teacher') {
          Navigator.pop(context);
          return false;
        }
        return true;
      },

      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            Column(
              children: [
                TopMenu(
              usertype: globalcurrentusertype == "student"? "طالب" : "أستاذ",
              studentName: widget.studentName,
              teacherName: teacherName,
              branch: globalcurrentuserbranch,
              section: section,
              modifyPassword: modifyPassword,
              logout: logout,
              studentID: student.studentInfo["studentID"]??"",
              showBackArrow: true,
              showMenu: globalcurrentusertype == 'student',
            ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _pullRefresh,
                    child: Padding(
                    padding: layout.pagePadding(vertical: 6),
                    child: layout.constrainContent(
                      SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // switch between levels and history
                      GradeModeSelector(
                        selectedMode: ismodeButtonSelected,
                        fontSize: layout.bodyFontSize(normal: 13, compact: 11),
                        onModeChanged: (mode) {
                          setState(() => ismodeButtonSelected = mode);
                        },
                      ),
                          if (ismodeButtonSelected == "right")
                      Column(
                        children: [
                          const SizedBox(height: 10),
                          GradeRecencyLegend(
                            fontSize: layout.bodyFontSize(normal: 11, compact: 10),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                                height: panelHeight,
                                width: double.infinity, // Makes the container take the full width of the screen
                                child: SingleChildScrollView(
                                    child: Column(
                                        mainAxisAlignment: MainAxisAlignment.start, // Ensure the content starts from the top
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                            children: [               
                                                Center(
                                                  child: 
                                                    Column(
                                                      children: [
                            

                                                            GradeSectionHeader(
                                                              title: 'جزء عم',
                                                              expanded: isAMMAVisible,
                                                              fontSize: layout.titleFontSize(normal: 15, compact: 14),
                                                              onTap: () {
                                                                setState(() {
                                                                  isAMMAVisible = !isAMMAVisible;
                                                                });
                                                              },
                                                            ),
                                                            
                                                            if (isAMMAVisible)
                                                              GradeSectionPanel(
                                                                height: ammaPanelHeight,
                                                                child: Column(
                                                                  children: [
                                                                  if (globalcurrentusertype == "teacher")
                                                                    GradeFullPartButton(
                                                                      onPressed: () {
                                                                        DateTime initialDate = DateTime.now();
                                                                        String selectedDate = "${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}";
                                                                        String selectedType = "New";
                                                                        allsouratshowdialog(
                                                                          context,
                                                                          selectedType,
                                                                          selectedDate,
                                                                          initialDate,
                                                                          "AMMA",
                                                                        );
                                                                      },
                                                                    ),
                                                                    Expanded( 
                                                                  child: SingleChildScrollView(
                                                                  controller: _ammascrollcontroller,
                                                                  child: Column(
                                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                                    children: [
                                                                      for (int i = 0; i < 19; i++)
                                                                        Row(
                                                                          mainAxisAlignment: MainAxisAlignment.center, // Center Row content
                                                                          children: [
                                                                            for (int j = 0; j < 2; j++)
                                                                              if ((i * 2 + j) < ammaitems.items.length)
                                                                                _buildSurahProgressTile(
                                                                                  itemData: ammaitems.items[(i * 2 + j)],
                                                                                  juz: 'AMMA',
                                                                                  width: surahTileWidth,
                                                                                  onTap: globalcurrentusertype == 'teacher'
                                                                                      ? () {
                                                                                          final surah = ammaitems.items[(i * 2 + j)].split('-');
                                                                                          final surahName = surah[0];
                                                                                          final surahtotalAYAT = surah[1];
                                                                                          final pagenumber = surah[2];
                                                                                          const isCompleted = false;
                                                                                          const fromAyah = 1;
                                                                                          final toAyah = int.parse(surahtotalAYAT);
                                                                                          final initialDate = DateTime.now();
                                                                                          final selectedDate =
                                                                                              '${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}';
                                                                                          const selectedType = 'New';
                                                                                          _souratshowdialog(
                                                                                            context,
                                                                                            surahName,
                                                                                            isCompleted,
                                                                                            fromAyah,
                                                                                            toAyah,
                                                                                            surahtotalAYAT,
                                                                                            selectedType,
                                                                                            selectedDate,
                                                                                            initialDate,
                                                                                            'AMMA',
                                                                                            _ammascrollcontroller.offset,
                                                                                            0.0,
                                                                                            pagenumber,
                                                                                          );
                                                                                        }
                                                                                      : null,
                                                                                ),
                                                                                
                                                                          ],
                                                                        ),
                                                                    ],
                                                                  ),
                                                                ),
                                                            
                                                                    ),
                                                                  ],
                                                                ),

                                                                
                                                            
                                                              ),
                                                            const SizedBox(height: 10),

                                                            GradeSectionHeader(
                                                              title: 'جزء تبارك',
                                                              expanded: isTABARAKVisible,
                                                              fontSize: layout.titleFontSize(normal: 15, compact: 14),
                                                              onTap: () {
                                                                setState(() {
                                                                  isTABARAKVisible = !isTABARAKVisible;
                                                                });
                                                              },
                                                            ),
                                                            if (isTABARAKVisible)
                                                              GradeSectionPanel(
                                                                height: ammaPanelHeight,
                                                                child: Column(
                                                                  children: [
                                                                    if (globalcurrentusertype == 'teacher')
                                                                      GradeFullPartButton(
                                                                        onPressed: () {
                                                                          final initialDate = DateTime.now();
                                                                          final selectedDate =
                                                                              '${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}';
                                                                          const selectedType = 'New';
                                                                          allsouratshowdialog(
                                                                            context,
                                                                            selectedType,
                                                                            selectedDate,
                                                                            initialDate,
                                                                            'TABARAK',
                                                                          );
                                                                        },
                                                                      ),
                                                                    Expanded(
                                                                child: SingleChildScrollView(
                                                                  controller: _tabarakscrollcontroller,
                                                                  child: Column(
                                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                                    children: [
                                                                      for (int i = 0; i < 6; i++)
                                                                        Row(
                                                                          mainAxisAlignment: MainAxisAlignment.center,
                                                                          children: [
                                                                            for (int j = 0; j < 2; j++)
                                                                              if ((i * 2 + j) < tabarakitem.items.length)
                                                                                _buildSurahProgressTile(
                                                                                  itemData: tabarakitem.items[(i * 2 + j)],
                                                                                  juz: 'TABARAK',
                                                                                  width: surahTileWidth,
                                                                                  onTap: globalcurrentusertype == 'teacher'
                                                                                      ? () {
                                                                                          final surah = tabarakitem.items[(i * 2 + j)].split('-');
                                                                                          final surahName = surah[0];
                                                                                          final surahAYAT = surah[1];
                                                                                          final pagenumber = surah[2];
                                                                                          const isCompleted = false;
                                                                                          const fromAyah = 1;
                                                                                          final toAyah = int.parse(surahAYAT);
                                                                                          final initialDate = DateTime.now();
                                                                                          final selectedDate =
                                                                                              '${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}';
                                                                                          const selectedType = 'New';
                                                                                          _souratshowdialog(
                                                                                            context,
                                                                                            surahName,
                                                                                            isCompleted,
                                                                                            fromAyah,
                                                                                            toAyah,
                                                                                            surahAYAT,
                                                                                            selectedType,
                                                                                            selectedDate,
                                                                                            initialDate,
                                                                                            'TABARAK',
                                                                                            0.0,
                                                                                            _tabarakscrollcontroller.offset,
                                                                                            pagenumber,
                                                                                          );
                                                                                        }
                                                                                      : null,
                                                                                ),
                                                                          ],
                                                                        ),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ),
                                                                  ],
                                                                ),
                                                              ),
                                                            const SizedBox(height: 10),
                                                          
                                                            GradeSectionHeader(
                                                              title: 'باقي الأجزاء',
                                                              expanded: isOTHERPARTSVisible,
                                                              fontSize: layout.titleFontSize(normal: 15, compact: 14),
                                                              onTap: () {
                                                                setState(() {
                                                                  isOTHERPARTSVisible = !isOTHERPARTSVisible;
                                                                });
                                                              },
                                                            ),
                                                            if (isOTHERPARTSVisible)
                                                              GradeSectionPanel(
                                                                height: otherPartsHeight,
                                                                child: SingleChildScrollView(
                                                                  controller: _otherpartscrollcontroller,
                                                                  child: Column(
                                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                                    children: [
                                                                      for (int i = 0; i < 10; i++)
                                                                        Row(
                                                                          mainAxisAlignment: MainAxisAlignment.center,
                                                                          children: [
                                                                            for (int j = 0; j < 3; j++)
                                                                              if ((i * 3 + j) < 28)
                                                                                GradePartTile(
                                                                                  label: 'الجزء ${(i * 3 + j + 1)}',
                                                                                  fontSize: layout.bodyFontSize(normal: 13, compact: 12),
                                                                                  progressWidget: buildProgressBar(
                                                                                    (i * 3 + j + 1),
                                                                                    student.studentParts,
                                                                                  ),
                                                                                  onTap: globalcurrentusertype == 'teacher'
                                                                                      ? () {
                                                                                          final itemName = '${(i * 3 + j + 1)}';
                                                                                          _pagesOTHERSshowdialog(
                                                                                            context,
                                                                                            itemName,
                                                                                            studentId,
                                                                                            widget.branch,
                                                                                            widget.student.studentInfo['sectionName'],
                                                                                            widget.student.studentInfo['teacherName'],
                                                                                            widget.studentName,
                                                                                            _otherpartscrollcontroller.offset,
                                                                                          );
                                                                                        }
                                                                                      : null,
                                                                                ),
                                                                          ],
                                                                        ),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ),
                                                              ],
                                                            ),
                                                          )
                                                      ],
                                                      ),
                                                    ),
                                                  ),
                                              
                        ],
                      ),
                                            
                      if (ismodeButtonSelected == "middle")
                        SizedBox(
                          height: panelHeight,
                          child: SingleChildScrollView(
                            child: Container(
                              margin: const EdgeInsets.only(top: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: buildStudytimelineDisplay(
                                student.studentParts,
                                globalcurrentuserbranch,
                                section,
                                studentId,
                                context,
                                widget.student.studentInfo['teacherName'],
                                widget.student.studentInfo['studentName'],
                                widget.userType,
                                onGradesChanged: () => _reloadAfterGradeEdit(
                                  context,
                                  section: section,
                                  teacherName:
                                      widget.student.studentInfo['teacherName']
                                          ?.toString() ??
                                          '',
                                  closeFormDialog: false,
                                ),
                              ),
                            ),
                          ),
                        ),
                      
                      if (ismodeButtonSelected == "left")
                        const GradeTypeLegend(),
                      if (ismodeButtonSelected == "left")

                        SizedBox(
                          height: panelHeight,
                          child: SingleChildScrollView(
                            child: Container(
                              margin: const EdgeInsets.only(top: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: buildStudyHistoryDisplay(student.studentParts),
                            ),
                          ),
                        ),
                      
    
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  ),
        if (_isLoading)
          Container(
            color: Colors.black26,
            child: const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          ],
        ),
      ),
    ),
    );
  }

// Helper widget to build each legend item
Widget _buildSurahProgressTile({
  required String itemData,
  required String juz,
  required double width,
  VoidCallback? onTap,
}) {
  final surah = itemData.split('-');
  final surahAyat = surah[1];
  final surat = surah[0];
  final result = getCompletedPercentage(
    int.parse(surahAyat),
    student.studentParts,
    surat,
    juz,
  );
  final completedPercentage = (result['percentage'] as num).toDouble();
  final toAya = result['toAya'] as int;

  return GradeSurahTile(
    width: width,
    label: '${surah[0]} ($toAya / ${int.parse(surahAyat)})',
    completedPercentage: completedPercentage,
    progressColor: getColorForLevel(student.studentParts, surat, juz),
    onTap: onTap,
  );
}

// Helper widget to build each legend item — kept for compatibility; unused in grades UI.
  void _pagesOTHERSshowdialog(
    BuildContext context,
    String itemName,
    String studentId,
    String? branch,
    String? section,
    String teacherName,
    String? studentName,
    double otherpartsoffset,
  ) {
    DateTime initialDate = DateTime.now();
    String selectedDate = "${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}";
    AllPartsBorders allBorders = AllPartsBorders();
    int partNumber = int.tryParse(itemName) ?? 1;
    Map<String, double> borders = allBorders.getBorders(partNumber);
    double startValue = borders["start"] ?? 1.0;
    double endValue = borders["end"] ?? 100.0;
    double selectedStart = startValue;
    double selectedEnd = endValue;
    String selectedPage = "";
    String selectedType = "AddNew";
    bool isOnePageSelected = false;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                title: Text(
                  'تعديل في الجزء $itemName',
                  textAlign: TextAlign.right,
                ),
                content: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: isOnePageSelected,
                            onChanged: (bool? value) {
                              setState(() {
                                isOnePageSelected = value ?? false;
                              });
                            },
                          ),
                          Text('صفحة واحدة؟'),
                        ],
                      ),
                      SizedBox(height: 16),
                      if (isOnePageSelected)
                        TextField(
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: "رقم الصفحة",
                          ),
                          onChanged: (value) {
                            selectedPage = value;
                          },
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('من الصفحة: ${selectedStart.toInt()}', style: TextStyle(fontWeight: FontWeight.bold)),
                                SizedBox(width: 34),
                                Text('إلى الصفحة: ${selectedEnd.toInt()}', style: TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            SizedBox(height: 16),
                            RangeSlider(
                              values: RangeValues(selectedStart, selectedEnd),
                              min: startValue,
                              max: endValue,
                              labels: RangeLabels(selectedStart.toString(), selectedEnd.toString()),
                              onChanged: (RangeValues values) {
                                setState(() {
                                  selectedStart = values.start;
                                  selectedEnd = values.end;
                                });
                              },
                              activeColor: Colors.blue,
                              inactiveColor: Colors.grey,
                            ),
                          ],
                        ),
                      SizedBox(height: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Radio<String>(
                                value: "AddNew",
                                groupValue: selectedType,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedType = value!;
                                  });
                                },
                              ),
                              Text('حفظ جديد'),
                            ],
                          ),
                          Row(
                            children: [
                              Radio<String>(
                                value: "AddRevision",
                                groupValue: selectedType,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedType = value!;
                                  });
                                },
                              ),
                              Text('مراجعة'),
                            ],
                          ),

                        ],
                      ),
                      SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            selectedDate,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          SizedBox(width: 10),
                          InkWell(
                            onTap: () async {
                              DateTime? pickedDate = await showDatePicker(
                                context: context,
                                initialDate: initialDate,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (pickedDate != null) {
                                setState(() {
                                  selectedDate = "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                                });
                              }
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.blueAccent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.3),
                                    spreadRadius: 1,
                                    blurRadius: 5,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              padding: EdgeInsets.all(5),
                              child: Icon(
                                Icons.calendar_month,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: Text('إلغاء'),
                  ),
                  TextButton(
                    onPressed: () {
                      _submitModifyOTHERS(
                        context,
                        teacherName,
                        studentName.toString(),
                        studentId,
                        branch.toString(),
                        section.toString(),
                        itemName,
                        isOnePageSelected,
                        selectedPage,
                        selectedStart.toInt(),
                        selectedEnd.toInt(),
                        selectedType,
                        selectedDate,
                        startValue.toInt(),
                        endValue.toInt(),
                        otherpartsoffset,
                      );
                    },
                    child: Text('إرسال'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
  
  Future<void> _submitModifyOTHERS(
  BuildContext context, String teacherName, String studentName, String studentid,
  String branch,  String section,
  String part,  bool isOnePageSelected,
  String selectedPage,  int selectedStart,
  int selectedEnd,  String selectedType,
  String selectedDate,   int startLimit,
  int endLimit,  double otherPartsOffset,
) async {

  // Validate single-page selection
  if (isOnePageSelected) {
    if (selectedPage.isEmpty) {
      showToast("الرجاء اختيار الصفحة");
      return;
    }

    int page = int.tryParse(selectedPage) ?? -1;
    if (page < startLimit || page > endLimit) {
      showToast("خطأ : يجب أن تكون الصفحة بين  [$startLimit, $endLimit]. ");
      return;
    }
  }
  // Check connectivity
  ConnectivityResult connectivityResult = await Connectivity().checkConnectivity();
  if (connectivityResult == ConnectivityResult.none) {
    showToast("غير متصل بالانترنت");
    return;
  }

  // Show loading dialog
  showLoadingDialog(context);

  // test for revision, if already exists .
if (selectedType == "AddRevision") {
  Map<String, dynamic> pages = (student.studentParts[part] as Map<String, dynamic>)['pages'];
  if (isOnePageSelected) {
    String selectedPageID = selectedPage;
    if (!pages.containsKey(selectedPageID)) {
      showToast("الصفحة المختارة غير موجودة.");
      if (context.mounted) hideLoadingDialog(context);
      return;
    }
  } else {
    for (int page = selectedStart; page <= selectedEnd; page++) {
      String selectedPageID = page.toString();
      if (!pages.containsKey(selectedPageID)) {
        showToast("الصفحة $selectedPageID غير موجودة.");
        hideLoadingDialog(context);

        return;
      }
    }
  }
}



  try {
    if (selectedType == "AddNew" || selectedType == "AddRevision") {
      await _writePartsOTHERS(
        studentName,
        branch,
        section,
        part,
        isOnePageSelected,
        selectedPage,
        selectedStart,
        selectedEnd,
        selectedType,
        selectedDate,
      );
    } else if (selectedType == "DeleteNew"  || selectedType == "DeleteRevision" ) {
      await _deleteParts(
        studentid,
        selectedType,
        context,
        studentName,
        branch,
        section,
        part.toString(),
        isOnePageSelected,
        selectedPage,
        selectedStart,
        selectedEnd,
        selectedDate,
        "1",
      );
    }
    await _reloadAfterGradeEdit(
      context,
      section: section,
      teacherName: teacherName,
    );
  } catch (e) {
    hideLoadingDialog(context);
    showToast("خطأ: $e");
  }
}
  
Future<void> _writePartsOTHERS( 
  String studentName,
  String branch,
  String section,
  String part,
  bool isOnePageSelected,
  String selectedPage,
  int selectedStart,
  int selectedEnd,
  String selectedType, // "AddNew" or "AddRevision"
  String selectedDate,
) async {
  try {
    // Fetch the student document ID
    final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;

    final studentSnapshot = await firestore1
        .collection("branches")
        .doc(branch)
        .collection("sections")
        .doc(section)
        .collection("students")
        .where("name", isEqualTo: studentName)
        .get();

    final studentDocId = studentSnapshot.docs.first.id;

    // Reference to the part document
    final partDocRef = firestore1
        .collection("branches")
        .doc(branch)
        .collection("sections")
        .doc(section)
        .collection("students")
        .doc(studentDocId)
        .collection("parts")
        .doc(part);

    // Create part document if it does not exist
    if (!(await partDocRef.get()).exists) {
      await partDocRef.set({});}

    // Format the date with the selectedType prefix
    final dateWithPrefix = selectedType == "AddNew" ? "N-$selectedDate" : "R-$selectedDate";  // we are in addd : so no delete here

    // Reference recap document

    final recapDocRef = firestore1
        .collection("branches")
        .doc(branch)
        .collection("sections")
        .doc(section)
        .collection("students")
        .doc(studentDocId)
        .collection("recap")
        .doc(selectedDate.split('-')[0]);

    final pagesRef = partDocRef.collection("pages");

    // Handle single or multiple page updates
    if (isOnePageSelected) {
        final pageDocRef = pagesRef.doc(selectedPage);
        await _addonepagedocandrecap(pageDocRef, recapDocRef, dateWithPrefix, selectedDate, selectedType, 1.0);
    } else {
      for (int page = selectedStart; page <= selectedEnd; page++) {
        final pageDocRef = pagesRef.doc(page.toString());
        await _addonepagedocandrecap( pageDocRef, recapDocRef, dateWithPrefix, selectedDate, selectedType, 1.0);
      }
    }
  } catch (e) {
    showToast("Failed to write data to Firestore: $e");
  }
}
  
  Future<void> _addonepagedocandrecap(
    firestore.DocumentReference pageDocRef,
    firestore.DocumentReference recapDocRef,
    String dateWithPrefix,
    String selectedDate,
    String selectedType, // "AddNew" or "AddRevision"
    double pageCount,
  ) async {
    try {
     // Update or create the page document
    final pageDocSnapshot = await pageDocRef.get();

    if (!pageDocSnapshot.exists) {
      // If the document does not exist, create it
      await pageDocRef.set({
        "lastData": selectedDate,
        "studyHistory": firestore.FieldValue.arrayUnion([dateWithPrefix]),
      });

      // Update the recap for one page
      await _updaterecapADD(
        selectedDate: selectedDate,
        dateWithPrefix: dateWithPrefix,
        pageCount: pageCount,
        recapDocRef: recapDocRef,
      );

      } else {
        // Check if the same page and date already exist
        final pageData = pageDocSnapshot.data() as Map<String, dynamic>;
        final studyHistory = pageData["studyHistory"] as List<dynamic>? ?? [];

        if ((!studyHistory.contains(dateWithPrefix) &&
          !studyHistory.any((entry) => entry.startsWith('N'))) ||
          ((selectedType=="AddRevision" ) && (!studyHistory.contains(dateWithPrefix)))) {

              // Update the document and the recap only if the page is not already added for the same date
              await pageDocRef.update({
                "lastData": selectedDate,
                "studyHistory": firestore.FieldValue.arrayUnion([dateWithPrefix]),
              });

              // Update the recap for one page
              await _updaterecapADD(
                selectedDate: selectedDate,
                dateWithPrefix: dateWithPrefix,
                pageCount: pageCount,
                recapDocRef: recapDocRef,
              );
      }
      else {
            showToast("الصفحة موجودة بالفعل");
        }
      }



  } catch (e) {
    showToast("Error updating page or recap: $e");
  }
}

  Future<void> _updaterecapADD({
  required String selectedDate,
  required String dateWithPrefix,
  required double pageCount,
  required firestore.DocumentReference recapDocRef,
}) async {
  // Extract month and prefix
  final month = selectedDate.split('-')[1]; // Extract month
  final norr = dateWithPrefix.split('-')[0]; // Extract prefix (N or R)
  String lastRecap = "", newRecap = "";

  final recapSnapshot = await recapDocRef.get();

  if (!recapSnapshot.exists) {
    // Create a new recap if it doesn't exist
    await recapDocRef.set({
      month: "$norr-$pageCount",
    });
  } else {
    final data = recapSnapshot.data() as Map<String, dynamic>;

    if (!data.containsKey(month)) {
      // Add the month if it doesn't exist
      await recapDocRef.update({
        month: "$norr-$pageCount",
      });
    } else {
      // Update the recap for the month
      lastRecap = data[month] as String;
      newRecap = updateRecapstringOneMonth(lastRecap, pageCount, norr, false);
      await recapDocRef.update({
        month: newRecap,
      });
    }
  }
}


  Future<void> _deleteParts(
  String  studentId,
  String selectedType, // "DeleteNew" || "DeleteRevision"
  BuildContext context,
  String studentName,
  String branch,
  String section,
  String part,
  bool isOnePageSelected,
  String selectedPage,
  int selectedStart,
  int selectedEnd,
  String selectedDate,
  String pageCount,
) async {
  try {
final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;

    // Reference the part document
    final partDocRef = firestore1
        .collection("branches")
        .doc(branch)
        .collection("sections")
        .doc(section)
        .collection("students")
        .doc(studentId)
        .collection("parts")
        .doc(part);

    // Validate part document existence
    if (!(await partDocRef.get()).exists) {
      Navigator.of(context).pop();
      showToast("Error: Part not found.");
      return;
    }

    final pagesRef = partDocRef.collection("pages");

    // Format recap date
    final dateWithPrefix =  selectedType == "DeleteNew" ? "N-$selectedDate" : "R-$selectedDate";
    final recapDocRef = firestore1.collection("branches")
        .doc(branch).collection("sections").doc(section).collection("students").doc(studentId).collection("recap")
        .doc(selectedDate.split('-')[0]);

    if (isOnePageSelected) {
      // Delete the selected page
      final pageDocRef = pagesRef.doc(selectedPage);

      await updatepartsAndRecapafterdelete(
        pageDocRef: pageDocRef,
        recapDocRef: recapDocRef,
        selectedDate: selectedDate,
        dateWithPrefix: dateWithPrefix,
        pageCount : pageCount,
      );


    } else {
      // Delete pages within the specified range
      final pagesSnapshot = await pagesRef.get();

      for (var pageDoc in pagesSnapshot.docs) {
        final pageNumber = int.tryParse(pageDoc.id) ?? -1;

        if (pageNumber >= selectedStart && pageNumber <= selectedEnd) {
          final pageDocRef = pagesRef.doc(pageDoc.id);

          await updatepartsAndRecapafterdelete(
            pageDocRef: pageDocRef,
            recapDocRef : recapDocRef,
            selectedDate: selectedDate,
            dateWithPrefix: dateWithPrefix,
            pageCount : pageCount,
          );
        }
      }

      showToast("تم حذف حفظ الصفحات بنجاح");
    }
  } catch (e) {
    showToast("Error while deleting pages: $e");
  }
}



  Map<String, dynamic> getCompletedPercentage(
  int total, 
  Map<String, dynamic> studentParts, 
  String sourat, 
  String juz
) {
  //String? lastData;
  //String? pagenumber;
  int toAya = 0;
  //String? studyHistory; 
  int completeornot = 0;

  // Parcourir les données des parties de l'étudiant
  studentParts.forEach((partID, pageDoc) {
    if (juz == partID) {
      if (pageDoc is Map<String, dynamic>) {
        pageDoc["pages"].forEach((suratname, suratData) {
          if (suratname == sourat) {
            //lastData = suratData["lastData"];
            //pagenumber = suratData["pagenumber"];
            toAya = int.parse(suratData["toAya"].toString());
            //studyHistory = suratData['studyHistory']?.toString();
            completeornot = 1;
          }
        });
      }
    }
  });

  // Calcul du pourcentage d'achèvement
  int current = toAya;
  double percentage = total == 0 ? completeornot.toDouble() : (current / total);

  // Retourner le pourcentage et toAya
  return {
    "percentage": percentage,
    "toAya": toAya,
  };
}


// End Modify parts 1-> 30 






  //// Start Modify amma / tabarak 
  
  void _souratshowdialog(
    BuildContext context,
    String surahName,
    bool isCompleted,
    int fromAyah,
    int toAyah,
    String surahAYAT,
    String selectedType,
    String selectedDate,
    DateTime initialDate,
   String part,
   double ammaoffset,
   double tabarakoffset,
   String pagenumber,
  ){
    DateTime initialDate = DateTime.now();
    String selectedDate = "${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}";
  
    String selectedType = "AddNew";

    // Show the popup dialog
  showDialog(
  context: context,
  builder: (BuildContext context) {
    return StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          title: Text('تعديل سورة $surahName'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                CheckboxListTile(
                  title: Text('مكتمل'),
                  value: isCompleted,
                  onChanged: (bool? value) {
                    // If selectedType is Revision or Delete, prevent changing checkbox
                    if (selectedType == "AddRevision") {
                      return; // Don't allow checkbox change
                    }
                    setState(() {
                      isCompleted = value ?? false;
                      if (isCompleted) {
                        fromAyah = 1;
                        toAyah = int.parse(surahAYAT);
                      } else {
                        fromAyah = 1;
                        toAyah = int.parse(surahAYAT);
                      }
                    });
                  },
                ),
                if (int.parse(surahAYAT) != 0 && !isCompleted)
                  Row(
                    children: [
                      Text('من الآية', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 10),
                      DropdownButton<int>(
                        value: fromAyah,
                        items: List.generate(
                          int.parse(surahAYAT),
                          (index) => DropdownMenuItem(
                            value: index + 1,
                            child: Text('${index + 1}'),
                          ),
                        ),
                        onChanged: (value) {
                          setState(() {
                            fromAyah = value ?? 1;
                          });
                        },
                      ),
                      const SizedBox(width: 10),
                      Text('إلى الآية', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 10),
                      DropdownButton<int>(
                        value: toAyah,
                        items: List.generate(
                          int.parse(surahAYAT),
                          (index) => DropdownMenuItem(
                            value: index + 1,
                            child: Text('${index + 1}'),
                          ),
                        ),
                        onChanged: (value) {
                          setState(() {
                            toAyah = value ?? 1;
                          });
                        },
                      ),
                    ],
                  ),
                const SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Row(
                            children: [
                              Radio<String>(
                                value: "AddNew",
                                groupValue: selectedType,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedType = value!;
                                    isCompleted = true;
                                  });
                                },
                              ),
                              Text('حفظ جديد'),
                            ],
                          ),
                          Row(
                            children: [
                              Radio<String>(
                                value: "AddRevision",
                                groupValue: selectedType,
                                onChanged: (String? value) {
                                  setState(() {
                                    isCompleted = true;
                                    selectedType = value!;
                                  });
                                },
                              ),
                              Text('مراجعة'),
                            ],
                          ),

             
                        ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      selectedDate,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () async {
                        DateTime? pickedDate = await showDatePicker(
                          context: context,
                          initialDate: initialDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (pickedDate != null) {
                          setState(() {
                            selectedDate =
                                "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                          });
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blueAccent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.3),
                              spreadRadius: 1,
                              blurRadius: 5,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        padding: EdgeInsets.all(5),
                        child: Icon(
                          Icons.calendar_month,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('إلغاء'),
            ),
            TextButton(
              onPressed: () {
                _submitModifyAMMATABARAK(
                  context,
                  globalcurrentuserbranch,
                  widget.student.studentInfo["sectionName"],
                  widget.student.studentInfo["studentID"],
                  part,
                  surahName,
                  int.parse(surahAYAT),
                  selectedDate,
                  pagenumber,
                  selectedType,
                  fromAyah,
                  toAyah,
                  isCompleted,
                  ammaoffset,
                  tabarakoffset,
                  selectedDate,
                );
              },
              child: Text('إرسال'),
            ),
          ],
        );
      },
    );
  },
);

  }
  
  Future<void> _submitModifyAMMATABARAK( BuildContext context, String branch, String section, String studentid,
   String partid, String suratName, int surahAYAT, String date, String pagenumber, String selectedType,
   int fromAya, int toAya, bool isComplete, double ammaoffset, double tabarakoffset, String selectedDate
    ) async {
      // Check connectivity
      ConnectivityResult connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        showToast("No internet connection");
        return;
      }

      // test for revision, if already exists .
      if (selectedType == "AddRevision") {
        Map<String, dynamic> pages = (student.studentParts[partid] as Map<String, dynamic>)['pages'];
          String selectedPageID = suratName;
          if (!pages.containsKey(selectedPageID)) {
            showToast("الصفحة المختارة غير موجودة.");
            return;
          }
        
      }


    showLoadingDialog(context);
  try {
    if (selectedType == "AddNew" || selectedType == "AddRevision") {
    await _writePartsAMMATABARAK(
          selectedType: selectedType,
          branch: globalcurrentuserbranch,
          section: section,
          studentId: studentid,
          partId: partid,
          suratName: suratName,
          toAya: toAya,
          selectedDate: selectedDate,
          pageNumber: pagenumber,
          isComplete: isComplete,
          surahAyat: surahAYAT,
        ); 
    }

    await _reloadAfterGradeEdit(
      context,
      section: section,
      teacherName: widget.student.studentInfo['teacherName']?.toString() ?? '',
    );
  }
catch (e) {
    hideLoadingDialog(context);
    showToast("خطأ: $e");
  }
}
  
  Future<void> _writePartsAMMATABARAK({
  required String selectedType, // "AddNew" or "AddRevision"
  required String branch,
  required String section,
  required String studentId,
  required String partId,
  required String suratName,
  required int toAya,
  required String selectedDate,
  required String pageNumber,
  required bool isComplete,
  required int surahAyat,
}) async {
  final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;
    final partsPath = 'branches/$branch/sections/$section/students/$studentId/parts/$partId';
    final pagesPath = '$partsPath/pages/$suratName';
    final partsRef = firestore1.doc(partsPath);
    final pagesRef = firestore1.doc(pagesPath);
    final partsDocSnapshot = await partsRef.get();
    final pagesDocSnapshot = await pagesRef.get();
    final recapDocRef = firestore1
        .collection("branches").doc(branch).collection("sections").doc(section)
        .collection("students").doc(studentId).collection("recap")
        .doc(selectedDate.split('-')[0]);
         //showToast("${pagesDocSnapshot.get('toAya').runtimeType}");

   int previousToAya = 0;
    if (pagesDocSnapshot.exists) {
      var toAyaValue = pagesDocSnapshot.get('toAya');
      previousToAya = (toAyaValue is String) ? int.parse(toAyaValue) : toAyaValue;
    }
     await firestore1.runTransaction((transaction) async {
      // Create "parts" document if it doesn't exist
      if (!partsDocSnapshot.exists) {

        transaction.set(partsRef, {'createdAt': DateTime.now().toString()});
      }
      });

          // If the document does not exist, create it
      String dateWithPrefix = selectedType == "AddNew"
          ? "N-$selectedDate"
          : "R-$selectedDate";    

    if (!pagesDocSnapshot.exists) {
      await pagesRef.set({
        "lastData": selectedDate.toString(),
        "studyHistory": firestore.FieldValue.arrayUnion([dateWithPrefix]),
        'toAya': toAya.toString(),
        'pagenumber': pageNumber.toString(),
      });


      // Update the recap for one page
      if(isComplete || (toAya == surahAyat)){
        await _updaterecapADD(
          selectedDate: selectedDate,
          dateWithPrefix: dateWithPrefix,
          pageCount: double.parse(pageNumber),
          recapDocRef: recapDocRef,
        );
      }

    }
    else {
        // Check if the same page and date already exist
        final pageData = pagesDocSnapshot.data() as Map<String, dynamic>;
        final studyHistory = pageData["studyHistory"] as List<dynamic>? ?? [];
        if ((!studyHistory.contains(dateWithPrefix) &&
              !studyHistory.any((entry) => entry.startsWith('N'))) ||
            (selectedType == "AddRevision" && !studyHistory.contains(dateWithPrefix)) || 
            (previousToAya < surahAyat)) {

          // Vérifier si `previousToAya < surahAyat` pour supprimer les éléments commençant par 'N'
          if (previousToAya < surahAyat) {
            // Filtrer les éléments qui commencent par 'N'
            final updatedStudyHistory = studyHistory.where((entry) => !entry.startsWith('N')).toList();
            
            // Mettre à jour `studyHistory` sans les éléments supprimés
            await pagesRef.update({
              "studyHistory": updatedStudyHistory,
            });
          }

          // Mettre à jour le document et le récapitulatif si nécessaire
          await pagesRef.update({
            "lastData": selectedDate,
            "studyHistory": firestore.FieldValue.arrayUnion([dateWithPrefix]),
            'toAya': toAya,
          });

          // Mettre à jour le récapitulatif pour une page
          if (toAya == surahAyat) {
            await _updaterecapADD(
                selectedDate: selectedDate,
                dateWithPrefix: dateWithPrefix,
                pageCount: double.parse(pageNumber),
                recapDocRef: recapDocRef,
              );
          }
 
        }

          else {
                showToast("الصفحة موجودة بالفعل");
            }
      }
}

  Future<void> addAmmaTabarakRecap( firestore.DocumentReference recapDocRef, String path, String part, String suratName, 
                                      bool iscomplete, int ayatcount, int previousscore, 
                                      int newscore, double equivalentPages,
                                      String selectedDate, String selectedType) async {
          if(iscomplete || newscore == ayatcount){ // only if terminated the surat : we add recap
              String month = selectedDate.split('-')[1]; // Month as string
              String norr = selectedType == "AddNew" ? "N" : "R";
              String lastrecap = "";
              String newrecap ="";
                // Get the recap document snapshot
              firestore.DocumentSnapshot recapSnapshot = await recapDocRef.get();

            if (!recapSnapshot.exists) {
              // If the recap document for the year doesn't exist, create it with initial data
              await recapDocRef.set({
                month: "$norr-$equivalentPages", // Use the month as the key and the prefixed value
              });

            } else {
              // If the recap document exists, read its data
              Map<String, dynamic> data = recapSnapshot.data() as Map<String, dynamic>;

              // Check if the month key exists in the data
              if (!data.containsKey(month)) {
                await recapDocRef.update({
                  month: "$norr-$equivalentPages", 
                });
              } else {
                lastrecap = "${data[month]}";
                if (lastrecap.isEmpty || lastrecap == "null") {
                  await recapDocRef.update({
                          month: "$norr-$equivalentPages", 
                        });       
                 }
                else {
                    newrecap =updateRecapstringOneMonthAMMATABARAK(lastrecap, equivalentPages, newscore, norr, selectedType == "Delete" );
                    await recapDocRef.update({
                      month: newrecap, // Add the new month with the value
                    });

                }
          
              }
            }
        }  

}
  String updateRecapstringOneMonthAMMATABARAK(
    String lastrecap,
    double equivalentPages,
    int newscore,
    String norr,
    bool remove,
) {
  // Split the recap string into its components
  List<String> recapParts = lastrecap
      .split(",") // Split by ", "
      .where((part) => part.isNotEmpty) // Remove empty parts
      .toList();

  // Create a new list to store the updated recap
  List<String> updatedRecap = [];
  bool foundNorr = false; // To track if norr part exists

  // Iterate through each part of the recap
  for (String part in recapParts) {
    // Split each part into its prefix and number (e.g., "N-2" -> ["N", "2"])
    List<String> partComponents = part.split("-");
    if (partComponents.length != 2) continue; // Skip invalid parts
    String prefix = partComponents[0]; // "N", "R", "A", "P", etc.
    double value = double.tryParse(partComponents[1]) ?? 0.0;
    // Only modify "N" or "R" parts
    if ((prefix == "N" || prefix == "R") && prefix == norr) {
      foundNorr = true; // Mark that norr was found
      if (remove) {
        value -= equivalentPages; // Subtract equivalent pages
        if (value < 0) {
          value = 0; // If value becomes negative, set it to 0
        }
      } else {
        value += equivalentPages; // Add equivalent pages
      }
        updatedRecap.add("$prefix-$value"); // Add the updated value
    } 
    // If it's "A", "P" or any other part, keep it unchanged
    else {
      updatedRecap.add(part); // Keep "A", "P" or any other part unchanged
    }
  }
  // If norr was not found and remove is false, add it with an initial value
  if (!foundNorr && !remove) {
    updatedRecap.add("$norr-$equivalentPages");
  }
  // Join the updated parts back into a single string
  return updatedRecap.join(",");

}






  // all amma tabarak
  void allsouratshowdialog(
    BuildContext context,
    String selectedType,
    String selectedDate,
    DateTime initialDate,
    String part,
  ){
    // Show the popup dialog
        DateTime initialDate = DateTime.now();
    String selectedDate = "${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}";
  
    String selectedType = "AddNew";
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('تعديل كامل جزء ${part == "AMMA" ? "عم" : "تبارك"}'),
              content: SingleChildScrollView(
                child: Column(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                              Row(
                                children: [
                                  Radio<String>(
                                    value: "AddNew",
                                    groupValue: selectedType,
                                    onChanged: (String? value) {
                                      setState(() {
                                        selectedType = value!;
                                      });
                                    },
                                  ),
                                  Text('حفظ جديد'),
                                ],
                              ),
                              Row(
                                children: [
                                  Radio<String>(
                                    value: "AddRevision",
                                    groupValue: selectedType,
                                    onChanged: (String? value) {
                                      setState(() {
                                        selectedType = value!;
                                      });
                                    },
                                  ),
                                  Text('مراجعة'),
                                ],
                              ),
                          
                            ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          selectedDate,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: () async {
                            DateTime? pickedDate = await showDatePicker(
                              context: context,
                              initialDate: initialDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (pickedDate != null) {
                              setState(() {
                                selectedDate = "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                              });
                            }
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.blueAccent,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.3),
                                  spreadRadius: 1,
                                  blurRadius: 5,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            padding: EdgeInsets.all(5),
                            child: Icon(
                              Icons.calendar_month,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text('إلغاء'),
                ),
                TextButton(
                  onPressed: () {

                    submitALLSurahData(
                      context,
                      globalcurrentuserbranch,
                      widget.student.studentInfo["sectionName"],
                      widget.student.studentInfo["studentID"],
                      part,
                      selectedDate,
                      selectedType,
                    );
                  },
                  child: Text('إرسال'),
                ),
              ],
            );
          },
        );
      },
    );
                                                      

  }
 
  Future<void> submitALLSurahData(
  BuildContext context,
  String branch,
  String section,
  String studentid,
  String partid,
  String date,
  String selectedType,
) async {
  // Affiche une boîte de dialogue de confirmation
  bool? confirm = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(
          'تأكيد',
          style: TextStyle(
            fontSize: 20, // Taille plus grande pour le titre
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'هل تريد فعلاً إضافة كامل الجزء؟ ',
          style: TextStyle(
            fontSize: 18, // Taille plus grande pour le contenu
          ),
          textAlign: TextAlign.right, // Alignement à droite pour l'arabe
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(false); // L'utilisateur refuse
            },
            child: Text(
              'إلغاء',
              style: TextStyle(
                fontSize: 16,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(true); // L'utilisateur confirme
            },
            child: Text(
              'تأكيد',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold, // Texte en gras
                color: Colors.red, // Texte en rouge
              ),
            ),
          ),
        ],
      );
    },

      );

  // Si l'utilisateur refuse, on quitte la méthode
  if (confirm != true) {
    return;}


  // for add new all : from sql : if already data : refuse with message. Else : write
  // for add revision : from sql : if not all complete : refuse with message. Else : write
// Define the boolean flags
//bool isPartEmpty = false;
bool isPartFull = false;

// Check based on selected type
if (selectedType == "AddNew") {
            if (student.studentParts[partid] == null || 
                (student.studentParts[partid] as Map<String, dynamic>)['pages'] == null || 
                (student.studentParts[partid] as Map<String, dynamic>)['pages'].isEmpty) {
              //isPartEmpty = true;
            } else {
              //isPartEmpty = false;
              showToast("لإدخال الجزء بالكامل، يجب ألا يكون قد تم حفظه مسبقًا");
              Navigator.pop(context); // Close the loading dialog
              return;
            }
          } 

else if (selectedType == "AddRevision") {
            if (student.studentParts[partid] == null || 
                (student.studentParts[partid] as Map<String, dynamic>)['pages'] == null) {
              //isPartEmpty = true;
      } else {
              Map<String, int> requiredPages = {
                  "AMMA": 37,
                  "TABARAK": 11,
              };
              Map<String, dynamic> pages = (student.studentParts[partid] as Map<String, dynamic>)['pages'];
              int requiredSurahCount = requiredPages[partid] ?? 0;
              int currentSurahCount = pages.length;
              if (currentSurahCount == requiredSurahCount) {
                isPartFull = true;
              } else {
                isPartFull =false;
              }
      }
              if (!isPartFull) {
              showToast("لإدخال مراجعة الجزء، يجب أن يكون قد تم حفظه مسبقًا");
              Navigator.pop(context); // Close the loading dialog
              return;
            }
    }

  // Vérifie la connectivité
  ConnectivityResult connectivityResult = await Connectivity().checkConnectivity();
  if (connectivityResult == ConnectivityResult.none) {
    showToast("No internet connection");
    return;
  }

  showLoadingDialog(context);

  try {
    //showToast("proceed : Full = $isPartFull // Empty = $isPartEmpty");
    
      await _writePartsAMMATABARAKALL(
        context,
        partid,
        branch,
        section,
        studentid,
        selectedType,
        date,
      );
      

    await _reloadAfterGradeEdit(
      context,
      section: section,
      teacherName: widget.student.studentInfo['teacherName']?.toString() ?? '',
    );
  } catch (e) {
    hideLoadingDialog(context);
    showToast("Error: $e");
  }


}
    
  Future<void> _writePartsAMMATABARAKALL(
  BuildContext context, String partid, String branch, String section,
  String studentid, String selectedType, String date,
) async {
  try {
    final firestoreInstance = firestore.FirebaseFirestore.instance;
    List<String> selectedItems = partid == "AMMA" ? AMMAItem().items : TABARAKItem().items;

    for (String item in selectedItems) {
      List<String> parts = item.split('-');
      String suratName = parts[0];
      String pagecount = parts[2];
      int toAya = int.parse(parts[1]);

      final partsPath = 'branches/$branch/sections/$section/students/$studentid/parts/$partid';
      final pagesPath = '$partsPath/pages/$suratName';
      final partsRef = firestoreInstance.doc(partsPath);
      final pagesRef = firestoreInstance.doc(pagesPath);

      await firestoreInstance.runTransaction((transaction) async {
        final partsDocSnapshot = await partsRef.get();
        final pagesDocSnapshot = await pagesRef.get();

        // Create "parts" document if it doesn't exist
        if (!partsDocSnapshot.exists) {
          transaction.set(partsRef, {'createdAt': DateTime.now.toString()});
        }

        // Create or update "pages" document
        if (!pagesDocSnapshot.exists) {
          transaction.set(pagesRef, {'lastData': null, 'toAya': 0, 'pagenumber': null});
        }

        String dateWithPrefix = selectedType == "AddNew" ? "N-$date" : "R-$date";
        transaction.update(pagesRef, {
          'lastData': date,
          'pagenumber': pagecount,
          'toAya': toAya,
          "studyHistory": firestore.FieldValue.arrayUnion([dateWithPrefix]),
        });
      });

      // Add recap
      String path = 'branches/$branch/sections/$section/students/$studentid/recap';
      double equivalentPages = double.parse(pagecount);
      final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;

      firestore.DocumentReference recapDocRef = firestore1
          .collection("branches")
          .doc(branch)
          .collection("sections")
          .doc(section)
          .collection("students")
          .doc(studentid)
          .collection("recap")
          .doc(date.split('-')[0]);
      await addAmmaTabarakRecap(recapDocRef, path, partid, suratName, true, 0, 0, 0, equivalentPages, date, selectedType);
    }
  } catch (e) {
    showToast("Failed to write data to Firestore: $e");
  }
}

  ///  End Modify amma / tabarak 
  /// 
   // LAST update
  Future<void> _initializeLastUpdate() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // Ensure we get the latest value

    String? lastUpdateStr = prefs.getString("lastUpdate");
    lastUpdateTime = lastUpdateStr != null ? DateTime.tryParse(lastUpdateStr) : DateTime.now();

    setState(() {
      lastUpdateString = getTimeDifference(lastUpdateTime!);
    });

    _startTimer();
  }
    void _startTimer() {
    updateTimer?.cancel(); // Stop any existing timer

    updateTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (!mounted || lastUpdateTime == null) {
        timer.cancel();
        return;
      }

      setState(() {
        lastUpdateString = getTimeDifference(lastUpdateTime!);
      });
    });
  }

  
  Future<void> _refreshAndRestartTimer() async {

    SharedPreferences prefs = await SharedPreferences.getInstance();
    lastUpdateTime = DateTime.now(); // Reset last update to NOW
    String newTimestamp = lastUpdateTime!.toIso8601String();

    // Save the new timestamp in SharedPreferences
    await prefs.setString("lastUpdate", newTimestamp);
    await prefs.reload(); // Ensure it's stored correctly

    setState(() {
      lastUpdateString = "الآن"; // Reset UI immediately
    });

    _startTimer(); // Restart the timer from 0
  }
}
