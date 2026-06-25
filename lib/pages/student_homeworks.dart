import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;
import 'package:flutter/foundation.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'student_main.dart';
import 'teacher_main.dart';
import '../widget/student_card.dart';
import '../widget/student_topmenu.dart';
import 'modify_password.dart';
import 'dart:developer';
import 'student_grade.dart';
import 'student_homeworks.dart';
import 'student_attendance.dart';


class HomeworksPage extends StatefulWidget {
  final Student student;
  final Map<String, dynamic> studentHomeworks;

  const HomeworksPage({
    super.key, // Use super parameter for the key
    required this.student,
    required this.studentHomeworks,
  });

  @override
  HomeworksPageState createState() => HomeworksPageState();
}

class HomeworksPageState extends State<HomeworksPage> {
  late Student student;
  late ScrollController _homeworksscrollcontroller;
  int _selectedIndex = 1;


  @override
  void initState() {
    super.initState();
    student = widget.student; // Initialize student from the widget  
    _homeworksscrollcontroller = ScrollController();
    studentHomeworks =  widget.studentHomeworks;
    student.studentHomeworks = studentHomeworks;
    
  }

  @override
  void dispose() {
    _homeworksscrollcontroller.dispose();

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
    String genderIcon = studentGender == "أنثى" ? 'assets/girlicon.png' : 'assets/boyicon.png';    // Extract data

    return  ResponsiveScaffold(
      body: WillPopScope(
    onWillPop: () async {
      if(globalcurrentusertype == "student"){
                  return await showLogoutConfirmation(student.studentInfo["studentID"]) ?? false;

        /*
        Navigator.push(
          context,
          MaterialPageRoute(
          builder: (context) => StudentPage(
            studentName: student.studentInfo['studentName']?? "Unknown", 
            branch: globalcurrentuserbranch,   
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
            teacherName:  student.studentInfo['teacherName'], 
            branch: globalcurrentuserbranch,   
            isRightButtonSelected : false, // Default value
            selectedStudent : student.studentInfo['studentName'], // Optional, no default value
          ),
          ),
        );
      }
      return true;
    },

      child:  Scaffold(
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

        body: Stack(
          children: [
            // Background Column (Menu)
             Column(
          children: [
            TopMenu(
              usertype :  globalcurrentusertype == "student" ? "طالب" : "أستاذ",
              studentName: student.studentInfo['studentName'],
              teacherName: teacherName,
              branch: globalcurrentuserbranch,
              section: section,
              modifyPassword: modifyPassword,
              logout: logout,
              studentID: student.studentInfo["studentID"],
              showBackArrow:  globalcurrentusertype == "student" ? false : true, // Set to true to show the back arrow
              showMenu: globalcurrentusertype == "student" ? true : false, // Set to false to hide the menu
          ),
          ],
        ),

            // Student Card
            /*
            StudentCard(
              studentName: student.studentInfo['studentName']??"NaN",
              ageText: ageText.isNotEmpty ? ageText : "لا يوحد بيانات",
              section: section.isNotEmpty ? section : "لا يوجد بيانات",
              teacherName: teacherName.isNotEmpty ? teacherName : "لا يوجد بيانات",
              genderIcon:  genderIcon, // Example image path
              branch:   globalcurrentuserbranch,
            ),
           */
           // page content
        Positioned(
  left: 0,
  right: 0,
  top: 90,
  child: SizedBox(
    height: MediaQuery.of(context).size.height - 85, // Définir une hauteur fixe en soustrayant la partie supérieure
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // "Send Homework" Button outside the scrollable area
        if (globalcurrentusertype == 'teacher') 
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0.0),
            child: Center(
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    addHomework(context);
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  textStyle: TextStyle(fontWeight: FontWeight.bold),
                  minimumSize: Size(200, 40),
                ),
                child: const Text(
                  "إرسال ملاحظة/واجب",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),

        const SizedBox(height: 10), // Espacement

        // Liste des devoirs avec une hauteur fixe et défilement
        Container(
          height:  globalcurrentusertype == "student" ? 700 : 650, // Définir la hauteur fixe de la liste
          padding: const EdgeInsets.symmetric(horizontal: 0.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ..._buildHomeworkList(context, student),
              ],
            ),
          ),
        ),
      ],
    ),
  ),
),

         
          ],
        ),         
      ),  
   
    ),
    );
  
  }

