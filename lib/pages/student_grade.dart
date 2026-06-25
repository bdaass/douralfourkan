// import 'dart:math';

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import '../common_functions.dart';
import '../static_classes.dart';
import 'teacher_main.dart';
import 'modify_password.dart';
import '../widget/student_topmenu.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'student_homeworks.dart';
import 'student_attendance.dart';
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
  int _selectedIndex = 0;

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










  @override
  void initState() {
    super.initState();
    _initializeLastUpdate();
        enableOfflinePersistence();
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
   
          studentHomeworks =studentHomeworks;
          student = Student(
                studentInfo: processedStudentInfo,
                studentParts: processedStudentParts,
                studentAttendances : processedStudentAttendances,
                studentHomeworks : studentHomeworks,
                studentRecap : {},
              );
        });
       

    } catch (e) {
      showToast("خطأ في تحديث البيانات: $e");
    }finally {
      setState(() {
        _isLoading = false; // Hide loading spinner
      });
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
    String studentBirthday = widget.student.studentInfo["birthday"]??"";
    String section = widget.student.studentInfo["sectionName"]??"";
    String ageText ="";
    if (studentBirthday.isNotEmpty) {
        try {
          int age = calculateAge(studentBirthday);
          String yearLabel = (age < 11 || age >= 100) ? "سنوات" : "سنة";
          ageText = "العمر: $age $yearLabel";
        } catch (e) {
          ageText = "Invalid date format";
        }
      }

    String studentGender = widget.student.studentInfo["studentGender"]??"";
    String studentId = widget.student.studentInfo["studentID"]??"";
    String genderIcon = studentGender == "أنثى" ? 'assets/girlicon.png' : 'assets/boyicon.png';    // Extract data


    return  Scaffold(
         // Bottom navigation
         
         bottomNavigationBar: globalcurrentusertype == "student"
      ? 
        BottomNavigationBar(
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
) : null,



      body: WillPopScope(
      onWillPop: () async {
        if(globalcurrentusertype == "student"){
          return await showLogoutConfirmation(student.studentInfo["studentID"]) ?? false;
          /*
          Navigator.push(
            context,
            MaterialPageRoute(
            builder: (context) => StudentPage(
              studentName: widget.studentName, 
              branch: widget.branch,   
            ),
            ),
          );
          */
        }
        if(globalcurrentusertype == "teacher"){
          Navigator.push(
            context,
            MaterialPageRoute(
            builder: (context) => TeacherPage(
              teacherName: teacherName, 
              branch: widget.branch,
              selectedStudent : widget.studentName, // Optional, no default value
            ),
            ),
          );
        }
        return true;
      },

      child:  Scaffold(
      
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
              studentID: student.studentInfo["studentID"]??"",
              showBackArrow:  globalcurrentusertype == "student"? false : true, // Set to true to show the back arrow
              showMenu: globalcurrentusertype == "student"? true : false, // Set to false to hide the menu
            ),
      
          ],
        ),

            // Student Card
          /*
           StudentCard(
              studentName: student.studentInfo['studentName'],
              ageText: ageText.isNotEmpty ? ageText : "",
              section: section.isNotEmpty ? section : "",
              teacherName: teacherName.isNotEmpty ? teacherName : "",
              genderIcon:  genderIcon, // Example image path
              branch:   globalcurrentuserbranch,
            ),
*/

            // page content
    // Update Button with Icon
    if (globalcurrentusertype == "student")
            Positioned(
              left: 0,
              right: 0,
              top:  80,
              child:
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
                          student = Student(
                            studentInfo: studentInformation["studentInfo"] ?? {},
                            studentParts: studentInformation["studentParts"] ?? {},
                            studentAttendances: studentInformation["studentAttendances"] ?? {},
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
        ),


            Positioned(
              left: 0,
              right: 0,
              top:  globalcurrentusertype == "student" ? 120 : 80,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child:

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // switch between levels and history
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 10.0),
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),
                          elevation: 10.0,
                          child: SizedBox(
                            height: 40.0,
                            child: Row(
                              children: [
                                
                                // Right Button
                                Expanded(
                                  child: TextButton(
                                    style: TextButton.styleFrom(
                                      backgroundColor: (ismodeButtonSelected=="right")
                                          ? Color.fromRGBO(2, 104, 199, 1)
                                          : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.only(
                                          topRight: Radius.circular(50),
                                          bottomRight: Radius.circular(50),
                                        ),
                                      ),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        ismodeButtonSelected = "right";
                                      });
                                    },
                                    child: Text(
                                      "مستوى الحفظ",
                                      style: TextStyle(
                                        color: ismodeButtonSelected=="right"
                                            ? Colors.white
                                            : Color.fromRGBO(2, 104, 199, 1),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                 // middle Button
                                Expanded(
                                  child: TextButton(
                                    style: TextButton.styleFrom(
                                      backgroundColor: (ismodeButtonSelected=="middle")
                                          ? Color.fromRGBO(2, 104, 199, 1)
                                          : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.only(
                                          topRight: Radius.circular(0),
                                          bottomRight: Radius.circular(0),
                                        ),
                                      ),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        ismodeButtonSelected = "middle";
                                      });
                                    },
                                    child: Text(
                                      "الجدول الزمني",
                                      style: TextStyle(
                                        color: ismodeButtonSelected=="middle"
                                            ? Colors.white
                                            : Color.fromRGBO(2, 104, 199, 1),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                // Left Button
                                Expanded(
                                  child: TextButton(
                                    style: TextButton.styleFrom(
                                      backgroundColor: (ismodeButtonSelected == "left")
                                          ? Color.fromRGBO(2, 104, 199, 1)
                                          : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(50),
                                          bottomLeft: Radius.circular(50),
                                        ),
                                      ),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        ismodeButtonSelected = "left";
                                      });
                                    },
                                    child: Text(
                                      "سجل الحفظ",
                                      style: TextStyle(
                                        color: (ismodeButtonSelected == "left")
                                            ? Colors.white
                                            : Color.fromRGBO(2, 104, 199, 1),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                          if (ismodeButtonSelected == "right")
                      Column(
                        children: [
                          // Title for the Legend
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5.0), // Padding for the title
                            child: Text(
                              "آخر تعديل منذ :",
                              style: TextStyle(
                                fontSize: 14,
                                color: const Color.fromARGB(255, 8, 7, 7), // Title text color
                              ),
                            ),
                          ),
                          
                          // Legend with colors and descriptions in one row
                          Padding(
                            padding: const EdgeInsets.all(8.0), // Adjust the padding for spacing
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly, // Distribute items evenly across the row
                              children: [
                                // Red box for more than 2 months
                                _buildLegendItem(Colors.red, "أكثر من شهرين"),

                                // Orange box for more than 1 month
                                _buildLegendItem(Colors.orange, "أكثر من شهر"),

                                // Green box for less than 1 month
                                _buildLegendItem(Colors.green, "أقل من شهر"),
                              ],
                            ),
                          ),
                          
                          SizedBox(
                                height: globalcurrentusertype == "student" ? 500 : 600, // Set a fixed height for the scrollable area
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
                            

                                                            // bouton AMMA
                                                          SizedBox(
                                                                                            width: 130, // Set your desired width here
                                                                                            child:
                                                                                            Material(
                                                                                        elevation: 4,
                                                                                        color: Colors.transparent,
                                                                                        shape: RoundedRectangleBorder(
                                                                                          borderRadius: BorderRadius.circular(8),
                                                                                        ),
                                                                                            child: InkWell(
                                                                                                onTap: () {
                                                                                                  setState(() {
                                                                                                    isAMMAVisible = !isAMMAVisible;
                                                                                                  });
                                                                                                },
                                                                                                child: Container(
                                                                                                  padding: const EdgeInsets.all(5),
                                                                                                  decoration: BoxDecoration(
                                                                                                    color: const Color.fromARGB(255, 255, 255, 255),
                                                                                                    borderRadius: BorderRadius.circular(8),
                                                                                                  ),
                                                                                                  child: Row(
                                                                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                                                    children: [
                                                                                                      const Text(
                                                                                                        'جزء عم',
                                                                                                        style: TextStyle(
                                                                                                          color: Color.fromARGB(255, 5, 146, 92),
                                                                                                          fontSize: 18,
                                                                                                          fontWeight: FontWeight.bold,
                                                                                                        ),
                                                                                                      ),
                                                                                                      Icon(
                                                                                                        isAMMAVisible ? Icons.expand_less : Icons.expand_more,
                                                                                                          color: Color.fromARGB(255, 5, 146, 92),
                                                                                                      ),
                                                                                                    ],
                                                                                                  ),
                                                                                                ),
                                                                                              ),
                                                                                            ),
                                                                                            ),
                                                            
                                                            // Souwar amma
                                                            if (isAMMAVisible)
                                                              Container(
                                                                margin: const EdgeInsets.only(top: 3),
                                                                padding: const EdgeInsets.all(5),
                                                                height: 250,

                                                                child: Column(
                                                                  children: [

                                                                  if (globalcurrentusertype == "teacher") 
                                                                    ElevatedButton(
                                                                    onPressed: () {
                                                                      // Create an instance of AMMAItem
                                                                      DateTime initialDate = DateTime.now();
                                                                      String selectedDate = "${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}";
                                                                      String selectedType = "New";
                                                                        // Call the sourat listener function
                                                                        allsouratshowdialog(
                                                                          context,
                                                                          selectedType,
                                                                          selectedDate,
                                                                          initialDate,
                                                                          "AMMA", 
                                                                        );
                                                                      
                                                                    },
                                                                      
                                                                      style: ElevatedButton.styleFrom(
                                                                        backgroundColor: const Color.fromARGB(255, 255, 255, 255), // Background color (white)
                                                                        foregroundColor: const Color.fromARGB(255, 0, 0, 0), // Text color (black)
                                                                        shape: RoundedRectangleBorder(
                                                                          borderRadius: BorderRadius.circular(20), // Rounded corners
                                                                        ),
                                                                        elevation: 5, // Add shadow for a modern look
                                                                        textStyle: TextStyle(
                                                                          fontWeight: FontWeight.bold, // Bold text
                                                                          fontSize: 14, // Font size for better readability
                                                                        ),
                                                                      ),
                                                                      child: Text('الجزء كاملا'),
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
                                                                                GestureDetector(
                                                                                  onTap: () {

                                                                                    if (globalcurrentusertype == "teacher") {

                                                                                    // If teacher: modify
                                                                                    List surah = ammaitems.items[(i * 2 + j)].split('-');
                                                                                    String surahName = surah[0];
                                                                                    String surahtotalAYAT = surah[1];
                                                                                    String pagenumber = surah[2];
                                                                                    bool isCompleted = false; // Track the state of the checkbox
                                                                                    int fromAyah = 1; // Track the first dropdown value
                                                                                    int toAyah = int.parse(surahtotalAYAT); // Track the second dropdown value
                                                                                    DateTime initialDate = DateTime.now();
                                                                                    String selectedDate = "${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}";
                                                                                    String selectedType = "New";
                                                                                    _souratshowdialog (context, surahName, isCompleted, fromAyah, toAyah, surahtotalAYAT, 
                                                                                                    selectedType, selectedDate, initialDate, "AMMA",
                                                                                                    _ammascrollcontroller.offset,
                                                                                                    0.0, pagenumber);
                                                                                
                                                                                    }

                                                                                    },
                                                                                  child: Container(
                                                                                    width: 130, // Set width of the button
                                                                                    margin: const EdgeInsets.all(5),
                                                                                    height: 30,
                                                                                    decoration: BoxDecoration(
                                                                                      borderRadius: BorderRadius.circular(8),
                                                                                      border: Border.all(color: const Color.fromARGB(255, 0, 0, 0)),
                                                                                    ),
                                                                                    child: LayoutBuilder(
                                                                                      builder: (context, constraints) {
                                                                                        // Calculate the available width for the container
                                                                                        double buttonWidth = constraints.maxWidth;

                                                                                        // Example: Completed and remaining portions
                                                                                        List surah = ammaitems.items[(i * 2 + j)].split('-');
                                                                                        String surahAYAT = surah[1];
                                                                                        String surat = surah[0];


                                                                                        Map<String, dynamic> result =   getCompletedPercentage(int.parse(surahAYAT),  widget.student.studentParts, surat, "AMMA");
                                                                                        double completedPercentage = result["percentage"];
                                                                                        int toAya = result["toAya"]; 
                                                                                        double completedWidth = buttonWidth * completedPercentage;
                                                                                        double remainingWidth = buttonWidth - completedWidth;

                                                                                        return Stack(
                                                                                          children: [
                                                                                            // Background layers (green and grey)
                                                                                            Row(
                                                                                              children: [
                                                                                                // Completed portion (green)
                                                                                                if (completedPercentage > 0)
                                                                                                  Container(
                                                                                                    width: completedWidth, // Green portion width based on progress
                                                                                                    height: 35, // Height of the progress bar
                                                                                                    decoration: BoxDecoration(
                                                                                                      color: getColorForLevel( widget.student.studentParts, surat, "AMMA"),
                                                                                                      borderRadius: completedPercentage == 1
                                                                                                          ? BorderRadius.circular(8) // Fully rounded corners if 100% completed
                                                                                                          : const BorderRadius.only(
                                                                                                              topRight: Radius.circular(8),
                                                                                                              bottomRight: Radius.circular(8),
                                                                                                            ),
                                                                                                    ),
                                                                                                  ),
                                                                                                // Remaining portion (grey)
                                                                                                if (completedPercentage < 1)
                                                                                                  Container(
                                                                                                    width: remainingWidth, // Remaining portion width
                                                                                                    height: 35, // Height of the progress bar
                                                                                                    decoration: BoxDecoration(
                                                                                                      color: const Color.fromARGB(255, 228, 228, 228), // Grey color for remaining
                                                                                                      borderRadius: completedPercentage == 0
                                                                                                          ? BorderRadius.circular(8) // Fully rounded corners if 0% completed
                                                                                                          : const BorderRadius.only(
                                                                                                              topLeft: Radius.circular(8),
                                                                                                              bottomLeft: Radius.circular(8),
                                                                                                            ),
                                                                                                    ),
                                                                                                  ),
                                                                                              ],
                                                                                            ),
                                                                                            // Center the text both vertically and horizontally
                                                                                            Center(
                                                                                              child: Text(
                                                                                                "${ammaitems.items[(i * 2 + j)].split('-')[0]} ($toAya / ${int.parse(surahAYAT)})", // Access Surah name
                                                                                                style: const TextStyle(
                                                                                                  fontSize: 14,
                                                                                                  fontWeight: FontWeight.bold,
                                                                                                  color: Color.fromARGB(255, 0, 0, 0), // Black text color for contrast
                                                                                                ),
                                                                                              ),
                                                                                            ),
                                                                                          ],
                                                                                        );
                                                                                      },
                                                                                    ),
                                                                                  ),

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

                                                            // bouton tabarak
                                                            SizedBox(
                                                              width: 130, // Set your desired width here
                                                              child: Material(
                                                                elevation: 4,
                                                                color: Colors.transparent,
                                                                shape: RoundedRectangleBorder(
                                                                  borderRadius: BorderRadius.circular(8),
                                                                ),
                                                                child: InkWell(
                                                                  onTap: () {
                                                                    setState(() {
                                                                      isTABARAKVisible = !isTABARAKVisible;
                                                                    });
                                                                  },
                                                                  child: Container(
                                                                    padding: const EdgeInsets.all(5),
                                                                    decoration: BoxDecoration(
                                                                      color: Colors.white,
                                                                      borderRadius: BorderRadius.circular(8),
                                                                    ),
                                                                    child: Row(
                                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                      children: [
                                                                        const Text(
                                                                          'جزء تبارك',
                                                                          style: TextStyle(
                                                                            color: Color.fromARGB(255, 5, 146, 92),
                                                                            fontSize: 18,
                                                                            fontWeight: FontWeight.bold,
                                                                          ),
                                                                        ),
                                                                        Icon(
                                                                          isTABARAKVisible ? Icons.expand_less : Icons.expand_more,
                                                                          color: Color.fromARGB(255, 5, 146, 92),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                                                              
                                                            // souwar tabarak
                                                            if (isTABARAKVisible)
                                                              Container(
                                                                margin: const EdgeInsets.only(top: 3),
                                                                padding: const EdgeInsets.all(5),
                                                                height: 235,

                                                                child: Column(
                                                                  children: [
                                                                    if (globalcurrentusertype == "teacher") 

                                                                      ElevatedButton(
                                                                        onPressed: () {
                                                                          // Create an instance of AMMAItem
                                                                        DateTime initialDate = DateTime.now();
                                                                        String selectedDate = "${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}";
                                                                        String selectedType = "New";

                                                                      
                                                                          // Call the sourat listener function
                                                                          allsouratshowdialog(
                                                                            context,
                                                                            selectedType,
                                                                            selectedDate,
                                                                            initialDate,
                                                                            "TABARAK", 
                                                                          );
                                                                        },
                                                                        style: ElevatedButton.styleFrom(
                                                                          backgroundColor: const Color.fromARGB(255, 255, 255, 255), // Background color (white)
                                                                          foregroundColor: const Color.fromARGB(255, 0, 0, 0), // Text color (black)
                                                                          shape: RoundedRectangleBorder(
                                                                            borderRadius: BorderRadius.circular(30), // Rounded corners
                                                                          ),
                                                                          elevation: 3, // Add shadow for a modern look
                                                                          textStyle: TextStyle(
                                                                            fontWeight: FontWeight.bold, // Bold text
                                                                            fontSize: 14, // Font size for better readability
                                                                          ),
                                                                        ),
                                                                        child: Text('الجزء كاملا'),
                                                                      ),
                            
                                                                    Expanded( 
                                                                child: SingleChildScrollView(
                                                                  controller: _tabarakscrollcontroller,
                                                                  child: Column(
                                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                                    children: [
                                                                      for (int i = 0; i < 6; i++)
                                                                        Row(
                                                                          mainAxisAlignment: MainAxisAlignment.center, // Center Row content
                                                                          children: [
                                                                            for (int j = 0; j < 2; j++)
                                                                              if ((i * 2 + j) < tabarakitem.items.length)
                                                                                GestureDetector(
                                                                                  onTap: () {
                                                                                    if (globalcurrentusertype == "teacher") {

                                                                                    // If teacher: modify
                                                                                    List surah = tabarakitem.items[(i * 2 + j)].split('-');
                                                                                    String surahName = surah[0];
                                                                                    String surahAYAT = surah[1];
                                                                                    String pagenumber = surah[2];

                                                                                    bool isCompleted = false; // Track the state of the checkbox
                                                                                    int fromAyah = 1; // Track the first dropdown value
                                                                                    int toAyah = int.parse(surahAYAT); // Track the second dropdown value
                                                                                    DateTime initialDate = DateTime.now();
                                                                                    String selectedDate = "${initialDate.year}-${initialDate.month.toString().padLeft(2, '0')}-${initialDate.day.toString().padLeft(2, '0')}";
                                                                                    String selectedType = "New";
                                                                                    _souratshowdialog (context, surahName, isCompleted, fromAyah, toAyah, surahAYAT, selectedType, 
                                                                                                      selectedDate, initialDate, "TABARAK",
                                                                                                      0.0,
                                                                                                      _tabarakscrollcontroller.offset, pagenumber);
                                                                                  }
                                                                                    },
                                                                                  child: Container(
                                                                                    width: 130, // Set width of the button
                                                                                    margin: const EdgeInsets.all(5),
                                                                                    height: 30,
                                                                                    decoration: BoxDecoration(
                                                                                      borderRadius: BorderRadius.circular(8),
                                                                                      border: Border.all(color: const Color.fromARGB(255, 0, 0, 0)),
                                                                                    ),
                                                                                    child: LayoutBuilder(
                                                                                      builder: (context, constraints) {
                                                                                        // Calculate the available width for the container
                                                                                        double buttonWidth = constraints.maxWidth;

                                                                                        // Example: Completed and remaining portions
                                                                                        List surah = tabarakitem.items[(i * 2 + j)].split('-');
                                                                                        String surahAYAT = surah[1];
                                                                                        String surat = surah[0];

                                                                                        Map<String, dynamic> result = getCompletedPercentage(int.parse(surahAYAT),  widget.student.studentParts, surat, "TABARAK");
                                                                                        double completedPercentage = result["percentage"];
                                                                                        int toAya = result["toAya"];
                                                                                  
                                                                                        double completedWidth = buttonWidth * completedPercentage;
                                                                                        double remainingWidth = buttonWidth - completedWidth;

                                                                                        return Stack(
                                                                                          children: [
                                                                                            // Background layers (green and grey)
                                                                                            Row(
                                                                                              children: [
                                                                                                // Completed portion (green)
                                                                                                if (completedPercentage > 0)
                                                                                                  Container(
                                                                                                    width: completedWidth, // Green portion width based on progress
                                                                                                    height: 35, // Height of the progress bar
                                                                                                    decoration: BoxDecoration(
                                                                                                      color: getColorForLevel( widget.student.studentParts, surat, "TABARAK"),
                                                                                                      borderRadius: completedPercentage == 1
                                                                                                          ? BorderRadius.circular(8) // Fully rounded corners if 100% completed
                                                                                                          : const BorderRadius.only(
                                                                                                              topRight: Radius.circular(8),
                                                                                                              bottomRight: Radius.circular(8),
                                                                                                            ),
                                                                                                    ),
                                                                                                  ),
                                                                                                // Remaining portion (grey)
                                                                                                if (completedPercentage < 1)
                                                                                                  Container(
                                                                                                    width: remainingWidth, // Remaining portion width
                                                                                                    height: 35, // Height of the progress bar
                                                                                                    decoration: BoxDecoration(
                                                                                                      color: const Color.fromARGB(255, 228, 228, 228), // Grey color for remaining
                                                                                                      borderRadius: completedPercentage == 0
                                                                                                          ? BorderRadius.circular(8) // Fully rounded corners if 0% completed
                                                                                                          : const BorderRadius.only(
                                                                                                              topLeft: Radius.circular(8),
                                                                                                              bottomLeft: Radius.circular(8),
                                                                                                            ),
                                                                                                    ),
                                                                                                  ),
                                                                                              ],
                                                                                            ),
                                                                                            // Center the text both vertically and horizontally
                                                                                            Center(
                                                                                              child: Text(
                                                                                              "${tabarakitem.items[(i * 2 + j)].split('-')[0]} ($toAya / ${int.parse(surahAYAT)})", // Access Surah name

                                                                                                style: const TextStyle(
                                                                                                  fontSize: 14,
                                                                                                  fontWeight: FontWeight.bold,
                                                                                                  color: Color.fromARGB(255, 0, 0, 0), // Black text color for contrast
                                                                                                ),
                                                                                              ),
                                                                                            ),
                                                                                          ],
                                                                                        );
                                                                                      },
                                                                                    ),
                                                                                  ),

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
                                                          
                                                            // bouton 1-28
                                                            SizedBox(
                                                              width: 130, // Set your desired width here
                                                              child: Material(
                                                                elevation: 4,
                                                                color: Colors.transparent,
                                                                shape: RoundedRectangleBorder(
                                                                  borderRadius: BorderRadius.circular(8),
                                                                ),
                                                                child: InkWell(
                                                                  onTap: () {
                                                                    setState(() {
                                                                      isOTHERPARTSVisible = !isOTHERPARTSVisible;
                                                                    });
                                                                  },
                                                                  child: Container(
                                                                    padding: const EdgeInsets.all(5),
                                                                    decoration: BoxDecoration(
                                                                      color: Colors.white,
                                                                      borderRadius: BorderRadius.circular(8),
                                                                    ),
                                                                    child: Row(
                                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                      children: [
                                                                        const Text(
                                                                          'باقي الأجزاء',
                                                                          style: TextStyle(
                                                                            color: Color.fromARGB(255, 5, 146, 92),
                                                                            fontSize: 18,
                                                                            fontWeight: FontWeight.bold,
                                                                          ),
                                                                        ),
                                                                        Icon(
                                                                          isTABARAKVisible ? Icons.expand_less : Icons.expand_more,
                                                                          color: Color.fromARGB(255, 5, 146, 92),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                            // parts 1-28
                                                            if (isOTHERPARTSVisible)
                                                              Container(
                                                                margin: const EdgeInsets.only(top: 5),
                                                                padding: const EdgeInsets.all(0),
                                                                height: globalcurrentusertype == "student" ? 370 : 450,
                                                                child: SingleChildScrollView(
                                                                  controller: _otherpartscrollcontroller,
                                                                  child: Column(
                                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                                    children: [
                                                                      for (int i = 0; i < 10; i++) // Loop for 10 rows (3 items per row for first 9, and last row with 2 items)
                                                                        Row(
                                                                          mainAxisAlignment: MainAxisAlignment.center, // Center Row content
                                                                          children: [
                                                                            for (int j = 0; j < 3; j++) // Loop for up to 3 columns
                                                                              if ((i * 3 + j) < 28) // Ensure no more than 28 items are shown
                                                                                GestureDetector(
                                                                                  onTap: () {
                                                                                    if (globalcurrentusertype == "teacher") {
                                                                                    String itemName = '${(i * 3 + j + 1)}'; // Name of the item
                                                                                    _pagesOTHERSshowdialog(context, itemName, studentId, widget.branch, widget.student.studentInfo["sectionName"],
                                                                                    widget.student.studentInfo["teacherName"],
                                                                                    widget.studentName, _otherpartscrollcontroller.offset);
                                                                                  }
                                                                                  },
                                                                                  child: Container(
                                                                                    width: 100,
                                                                                    margin: const EdgeInsets.all(5),
                                                                                    padding: const EdgeInsets.all(8),
                                                                                    child: Column(
                                                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                                                      children: [
                                                                                        const SizedBox(height: 8), // Space between progress and label
                                                                                        buildProgressBar((i * 3 + j + 1), widget.student.studentParts),
                                                                                        const SizedBox(height: 5), // Space between progress and label
                                                                                        Text(
                                                                                          'الجزء  ${(i * 3 + j + 1)}', // Label showing the item number
                                                                                          style: const TextStyle(
                                                                                            fontSize: 16,
                                                                                            fontWeight: FontWeight.bold,
                                                                                          ),
                                                                                        ),
                                                                                      ],
                                                                                    ),
                                                                                  ),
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
                          height: globalcurrentusertype == "student" ? 470.0 : 650, // Adjust this height as needed
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: buildStudytimelineDisplay(widget.student.studentParts, globalcurrentuserbranch, section, studentId,  
                                      context, widget.student.studentInfo['teacherName'], widget.student.studentInfo['studentName'], widget.userType), 
                            ),
                          ),
                        ),
                      
                      if (ismodeButtonSelected == "left")
                        Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              buildLegendItem( const Color.fromARGB(255, 28, 12, 172), 'جديد'), // "New"
                              SizedBox(width: 10),
                              buildLegendItem(const Color.fromARGB(255, 57, 207, 132), 'مراجعة'), // "Revision"
                            ],
                          ),
                      if (ismodeButtonSelected == "left")

                        SizedBox(
                          height: globalcurrentusertype == "student"? 550.0 : 650, // Adjust this height as needed
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              
                              child: buildStudyHistoryDisplay(widget.student.studentParts), 
                            ),
                          ),
                        ),
                      
    
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),         
      ),  
    ),
    );
  }

// Helper widget to build each legend item
Widget _buildLegendItem(Color color, String text) {
  return Row(
    children: [
      Container(
        width: 10,
        height: 10,
        color: color,
      ),
      const SizedBox(width: 8),
      Text(
        text,
        style: TextStyle(
          fontSize: 14, // Compact text size
          color: color,
        ),
      ),
    ],
  );
}
// Start Modify parts 1-> 30 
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
      return;
    }
  } else {
    for (int page = selectedStart; page <= selectedEnd; page++) {
      String selectedPageID = page.toString();
      if (!pages.containsKey(selectedPageID)) {
        showToast("الصفحة $selectedPageID غير موجودة.");
        Navigator.of(context).pop(); // Dismiss loading dialog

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
    // Refresh database
    await refreshAndNavigate(
      context,
      section,
      teacherName,
      studentName,
      branch,
      globalcurrentusertype,
      "right",
    );
  
  } catch (e) {
    Navigator.of(context).pop(); // Dismiss loading dialog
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

      // refresh page
     Map<String, dynamic> studentData = await downloadStudentDatabase(
                        section: section, studentName: widget.studentName,
                      );
                      
      Student student = Student.fromMap({
                        'studentInfo': studentData['studentInfo'],
                        'studentParts': studentData['studentParts'],
                      });
      Navigator.pop(context);
      Navigator.pop(context);    
      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => GradesPage(
                            studentName: widget.studentName,  // Pass student name from studentInfo
                            branch: branch,
                            student: student,  // Pass the entire Student object here
                            userType: globalcurrentusertype,
                            isammavisible: isAMMAVisible,
                            ammascrollposition: ammaoffset,
                            istabarakvisible: isTABARAKVisible,
                            tabarakscrollposition: tabarakoffset,
                            isotherpartsvisible: isOTHERPARTSVisible,
                          ),
                        ),
                      );
            
  }
catch (e) {
    Navigator.of(context).pop(); // Dismiss loading dialog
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
      
    

    // Rafraîchir la page
    Map<String, dynamic> studentData = await downloadStudentDatabase(
      section: section,
      studentName: widget.studentName,
    );
    

    Student student = Student.fromMap({
      'studentInfo': studentData['studentInfo'],
      'studentParts': studentData['studentParts'],
    });
    Navigator.pop(context); // Fermer le dialogue de chargement
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GradesPage(
          studentName: widget.studentName,
          branch: branch,
          student: student,
          userType: globalcurrentusertype,
          isammavisible: isAMMAVisible,
          istabarakvisible: isTABARAKVisible,
          isotherpartsvisible: isOTHERPARTSVisible,
        ),
      ),
    );
  } catch (e) {
    showToast("Error: $e");
    Navigator.pop(context); // Fermer le dialogue de chargement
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
  
// bottom bar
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
            student: student,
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
            student: student,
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
            student: student,
          ),
        ),
      );
      break;
    case 3:
      showToast("🚧 صفحة الرسائل قيد التطوير");
      break;
  }
}

}
