import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../SQLITE.dart';
import '../web.dart';
import 'student_grade.dart';
import 'student_homeworks.dart';
import 'student_attendance.dart';
import 'teacher_section.dart';
import 'teacher_student_manage.dart';
import 'modify_password.dart';
import '../widget/teacher_topmenu.dart';
import '../widget/teacher_card.dart';
import '../widget/section_card.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'dart:developer';


final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;


class TeacherPage extends StatefulWidget {
  final String teacherName;
  final String branch;
  final bool isRightButtonSelected; // Optional parameter
  final String? selectedStudent; // Optional parameter

  const TeacherPage({
    super.key,
    required this.teacherName,
    required this.branch,
    this.isRightButtonSelected = true, // Default value
    this.selectedStudent, // Optional, no default value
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
    Timer? updateTimer;
    String lastUpdateString = "...";
    


  //late Student _student = Student(studentInfo: studentInfo, studentParts: studentParts, studentHomeworks: studentHomeworks);
  late Teacher _teacher = Teacher(teacherInfo: teacherInfo, studentsNames : studentsNames,studentsList: studentsList);

  Map<String, dynamic> teacherInfo = {};
  String section ="";
  late bool isRightButtonSelected; // Initialize from widget
  String? selectedStudent; // Initialize from widget
  bool _isLoading = false; // To track loading sta


  @override
  void dispose() {
    updateTimer?.cancel(); // Stop the timer when the screen is destroyed

    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "teacher";
    //    _checkAdLimit();

    globalcurrentuserbranch = widget.branch;
    globalcurrentusername = widget.teacherName;
    isRightButtonSelected = widget.isRightButtonSelected;
    selectedStudent = widget.selectedStudent;
    _initializeLastUpdate(); // LASTUPDATE


    enableOfflinePersistence();
    _initializeTeacherData();

  }

  Future<void> _initializeTeacherData() async {
    try {
      // Retrieve student data from local database
      Map<String, dynamic>? teacherInformation = {};
      if (!kIsWeb){
       teacherInformation = await _getTeacherDataFromLocalDatabase(widget.teacherName);
      }

      if (kIsWeb){
        teacherInformation = {};
      }

      if (teacherInformation == null || teacherInformation.isEmpty) {
        setState(() {
          _isLoading = true; // Show loading spinner
        });

        String? studentSection = await getSection(
          username: widget.teacherName,
        );
        section = studentSection?? "";

        if (studentSection != null) {
         
          teacherInformation = await downloadTeacherDatabase(
            section: studentSection,
            teacherName: widget.teacherName,
          );

          if ( teacherInformation.isNotEmpty) {
          } else {
            showToast("No data found in Firestore.");
            return;
          }
        } else {
          showToast("Student section not found.");
          return;
        }
        _refreshAndRestartTimer();

      }

      // Update state with retrieved data
      setState(() {

        teacherInfo = teacherInformation?['teacherInfo'] ?? {};
        studentsNames = List<String>.from(teacherInformation?['studentsNames'] ?? []);
        
        studentsList = List<Student>.from(teacherInformation?['studentsList'] ?? []);

            _teacher = Teacher(
              teacherInfo: teacherInfo,
              studentsNames: studentsNames,
              studentsList: studentsList,
            );
      });
    }  catch (e) {
      showToast("خطأ في تحديث البيانات: $e");
    }finally {
      setState(() {
        _isLoading = false; // Hide loading spinner
      });
    }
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
      lastUpdateString = "Now"; // Reset UI immediately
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
//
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

  @override
  Widget build(BuildContext context) {
    String teacherGender = "ذكر";
    String genderIcon='assets/boyicon.png'; 
    double widgetwidth = 120;
    double widgetheight = 120;  

    if (_teacher.teacherInfo.isNotEmpty) {
        teacherGender = _teacher.teacherInfo['teacherGender'] ?? "ذكر";
        genderIcon = teacherGender == "أنثى" ? 'assets/girlicon.png' : 'assets/boyicon.png';    // Extract data
        section = _teacher.teacherInfo['sectionName']?? section;
    }

    return WillPopScope(
      onWillPop: () async {
        return await showLogoutConfirmation("studentid") ?? false;
      },


      child:   ResponsiveScaffold(
      body: Scaffold(
        
            body: Stack(
              children: [
              // Background Column (Other elements)
             Column(
          children: [
             TopMenuTeacher(
                  usertype: "أستاذ",
                  teacherName: widget.teacherName,
                  section: section,
                  modifyPassword: modifyPassword,
                  logout: logout,
                  teacherID: "studentid", // Replace with actual teacher ID
                  showBackArrow: false, // You can pass true if you want the back arrow visible
                ),
          ],
        ),
             
  
              // Teacher Card
/*
          TeacherCard(
            teacherName:  widget.teacherName,
            branch:  widget.branch,
            section: section,
            genderIcon: genderIcon,
          ),
             
             */
              // page content
                Positioned(
                  left: 0,
                  right: 0,
                top: 80,
                child: SizedBox(
                  height: MediaQuery.of(context).size.height,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      
                  Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                                      // Update Button with Icon
                                      IconButton(
                                        icon: Icon(
                                          Icons.sync, // A modern and clean "sync" icon
                                          size: 40.0, // Icon size adjusted to 40dp
                                          color: Colors.blue, // Optional: set a modern color (like blue)
                                        ),
                                        onPressed: () async {
                                                try {
                                                  showLoadingDialog(context);

                                                  // Show loading indicator or toast if needed
                                                    String? studentSection = await getSection(username: widget.teacherName);
                                                  // Download data from Firestore
                                                  Map<String, dynamic> teacherInformation = await downloadTeacherDatabase(
                                                    section: studentSection.toString(),
                                                    teacherName: widget.teacherName,
                                                  );
                                                  // Use the local or downloaded data
                                                  setState(() {
                                                    teacherInfo = teacherInformation["teacherInfo"] ?? {};

                                                    studentsNames = teacherInformation["studentsNames"] ?? {};

                                                    studentsList = teacherInformation["studentsList"] ?? {};
                                                    
                                                      _teacher = Teacher(
                                                        teacherInfo: teacherInfo,
                                                        studentsNames: studentsNames,
                                                        studentsList: studentsList,
                                                      );
                                                  });
                                                   _refreshAndRestartTimer();
                                                    Navigator.pop(context);

                                                } catch (e) {
                                                  // Handle any errors that might occur during the download or saving process
                                                  showToast("Error: $e");
                                                }
                                              },
                                      ),
                                      // Last Update Text
                                      Padding(
                                        padding: const EdgeInsets.only(top: 10.0), // Add top margin to the text
                                        child: Text(
                                          "آخر تحديث : $lastUpdateString", // Replace this with the dynamic text as needed
                                          style: TextStyle(
                                            color: Colors.black,
                                            fontSize: 15.0,
                                            overflow: TextOverflow.ellipsis, // Ellipsis for text overflow
                                          ),
                                        ),
                                      ),
                                    ],
                    ),


                  SingleChildScrollView(
                      child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20.0),
                            child:    Column(
                                children: [
                                  
                                  // Switch Button
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical : 10),
                                    child: SizedBox(
                                      height: 50.0,
                                      child: Row(
                                        children: [
                                          // Right Button
                                          Expanded(
                                            child: Container(
                                              decoration: BoxDecoration(
                                                border: Border(
                                                  bottom: BorderSide(
                                                    color: isRightButtonSelected
                                                        ? Color.fromRGBO(2, 104, 199, 1) // Active bottom line color
                                                        : Colors.transparent, // Inactive bottom line color
                                                    width: 2, // Thickness of the bottom line
                                                  ),
                                                ),
                                              ),
                                              child: TextButton(
                                                style: TextButton.styleFrom(
                                                  backgroundColor: Colors.transparent, // No background color
                                                  padding: EdgeInsets.zero, // Remove internal padding
                                                ),
                                                onPressed: () {
                                                  setState(() {
                                                    isRightButtonSelected = true;
                                                  });
                                                },
                                                child: Text(
                                                  "متابعة الحلقة",
                                                  style: TextStyle(
                                                    color: isRightButtonSelected
                                                        ? Color.fromRGBO(2, 104, 199, 1) // Active text color
                                                        : Color.fromRGBO(112, 112, 112, 1), // Inactive text color
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Left Button
                                          Expanded(
                                            child: Container(
                                              decoration: BoxDecoration(
                                                border: Border(
                                                  bottom: BorderSide(
                                                    color: !isRightButtonSelected
                                                        ? Color.fromRGBO(2, 104, 199, 1) // Active bottom line color
                                                        : Colors.transparent, // Inactive bottom line color
                                                    width: 2, // Thickness of the bottom line
                                                  ),
                                                ),
                                              ),
                                              child: TextButton(
                                                style: TextButton.styleFrom(
                                                  backgroundColor: Colors.transparent, // Transparent background
                                                  padding: EdgeInsets.zero, // Remove internal padding
                                                ),
                                                onPressed: () {
                                                  setState(() {
                                                    isRightButtonSelected = false;
                                                  });
                                                },
                                                child: Text(
                                                  "متابعة الطالب",
                                                  style: TextStyle(
                                                    color: !isRightButtonSelected
                                                        ? Color.fromRGBO(2, 104, 199, 1) // Active text color
                                                        : Color.fromRGBO(112, 112, 112, 1), // Inactive text color
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Conditionally show either the first row or dropdown + last row
                                  if (isRightButtonSelected)
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        buildCardButton(
                                          context,
                                          icon: Icon(Icons.check_box, color: Colors.teal, size: 50),
                                          label: "تسجيل الحضور",
                                          width: widgetwidth,
                                          height: widgetheight,
                                          iconSize: 50,
                                          onPressed: () {
                                            // Open the dialog
                                            showDialog(
                                              context: context,
                                              builder: (BuildContext context) {
                                                // State for the checkboxes
                                                final List<bool> selectedStudents = List<bool>.filled(studentsNames.length, false);
                                                bool selectAll = false;

                                                // Controller for the date picker
                                                DateTime? selectedDate = DateTime.now();

                                                return StatefulBuilder(
                                                  builder: (context, setState) {
                                                    return AlertDialog(
                                                      title: Text('تسجيل الحضور', textAlign: TextAlign.center),
                                                      content: SingleChildScrollView(
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            // Date Picker
                                                            ListTile(
                                                              leading: Icon(Icons.calendar_today),
                                                              title: Text(
                                                                selectedDate != null
                                                                    ? 'تاريخ: ${selectedDate!.year}-${selectedDate!.month}-${selectedDate!.day}'
                                                                    : 'اختر التاريخ',
                                                              ),
                                                              onTap: () async {
                                                                DateTime? pickedDate = await showDatePicker(
                                                                  context: context,
                                                                  initialDate: selectedDate ?? DateTime.now(),
                                                                  firstDate: DateTime(2000),
                                                                  lastDate: DateTime(2100),
                                                                );
                                                                if (pickedDate != null) {
                                                                  setState(() {
                                                                    selectedDate = pickedDate;
                                                                  });
                                                                }
                                                              },
                                                            ),
                                                            Divider(),
                                                            // Select All Checkbox
                                                            CheckboxListTile(
                                                              title: Text('اختر الكل'),
                                                              value: selectAll,
                                                              onChanged: (bool? value) {
                                                                setState(() {
                                                                  selectAll = value ?? false;
                                                                  for (int i = 0; i < selectedStudents.length; i++) {
                                                                    selectedStudents[i] = selectAll;
                                                                  }
                                                                });
                                                              },
                                                            ),
                                                            Divider(),
                                                            // List of Students with Checkboxes
                                                            ...studentsNames.asMap().entries.map((entry) {
                                                              final int index = entry.key;
                                                              final String studentName = entry.value;

                                                              return CheckboxListTile(
                                                                title: Text(studentName),
                                                                value: selectedStudents[index],
                                                                onChanged: (bool? value) {
                                                                  setState(() {
                                                                    selectedStudents[index] = value ?? false;
                                                                    if (!value!) {
                                                                      selectAll = false;
                                                                    }
                                                                  });
                                                                },
                                                              );
                                                            }).toList(),
                                                          ],
                                                        ),
                                                      ),
                                                      actions: [
                                                        // Cancel Button
                                                        TextButton(
                                                          onPressed: () {
                                                            Navigator.of(context).pop(); // Close the dialog
                                                          },
                                                          child: Text('إلغاء'),
                                                        ),
                                                        // Submit Button
                                                        TextButton(
                                                          onPressed: () {
                                                            // Collect selected students and date
                                                            final List<String> selectedStudentNames = [];
                                                            for (int i = 0; i < selectedStudents.length; i++) {
                                                              if (selectedStudents[i]) {
                                                                selectedStudentNames.add(studentsNames[i]);
                                                              }
                                                            }

                                                            if (selectedStudentNames.isEmpty) {
                                                              // Show error if no students selected
                                                              showToast('يرجى اختيار الطلاب أولاً.');
                                                              return;
                                                            }

                                                            if (selectedDate == null) {
                                                              // Show error if no date selected
                                                              showToast('يرجى اختيار تاريخ.');
                                                              return;
                                                            }

                                                            // Process the attendance data
                                                            processAttendance(_teacher, selectedStudentNames, selectedDate ?? DateTime.now());

                                                            Navigator.of(context).pop(); // Close the dialog
                                                          },
                                                          child: Text('تأكيد'),
                                                        ),
                                                      ],
                                                    );
                                                  },
                                                );
                                              },
                                            );
                                          },

                                        ),
                                        buildCardButton(
                                          context,
                                          icon: Icon(Icons.group, color: Colors.teal, size: 50),
                                          label: "الحلقة",
                                          width: widgetwidth,
                                          height: widgetheight,
                                          iconSize: 50,
                                          onPressed: () {

                                // Navigate to the HomeworksPage with the selected student
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => SectionPage(
                                                teacher: _teacher,
                                              ),
                                            ),
                                          );
                                          },
                                        ),
                                        buildCardButton(
                                          context,
                                          icon: const Icon(Icons.people_alt, color: Color(0xFF009688), size: 50),
                                          label: "إدارة الطلاب",
                                          width: widgetwidth,
                                          height: widgetheight,
                                          iconSize: 50,
                                          onPressed: () {
                                            if (section.isEmpty) {
                                              showToast('تعذر تحديد الحلقة');
                                              return;
                                            }
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => TeacherStudentManagePage(
                                                  teacherName: widget.teacherName,
                                                  branch: widget.branch,
                                                  section: section,
                                                  studentsNames: studentsNames,
                                                  studentsList: studentsList,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    )
                                  else ...[
                                    SizedBox(width: 10), // Spacing 
                                    // Dropdown Button

                                  
                                  SizedBox(
                      width: 200,
                      height: 50,
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: const Color.fromARGB(255, 3, 83, 158), // Border color
                            width: 1.5, // Border width
                          ),
                          borderRadius: BorderRadius.circular(8), // Rounded corners
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: selectedStudent, // The currently selected value
                            items: studentsNames
                                .toSet()
                                .map(
                                  (String studentName) => DropdownMenuItem<String>(
                                    value: studentName,
                                    child: Center( // Center aligns the option text
                                    child: Text(
                                      studentName,
                                      style: const TextStyle(
                                        color: Color.fromARGB(255, 3, 83, 158), // Border color
                                        fontSize: 14,
                                      ),
                                    ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                selectedStudent = newValue; // Update the selected value
                              });
                            },
                          
                            hint: Center (
                    child: Text(
                              'اختر طالبًا',
                              style: TextStyle(
                                color: Color.fromARGB(255, 3, 83, 158), 
                                fontSize: 14,
                              ),
                            ),

                            ) ,
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Color.fromARGB(255, 3, 83, 158), // Border color
                            ),
                          ),
                        ),
                    
                    
                      ),
                    ),
                                  
                                  // Horizontal scroll containing 3 widgets (card buttons)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0), // Padding around the container
                                    child: Center( // Center the Row
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min, // Minimize Row size to fit its children
                                        children: [
                                          buildCardButton(
                                            context,
                                            icon: Icon(Icons.assignment, color: Colors.teal, size: 50),
                                            label: "الواجبات",
                                            width: widgetwidth,
                                            height: widgetheight,
                                            iconSize: 50,
                                            onPressed: () {
                                              if (selectedStudent != null && selectedStudent !=  'اختر طالبًا'){
                                              Student selectedstudent = _teacher.studentsList.firstWhere(
                                                        (student) => student.studentInfo['studentName'] == selectedStudent,
                                                        orElse: () => Student(
                                                          studentInfo: {}, 
                                                          studentParts: {}, 
                                                          studentAttendances: {},
                                                          studentHomeworks :{},
                                                          studentRecap :{},
                                                        ),
                                                      );
                                                  // Check if a valid student is found
                                              if (selectedstudent.studentInfo.isEmpty) {
                                              } else {
                                                // Navigate to the HomeworksPage with the selected student
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => HomeworksPage(
                                                      student: selectedstudent,
                                                      studentHomeworks: selectedstudent.studentHomeworks,
                                                    ),
                                                  ),
                                                );
                                              }   
                                                    }
                                              else {
                                                  showToast("اختر طالبا أولا");
                                                }
                                                },
                                          ),
                                          SizedBox(width: 10), // Spacing between cards
                                          buildCardButton(
                                            context,
                                            icon: Icon(Icons.bookmark, color: Colors.teal, size: 50),
                                            label: "الحفظ",
                                            width: widgetwidth,
                                            height: widgetheight,
                                            iconSize: 50,
                                            onPressed: () {
                                              if (selectedStudent != null && selectedStudent !=  'اختر طالبًا'){
                                    Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => GradesPage(
                                                      studentName: selectedStudent.toString(),
                                                      branch: widget.branch, // Assuming this is available in the widget
                                                      student: studentsList.firstWhere(
                                                        (student) => student.studentInfo['studentName'] == selectedStudent,
                                                        orElse: () => Student(
                                                          studentInfo: {}, 
                                                          studentParts: {}, 
                                                          studentAttendances: {},
                                                          studentHomeworks :{},
                                                          studentRecap :{},

                                                        ),
                                                      ),
                                                      userType: "teacher", // Or "teacher" or whatever userType you are passing
                                                    ),
                                                  ),
                                                );


                                              }else {

                                                              showToast("اختر طالبا أولا");

                                              }
                                            

                                          
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  buildCardButton(
                                                  context,
                                                  icon: Icon(Icons.check_circle_outline, color: Colors.teal, size: 50),
                                                  label: "الحضور",
                                                  width: widgetwidth,
                                                  height: widgetheight,
                                                  iconSize: 50,
                                                  onPressed: () {
                                          if (selectedStudent != null && selectedStudent !=  'اختر طالبًا'){
                                          Student selectedstudent = _teacher.studentsList.firstWhere(
                                                    (student) => student.studentInfo['studentName'] == selectedStudent,
                                                    orElse: () => Student(
                                                      studentInfo: {}, 
                                                      studentParts: {}, 
                                                      studentAttendances: {},
                                                      studentHomeworks :{},
                                                      studentRecap: {},
                                                    ),
                                                  );
                                              // Check if a valid student is found
                                          if (selectedstudent.studentInfo.isEmpty) {
                                          } else {
                                            // Navigate to the Attendance with the selected student
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => AttendancePage(
                                                  studentName: selectedstudent.studentInfo['studentName'] ,
                                                  student: selectedstudent,
                                                ),
                                              ),
                                            );
                                          }   
                                                }
                                          else {
                                              showToast("اختر طالبا أولا");
                                            }
                                                  },
                                                ),                                
                                 
                                  ],
                                

                                   SizedBox(height: 50),
                                ],
                            
                            ),
                


                          ),
                  ),
               
               
                    
                    ],
                  ),
                ),
              ),



              // Loading               
              if (_isLoading)
                      Container(
                        color: Colors.black.withOpacity(0.5), // Semi-transparent background
                        child: Center(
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
              // Update the attendance field for that day (month-day) and merge it if the document already exists
              try {
                await firestore1.doc(path).set({
                  monthDay: isPresent,
                }, firestore.SetOptions(merge: true)); // Merge ensures we don't overwrite other attendance records
              } catch (e) {
                showToast("Failed to update attendance for $studentName: $e");
              }
              // update recap
              firestore.DocumentReference recapDocRef = firestore1
                .collection("branches")
                .doc(globalcurrentuserbranch)
                .collection("sections")
                .doc(sectionName)
                .collection("students")
                .doc(studentID)
                .collection("recap")
                .doc(year);

              updateAttendanceRecap(recapDocRef, date.month, isPresent);
              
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

  // after putting attendance : update local database
  try {
    String? studentSection = await getSection(username: widget.teacherName);
    Map<String, dynamic> studentInformation = await downloadTeacherDatabase(
                                      section: studentSection.toString(),
                                      teacherName: widget.teacherName,
                                    );
    setState(() {
                                      teacherInfo = studentInformation["teacherInfo"] ?? {};

                                      studentsNames = studentInformation["studentsNames"] ?? {};

                                      studentsList = studentInformation["studentsList"] ?? {};

                                        _teacher = Teacher(
                                          teacherInfo: teacherInfo,
                                          studentsNames: studentsNames,
                                          studentsList: studentsList,
                                        );
                                    });
    } catch (e) {
    showToast("Error: $e");
    }
}

}