List<Widget> _buildHomeworkList(BuildContext context, Student student) {
  List<Widget> homeworkWidgets = [];

  // Convert dates to a sorted list (from most recent to oldest)
  List<String> sortedDates = student.studentHomeworks.keys.toList()
    ..sort((a, b) => DateTime.parse(b).compareTo(DateTime.parse(a)));

  // Iterate through sorted dates
  for (String date in sortedDates) {
    var homeworkData = student.studentHomeworks[date];
    
    if (homeworkData is Map<String, dynamic> && homeworkData['homeworks'] is Map<String, dynamic>) {
      Map<String, dynamic> homeworks = homeworkData['homeworks'];
      List<Widget> homeworkDetailsWidgets = [];

      // Iterate over homeworks
      homeworks.forEach((homeworkID, homeworkDetails) {
        String homeworkText = homeworkDetails['homeworkText'] ?? 'No description';

        Widget homeworkWidget = Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 173, 219, 208),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                homeworkText,
                style: const TextStyle(fontSize: 16),
                textDirection: TextDirection.rtl,
              ),
            ),
          ),
        );

        if (globalcurrentusertype == 'teacher') {
          homeworkWidget = Dismissible(
            key: Key(homeworkID),
            direction: DismissDirection.horizontal,
            onDismissed: (direction) {
              setState(() {
                homeworks.remove(homeworkID);
              });
              showTrashIcon(context, student, "$date-$homeworkID");
            },
            background: Container(
              color: Colors.red,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Icon(Icons.delete, color: Colors.white, size: 30),
                ),
              ),
            ),
            child: homeworkWidget,
          );
        }

        homeworkDetailsWidgets.add(homeworkWidget);
      });

      // Add the card for this date
      homeworkWidgets.add(
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Card(
            margin: const EdgeInsets.only(bottom: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    "${getDayNameInArabic("${date.split('-')[2]}-${date.split('-')[1]}", date.split('-')[0])} - ${date.split('-')[1]} - ${date.split('-')[0]}",
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textDirection: TextDirection.rtl,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: homeworkDetailsWidgets,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  return homeworkWidgets;
}

// trash icon and delete homework
Future<void> showTrashIcon(BuildContext context, Student student, String homeworkID) async {
  final parts = homeworkID.split('-');


  try {
      final realtimedatabase.DatabaseReference databaseReference =  realtimedatabase.FirebaseDatabase.instance.ref();

      String date = "${parts[0]}-${parts[1]}-${parts[2]}"; // The date part
      String key = parts[3]; // The key (index)

      if (parts.length > 4) {
         key = parts[6];
      } 


    // Construct the path for the specific homework entry
    String path = "homeworks/branches/$globalcurrentuserbranch/sections/${student.studentInfo['sectionName']}/students/${student.studentInfo['studentID']}/${student.studentInfo['studentName']}/$date/$key";   

    // Delete the homework entry
    await databaseReference.child(path).remove();


    // Fetch updated homework data        
    final updatedHomeworks = await fetchAndSaveHomeworks(
      studentid: student.studentInfo['studentID'],
      studentname: student.studentInfo['studentName'],
      sectionName: student.studentInfo['sectionName'],
    );

    // Update state and navigate back to the homework page

           Navigator.push(
                  context,
                  MaterialPageRoute(
                  builder: (context) => HomeworksPage(
                    student: student,
                    studentHomeworks: updatedHomeworks,
                  ),
                  ),
                );
      showToast("تم مسح الواجب بنجاح");


    
  } catch (error) {
    // Handle deletion or fetching error
    showToast("Failed to delete homework: $error");
  }
}

// add new homework
Future<void> addHomework(BuildContext context) async {
  final TextEditingController texthomeworkController = TextEditingController();

  // Define a Realtime Database reference
  final realtimedatabase.DatabaseReference _databaseReference =
      realtimedatabase.FirebaseDatabase.instance.ref();

  // Show Dialog to get user input
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text("إرسال واجب/ملاحظة جديدة"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: texthomeworkController,
              decoration: InputDecoration(labelText: "أدخل النص هنا"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              // Get the current date in YYYY-MM-DD format
              String dateOfToday =
                  DateTime.now().toIso8601String().split('T')[0];

              // Construct the path for the homework in Realtime Database
              final path =
                  "homeworks/branches/$globalcurrentuserbranch/sections/${student.studentInfo['sectionName']}/students/${student.studentInfo['studentID']}/${student.studentInfo['studentName']}/$dateOfToday";

              try {
                // Read existing data for the current date
                final realtimedatabase.DataSnapshot snapshot =
                    await _databaseReference.child(path).get();

                Map<dynamic, dynamic> homeworksForDate = {};

                if (snapshot.exists) {
                  final value = snapshot.value;

                  // Convert List<Object> to Map<dynamic, dynamic> if needed
                  if (value is List<Object?>) {
                    for (int i = 0; i < value.length; i++) {
                      if (value[i] != null) {
                        homeworksForDate[i.toString()] = value[i];
                      }
                    }
                  } else if (value is Map<dynamic, dynamic>) {
                    homeworksForDate = value;
                  }
                }

                // Determine the next key
                int nextKey = homeworksForDate.isEmpty
                    ? 0
                    : homeworksForDate.keys
                        .map((key) => int.tryParse(key.toString()) ?? 0)
                        .reduce((a, b) => a > b ? a : b) +
                        1;

                // Add the new homework with the next key
                homeworksForDate[nextKey.toString()] =
                    texthomeworkController.text.toString();

                // Write the updated map back to the database
                await _databaseReference.child(path).set(homeworksForDate);

                showToast("لقد تم إرسال الواجب بنجاج");

              studentHomeworks = await fetchAndSaveHomeworks(
                studentid: student.studentInfo['studentID'],
                studentname: student.studentInfo['studentName'],
                sectionName: student.studentInfo['sectionName'],
              );
              Navigator.pop(context); // Close the dialog

                 Navigator.push(
                  context,
                  MaterialPageRoute(
                  builder: (context) => HomeworksPage(
                    student: student,
                    studentHomeworks: studentHomeworks,
                  ),
                  ),
                );

              } catch (error) {
                showToast("Failed to add homework: $error");
              }
            },
            child: Text("إرسال"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close the dialog
            },
            child: Text("إلغاء"),
          ),
        ],
      );
    },
  );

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
            studentName:student.studentInfo['studentName']??"NaN",
            branch: globalcurrentuserbranch,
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
            studentName:student.studentInfo['studentName']??"NaN",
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
