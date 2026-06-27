import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'teacher_main.dart';
import '../widget/section_topmenu.dart';
import 'modify_password.dart';
import '../widget/section_card.dart';
import 'dart:developer';


class SectionPage extends StatefulWidget {
  final Teacher teacher;
 
  SectionPage({
    required this.teacher,
  });

  @override
  _SectionPageState createState() => _SectionPageState();
}

class _SectionPageState extends State<SectionPage> {
  late Teacher teacher;
  String selectedMonth = "كل الأشهر";
  String selectedYear =  "كل السنوات";
  late final List<String> months;
  late final List<String> years;
  List<TableRow>  tableRows = [
  TableRow(
    children: List.generate(6, (_) => const SizedBox.shrink()),
  ),
];




  @override
  void initState() {
    super.initState();
    teacher = widget.teacher; // Initialize student from the widget  
    int currentYear = DateTime.now().year;
    years = ["كل السنوات", (currentYear - 1).toString(), currentYear.toString()];
    months = [
      "كل الأشهر",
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
      
      tableRows = [
  TableRow(
    children: List.generate(6, (_) => const SizedBox.shrink()),
  ),
];


WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateTableData();
      log("s");
    });
  }

@override
Widget build(BuildContext context) {
  String section = widget.teacher.teacherInfo["sectionName"] ?? "";

  return WillPopScope(
    onWillPop: () async {
      if (globalcurrentusertype == "teacher") {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TeacherPage(
              teacherName: widget.teacher.teacherInfo['teacherName'],
              branch: globalcurrentuserbranch,
            ),
          ),
        );
      }
      return true;
    },
    child: ResponsiveScaffold(
      body: Scaffold(
        body: Stack(
          children: [
            // Background or other widgets (can be empty for now)
            

            // Top Toolbar - On top
            //_buildCustomToolbar(context),
            Column(
              children: [
                SectionTopMenu(
                  usertype: "أستاذ",
                  teacherName: teacher.teacherInfo['teacherName'],
                  section: section,
                  modifyPassword: modifyPassword,
                  logout: logout,
                  teacherID: "studentid", // Replace with actual teacher ID
                  showBackArrow: true, // Set to true if you want to show the back arrow
                  showMenu: false,
                ),
                // Add additional widgets here if needed
              ],
            ),


            // Section Card (Teacher Card) - Positioned on top of toolbar
           
                SectionCard(
                  teacherName: widget.teacher.teacherInfo["teacherName"].toString(),
                  section: section,
                  genderIcon: AppAssets.genderIcon(
                    widget.teacher.teacherInfo['teacherGender']?.toString(),
                  ),
                  studentCount: teacher.studentsNames.length.toString(), // Example: 30 students
                  currentBranch: globalcurrentuserbranch, // Example: Math branch
                ),
              

            // Page Content (Dropdowns and Table) - Positioned below the card
            Positioned(
              top: 210, // Adjust to be below the card
              left: 8,
              right: 8,
              child: _buildPageContent(),
            ),
          ],
        ),
      ),
    ),
  );
}
Widget _buildPageContent() {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            _buildMonthDropdown(),
            const SizedBox(width: 16),
            _buildYearDropdown(),
          ],
        ),
        const SizedBox(height: 10),
        _buildTable(),
      ],
    ),
  );
}

Widget _buildMonthDropdown() {
  return Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: DropdownButtonFormField<String>(
        value: selectedMonth,
        decoration: InputDecoration(
          labelText: "إختر الشهر",
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
        ),
        items: months.map((month) {
          return DropdownMenuItem(
            value: month,
            child: Text(month),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            selectedMonth = value.toString();
            _updateTableData();
          });
        },
      ),
    ),
  );
}

Widget _buildYearDropdown() {
  return Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: DropdownButtonFormField<String>(
        value: selectedYear,
        decoration: InputDecoration(
          labelText: "إختر السنة",
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
        ),
        items: years.map((year) {
          return DropdownMenuItem(
            value: year,
            child: Text(year),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            selectedYear = value.toString();
            _updateTableData();
          });
        },
      ),
    ),
  );
}









