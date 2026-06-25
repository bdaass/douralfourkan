import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../SQLITE.dart';
import '../web.dart';
import 'student_grade.dart';
import 'student_homeworks.dart';
import 'student_attendance.dart';
import 'modify_password.dart';
import '../widget/student_topmenu.dart';


class StudentPage extends StatefulWidget {
  final String studentName;
  final String branch;

  const StudentPage({
    super.key,
    required this.studentName,
    required this.branch,
  });

  @override
  StudentPageState createState() => StudentPageState();
}

class StudentPageState extends State<StudentPage> {
  Map<String, dynamic> studentInfo = {};
  Map<String, dynamic> studentParts = {}; 
  Map<String, dynamic> studentHomeworks = {}; 
  Map<String, dynamic> studentAttendances = {}; 
  bool _isLoading = false; // To track loading sta

  DateTime? lastUpdateTime;
  Timer? updateTimer;
  String lastUpdateString = "...";
  int _selectedIndex = 0;


  late Student _student  = Student(
              studentInfo: studentInfo,
              studentParts: studentParts,
              studentAttendances : studentAttendances,
              studentHomeworks : {},
              studentRecap : {},

            );

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "student";
    globalcurrentuserbranch = widget.branch;
    globalcurrentusername = widget.studentName;
    _initializeLastUpdate();
    enableOfflinePersistence();
    _initializeStudentData();
    }


  @override
  void dispose() {  
    updateTimer?.cancel(); // Stop the timer when the screen is destroyed
    super.dispose();  
  }


  Future<void> _initializeStudentData() async {
    try {
       Map<String, dynamic>? studentInformation = {};

       if (!kIsWeb){
            studentInformation = await _getStudentDataFromLocalDatabase(widget.studentName);
       }
      // no old data, fetch new
      if (studentInformation == null || studentInformation.isEmpty) {

        setState(() {
          _isLoading = true; // Show loading spinner
        });
        
        String? studentSection = await getSection(
          username: widget.studentName,
        );
        if (studentSection != null) {
          studentInformation = await downloadStudentDatabase(
            section: studentSection,
            studentName: widget.studentName,
          );
           _refreshAndRestartTimer(); // last update text
          // fetch online for homeworks
          studentHomeworks = await fetchAndSaveHomeworks(
              studentid: studentInformation['studentInfo']['studentID'],
              studentname: studentInformation['studentInfo']['studentName'],
              sectionName: studentInformation['studentInfo']['sectionName'],
            );

          if (studentInformation.isEmpty) {
              showToast("حدث خطأ");
            return;

          }
        } else {
          showToast("حدث خطأ");
          return;
        }
      }
 

      // Update state with retrieved data (old or fetched)
      final processedStudentInfo = studentInformation['studentInfo'] ?? {};
      final processedStudentParts = studentInformation['studentParts'] ?? {};
      final processedStudentAttendances = studentInformation['studentAttendances'] ?? {};
     
      // Update Homework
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

        setState(() {
          studentInfo = processedStudentInfo;
          studentParts = processedStudentParts;
          studentHomeworks = studentHomeworks;
          studentAttendances = processedStudentAttendances;
          _student = Student(
                studentInfo: studentInfo,
                studentParts: studentParts,
                studentAttendances : studentAttendances,
                studentHomeworks : studentHomeworks,
                studentRecap : {},
              );
        });
         
          Navigator.push(
            context,
            MaterialPageRoute(
            builder: (context) => GradesPage(
            studentName: widget.studentName, // Available in the widget
            branch: widget.branch, // Available in the widget
            student: _student,
            userType: "student", // Pass userType dynamically
            ),
            ),
          );

    } catch (e) {
      showToast("خطأ في تحديث البيانات: $e");
    }finally {
      setState(() {
        _isLoading = false; // Hide loading spinner
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String section = "";
    String ageText =  "";
    String teacherName =  "";
    String studentName =  widget.studentName;
    String studentBirthday = "";
    String studentGender = "ذكر";
    String genderIcon='assets/boyicon.png'; 

    if (_student.studentInfo.isNotEmpty) {
        section = _student.studentInfo['sectionName']?? "Unknown";
        studentName = _student.studentInfo['studentName'] ?? "Unknown";
        studentBirthday = _student.studentInfo['birthday'] ?? "";
        studentGender = _student.studentInfo['studentGender'] ?? "ذكر";
        genderIcon = studentGender == "أنثى" ? 'assets/girlicon.png' : 'assets/boyicon.png';    // Extract data
        genderIcon = studentGender == "أنثى" ? 'assets/girlicon.png' : 'assets/boyicon.png';
        teacherName = _student.studentInfo['teacherName'] ?? "No teacher available";
    }
      // Calculate the student's age if the birthday is available
      if (studentBirthday.isNotEmpty) {
        try {
          int age = calculateAge(studentBirthday);
          String yearLabel = (age < 11 || age >= 100) ? "سنوات" : "سنة";
          ageText = "العمر: $age $yearLabel";
        } catch (e) {
          ageText = "Invalid date format";
        }
      }

    return ResponsiveScaffold(
      body: WillPopScope(
      onWillPop: () async {
        return await showLogoutConfirmation(_student.studentInfo["studentID"]) ?? false;
      },
      child:  Scaffold(
        /*
        // Bottom navigation
        bottomNavigationBar: BottomNavigationBar(
  type: BottomNavigationBarType.fixed,
  currentIndex: _selectedIndex,
  selectedItemColor: Colors.blue,
  unselectedItemColor: Colors.grey,
  onTap: _onItemTapped,
  items: const [
    BottomNavigationBarItem(
      icon: Icon(Icons.menu_book),
      label: 'الحفظ',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.assignment),
      label: 'الواجبات',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.event_available),
      label: 'الحضور',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.message),
      label: 'الرسائل',
    ),
  ],
),
*/
            body: Stack(
              children: [

              // Background Column (Other elements)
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
              studentID: _student.studentInfo["studentID"]??"",
              showBackArrow: false, // Set to true to show the back arrow
              showMenu: true, // Set to false to hide the menu
            ),
          ],
        ),
/*
          StudentCard(
            studentName: studentName.isNotEmpty ? studentName : "",
            ageText: ageText.isNotEmpty ? ageText : "",
            section: section.isNotEmpty ? section : "",
            teacherName: teacherName.isNotEmpty ? teacherName : "",
            genderIcon:  genderIcon, // Example image path
            branch:   widget.branch,
          ),
       *
        // Page content
        Positioned(
          top:  250,
          left: 16,
          right: 16,
          child: Column(
            children: [
              // Update Button with Icon
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  
                  IconButton(
                    icon: Icon(
                      Icons.sync, // A modern and clean "sync" icon
                      size: 40.0, // Icon size adjusted to 40dp
                      color: Colors.blue, // Optional: set a modern color (like blue)
                    ),
                    onPressed: () async {
                      try {
                        // Show loading indicator or toast if needed
                        showLoadingDialog(context);

                        // Fetch the student's section
                        String? studentSection = await getSection(
                          username: widget.studentName,
                        );

                        // Download data from Firestore
                        Map<String, dynamic> studentInformation =
                            await downloadStudentDatabase(
                          section: studentSection.toString(),
                          studentName: widget.studentName,
                        );

                        setState(() {
                          studentInfo = studentInformation["studentInfo"] ?? {};
                          studentParts = studentInformation["studentParts"] ?? {};
                          studentAttendances =
                          studentInformation["studentAttendances"] ?? {};
                          _student = Student(
                            studentInfo: studentInfo,
                            studentParts: studentParts,
                            studentAttendances: studentAttendances,
                            studentHomeworks: {},
                            studentRecap: {},
                          );

                        });

                        // Show success message after data update
                        Navigator.pop(context);
                        _refreshAndRestartTimer();

                        showToast("تم تحديث البيانات");
                      } catch (e) {
                        // Handle errors during the download or saving process
                        showToast("هناك خطأ: $e");
                      }
                    },
                  ),
                  // Last Update Text
                  Padding(
                    padding: const EdgeInsets.only(top: 5.0), // Add top margin to the text
                    child: Text(
                      "آخر تحديث : منذ $lastUpdateString", // Replace this with the dynamic text as needed

                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 15.0,
                        overflow: TextOverflow.ellipsis, // Ellipsis for text overflow
                      ),
                    ),
                  ),
                ],
              ),

              // Cards for Attendance, Grades, and Homework
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    buildCardButton(
                      context,
                      icon: Icon(Icons.event, color: Colors.teal, size: 70),
                      label: "متابعة الحضور",
                      width: 120,
                      height: 150,
                      iconSize: 70,
                      onPressed: () {
                      if (_student.studentInfo['studentName'] != null && _student.studentInfo['studentName'].toString().isNotEmpty &&
                          ageText.isNotEmpty &&
                          section.isNotEmpty &&
                          teacherName.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AttendancePage(
                              studentName: widget.studentName, // Available in the widget
                              student: _student,
                            ),
                          ),
                        );
                    }



                      },
                    ),
                    buildCardButton(
                      context,
                      icon: Image.asset('assets/gradeicon.png'),
                      label: "متابعة الحفظ",
                      width: 120,
                      height: 150,
                      iconSize: 70,
                      onPressed: () {
                      if (_student.studentInfo['studentName'] != null && _student.studentInfo['studentName'].toString().isNotEmpty &&
                          ageText.isNotEmpty &&
                          section.isNotEmpty &&
                          teacherName.isNotEmpty) { 
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => GradesPage(
                              studentName: widget.studentName, // Available in the widget
                              branch: widget.branch, // Available in the widget
                              student: _student,
                              userType: "student", // Pass userType dynamically
                            ),
                          ),
                        );
                      
                      }
                      },
                    ),
                  ],
                ),
              ),
              // Homework Card
              buildCardButton(
                context,
                icon: Icon(Icons.assignment, color: Colors.teal, size: 70),
                label: "الواجبات",
                width: 120,
                height: 150,
                iconSize: 70,
                onPressed: () {
                 if (_student.studentInfo['studentName'] != null && _student.studentInfo['studentName'].toString().isNotEmpty &&
                          ageText.isNotEmpty &&
                          section.isNotEmpty &&
                          teacherName.isNotEmpty ) {

                         Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => HomeworksPage(
                        student: _student,
                        studentHomeworks: studentHomeworks,
                      ),
                    ),
                  );
                          }
                },
              ),
              
              SizedBox(height: 50),
            ],
          ),
        ),
        if (_isLoading)
          Container(
            color: Colors.black.withOpacity(0.5),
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
    );
  }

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

  void _onItemTapped(int index) {
  setState(() {
    _selectedIndex = index;
  });

  switch (index) {
    case 0:
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => GradesPage(
            studentName: widget.studentName,
            branch: widget.branch,
            student: _student,
            userType: "student",
          ),
        ),
      );
      break;
    case 1:
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HomeworksPage(
            student: _student,
            studentHomeworks: studentHomeworks,
          ),
        ),
      );
      break;
    case 2:
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AttendancePage(
            studentName: widget.studentName,
            student: _student,
          ),
        ),
      );
      break;
    case 3:
      showToast("🚧 صفحة الرسائل قيد التطوير");
      break;
  }
}
*/
}


