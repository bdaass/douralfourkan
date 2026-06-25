import 'package:flutter/material.dart';
// import 'package:flutter/foundation.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'student_main.dart';
import 'teacher_main.dart';
import '../widget/student_card.dart';
import 'student_grade.dart';
import 'student_homeworks.dart';
import 'student_attendance.dart';
import 'modify_password.dart';
import '../widget/student_topmenu.dart';

class AttendancePage extends StatefulWidget {
  final String studentName;
  final Student student;
 
  AttendancePage({
    required this.studentName,
    required this.student,
  });

  @override
  _AttendancePageState createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late Student student;
  late ScrollController _attendancescrollcontroller;
  int _selectedIndex = 2;

  @override
  void initState() {
    super.initState();
    student = widget.student; // Initialize student from the widget  
    _attendancescrollcontroller = ScrollController(); 
        WidgetsBinding.instance.addPostFrameCallback((_) {
          //_calculateStudentCardHeight();
        });
  }

  @override
  void dispose() {
    _attendancescrollcontroller.dispose();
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
            studentName: widget.studentName, 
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
      ?  BottomNavigationBar(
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
              studentName: student.studentInfo['studentName']??"",
                            teacherName: teacherName,
              branch: globalcurrentuserbranch,
              section: section,
              modifyPassword: modifyPassword,
              logout: logout,
              studentID: student.studentInfo["studentID"],
              showBackArrow:  globalcurrentusertype == "student"? false : true, // Set to true to show the back arrow
              showMenu: globalcurrentusertype == "student"? true : false, // Set to false to hide the menu
          ),
          ],
        ),
            
            // student card
            /*
            StudentCard(
                      studentName: student.studentInfo['studentName'],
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
              top: 95,
                child: SizedBox(
                  height: 700, // Default height
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40.0),
                            child: _buildAttendanceTableWidget(), // Use the table widget here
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

// Function to build a table-based attendance list

Widget _buildAttendanceTableWidget() {
  List<Widget> yearSections = [];
  List<String> sortedYears = _getSortedYears();

  sortedYears.forEach((year) {
    // Add a title for the year
    yearSections.add(
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.0),
        child: Text(
          year,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 25,
            color: const Color.fromARGB(255, 9, 150, 138),
          ),
        ),
      ),
    );

    // Build the section for the year
    Map<String, dynamic> monthDayMap = student.studentAttendances[year];
    List<String> sortedMonths = _getSortedMonths(monthDayMap);

    sortedMonths.forEach((month) {
      // Add a title for the month
      yearSections.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.0),
          child: Center( // Centers the container horizontally
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 9, 150, 138), // Light green background
                border: Border.all(
                  color: const Color.fromARGB(0, 126, 83, 83), // Transparent border
                  width: 2.0,
                ),
                borderRadius: BorderRadius.circular(12), // Rounded corners
              ),
              padding: const EdgeInsets.all(2.0),
              alignment: Alignment.center,
              child: Text(
                getMonthNameInArabic(month),
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: const Color.fromARGB(255, 255, 255, 255), // Text color
                ),
              ),
            ),
          ),
        ),
      );

      // Get all days for the month and sort them in descending order
      Map<String, String> daysForMonth = monthDayMap.entries
          .where((entry) => entry.key.split('-')[1] == month)
          .fold({}, (map, entry) {
        map[entry.key.split('-')[0]] = entry.value.toString(); // Map day -> status
        return map;
      });

      // Sort the days in descending order
      List<String> sortedDays = daysForMonth.keys.toList()
        ..sort((a, b) => int.parse(b).compareTo(int.parse(a)));

      // Add days as labels
      List<Widget> dayLabels = sortedDays.map((day) {
        String status = daysForMonth[day]!;
        return Container(
          padding: const EdgeInsets.all(8.0),
          margin: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
          decoration: BoxDecoration(
            color: status == 'true' ? Colors.green[100] : Colors.red[100],
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(
              color: status == 'true' ? Colors.green : Colors.red,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                status == 'true' ? Icons.check_circle : Icons.cancel,
                color: status == 'true' ? Colors.green : Colors.red,
                size: 16,
              ),
              const SizedBox(width: 5),
              Text(
                getDayNameInArabic("$day-$month", year),
                textDirection: TextDirection.rtl,
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
        );
      }).toList();

      // Add the day labels for the month
      yearSections.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: dayLabels,
          ),
        ),
      );
    });

    // Add a divider after the year section
    yearSections.add(
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Divider(
          color: Colors.grey,
          thickness: 1.0,
        ),
      ),
    );
  });

  // Wrap the content in a scrollable widget
  return SingleChildScrollView(
    scrollDirection: Axis.vertical,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: yearSections,
    ),
  );
}












  // Helper function to get sorted years in descending order
  List<String> _getSortedYears() {
    List<String> sortedYears = student.studentAttendances.keys.toList()
      ..sort((a, b) => int.parse(b).compareTo(int.parse(a)));
    return sortedYears;
  }

  // Helper function to get sorted months in descending order
  List<String> _getSortedMonths(Map<String, dynamic> monthDayMap) {
    List<String> sortedMonths = monthDayMap.keys
        .map((monthDay) => monthDay.split('-')[1])
        .toSet()
        .toList()
      ..sort((a, b) => int.parse(b).compareTo(int.parse(a)));
    return sortedMonths;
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