// Builds the complete table widget
Widget _buildTable() {
  if (tableRows.isEmpty) {
    return const Center(child: CircularProgressIndicator());
  }

  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: SizedBox(
      height: 500,
      child: SingleChildScrollView(
        child: Table(
          border: TableBorder.all(
            color: Colors.teal,
            width: 1.0,
            borderRadius: BorderRadius.circular(8.0),
          ),
          columnWidths: const {
            0: FixedColumnWidth(100), // الاسم
            1: FixedColumnWidth(70),  // الحضور
            2: FixedColumnWidth(100), // الحفظ
            3: FixedColumnWidth(80),  // المراجعة
            4: FixedColumnWidth(60),  // العمر
            5: FixedColumnWidth(100), // الهاتف
          },
          children: [
            // Header row
            TableRow(
              decoration: BoxDecoration(
                color: const Color(0xFF00796B).withOpacity(0.1),
              ),
              children: [
                _buildHeaderCell("الاسم"),
                _buildHeaderCell("الحضور"),
                _buildHeaderCell("الحفظ"),
                _buildHeaderCell("المراجعة"),
                _buildHeaderCell("العمر"),
                _buildHeaderCell("الهاتف"),
              ],
            ),
            // Data rows
            ...tableRows,
          ],
        ),
      ),
    ),
  );
}

Widget _buildHeaderCell(String text) {
  return TableCell(
    child: Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Color(0xFF00796B),
        ),
      ),
    ),
  );
}

// Updates the table data based on the selected filters
void _updateTableData() {
  setState(() {
    // Update the grade and attendance based on the selected month and year
    tableRows = teacher.studentsList.map((student) {
      // Get attendance for the selected month and year
      final attendance = _calculateAttendanceForMonthYear(student.studentAttendances);
      // Get the grade for the selected month and year
      final gradeValues = _calculateGradeForMonthYear(student.studentParts);

      // Calculate the student's age
      final age = calculateAge(student.studentInfo['birthday']);
      String yearLabel = (age < 11 || age >= 100) ? "سنوات" : "سنة";
      final ageWithPrefix = "$age $yearLabel";
      final phone = student.studentInfo['studentPhone'].toString();
      //log("${student.studentInfo}");
      return TableRow(
        children: [
          _buildDataCell(student.studentInfo['studentName'] ?? 'N/A'),
          _buildDataCell("${attendance[0]} من ${attendance[1]}"),
          _buildDataCell(gradeValues[0] == 0 ? "0" : pagesToJiz2(gradeValues[0])),
          _buildDataCell(gradeValues[1] == 0 ? "0" : pagesToJiz2(gradeValues[1])),
          _buildDataCell(ageWithPrefix),
           TableCell(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GestureDetector(
          onTap: () {
            if (phone != 'N/A') {
              final formatted = phone.replaceAll(RegExp(r'[^0-9]'), '');
              openWhatsApp("+961$formatted");
            }
          },
          child: Text(
            phone,
            style: const TextStyle(
              color: Colors.blue,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    ),
        ],
      );
    }).toList();
  });
}


Widget _buildDataCell(String text) {
  return TableCell(
    child: Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(text),
    ),
  );
}




// Helper function to convert month name to its number
String _monthToNumber(String month) {
  final monthsMap = {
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
  return monthsMap[month] ?? "";
}
List<int> _calculateAttendanceForMonthYear(Map<String, dynamic> attendance) {
  int presence = 0;
  int total = 0;

  attendance.forEach((year, monthdayvalue) {
    // Only consider the selected year and month
    if (selectedYear == "كل السنوات" || year == selectedYear) {
      monthdayvalue.forEach((dayMonth, isPresent) {
        String presentmonth = dayMonth.split('-')[1].padLeft(2, '0');
        if (selectedMonth == "كل الأشهر" || presentmonth == _monthToNumber(selectedMonth)) {
          total += 1;
          if (isPresent == true) {
            presence += 1;
          }
        }
      });
    }
  });

  return [presence, total];
}
// Calculate grade based on the selected month and year
List<int> _calculateGradeForMonthYear(Map<String, dynamic> grade) {
  int nCount = 0;
  int rCount = 0;
    final groupedCounts = getGroupedCounts(grade);
  if (groupedCounts.isEmpty) {
    return [0, 0]; // Return "0" for both if no data is available
  }
  groupedCounts.forEach((year, months) {
    if (selectedYear == "كل السنوات" || year == selectedYear) {
      months.forEach((month, counts) {
        if (selectedMonth == "كل الأشهر" || month.startsWith(_monthToNumber(selectedMonth))) {
          nCount += counts['N']!.round();  // Arrondit normalement
          rCount += counts['R']!.round();  // Arrondit normalement

        }
      });
    }
  });

  return [nCount, rCount];
}


}
