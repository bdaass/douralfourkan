import 'package:flutter/material.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';
import '../widget/supervisor_card.dart';
import 'package:url_launcher/url_launcher.dart';



import 'package:excel/excel.dart' as xls;
import 'package:path_provider/path_provider.dart';
import 'modify_password.dart';
import 'dart:io';
import '../widget/supervisor_topmenu.dart';
import 'dart:developer';
import 'package:share_plus/share_plus.dart';

///////////////////////////////////////////////////////////////////// Supervisor Statistics/numbers
class SupStatisticsPage extends StatefulWidget {
  final String supervisorName;
  final Supervisor supervisor;

  const SupStatisticsPage({
    super.key,
    required this.supervisorName,
    required this.supervisor,
  });

  @override
  _SupStatisticsPageState createState() => _SupStatisticsPageState();
}

class _SupStatisticsPageState extends State<SupStatisticsPage> {

  List<Teacher> teachersList = [];
  bool isRightButtonSelected = true;

  // numbers
  String? selectedSection = "All"; // Default selection
  late List<String> sectionNames;
  int totalStudents = 0;
  double malePercentage = 0.0;
  double femalePercentage = 0.0;
  int maleCount = 0;
  int femaleCount = 0;
    // all sections

  int totalStudentsAllSections = 0;
  int maleCountAllSections = 0;
  int femaleCountAllSections = 0;
  double malePercentageAllSections = 0.0;
  double femalePercentageAllSections = 0.0;

  // statistics
  String selectedAgeFilter = 'الكل';
  String selectedLevelFilter = 'الكل';
  List<String> levelfilter = [
  'الكل',
  'جزءين أو أقل',
  'بين جزءين و 5 أجزاء',
  'بين 5 و 10 أجزاء',
  'بين 10 و 15 جزء',
  'بين 15 و 20 جزء',
  'أكثر من 20 جزء',
  'القرآن الكريم كاملاً'
];
  List<String> agefilter = [
    'الكل',
    'أقل من 6 سنوات',
    'أقل من 8 سنوات',
    'أقل من 10 سنوات',
    'أقل من 12 سنة',
    'أقل من 15 سنة',
    'أقل من 20 سنة',
    'أكثر من 20 سنة'
  ];
  TextEditingController _searchController = TextEditingController();
  String searchQuery = '';


  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "supervisor";
    globalcurrentuserbranch = globalcurrentuserbranch;
    globalcurrentusername = widget.supervisorName;
    isRightButtonSelected = true; // Default to the right button being selected

    sectionNames = widget.supervisor.teachersList
        .expand((teacher) => teacher.studentsList.map((student) => student.studentInfo['sectionName'] as String? ?? 'Unknown'))
        .toSet()
        .toList();
    _showAllSectionsData();
   }

@override
Widget build(BuildContext context) {

    return  ResponsiveScaffold(
      body:  WillPopScope(
    onWillPop: () async {
      Navigator.of(context).pop(); // Fermer la boîte de dialogue
      return false;
    },
    child: Scaffold(
      body: Stack(
        children: [
          // Top menu
           Column(
            children: [
              CustomToolbar(
                supervisorName: widget.supervisorName,
                usertype: "supervisor",
                modifyPassword: (supervisorName) {
                  modifyPassword(context, supervisorName, "section");
                },
                logout: (supervisorID) {
                  logout(supervisorID);
                },
                showBackArrow: true, // Set to true if you want the back arrow
                onBackPressed: () {
                  Navigator.of(context).pop(); // Navigate back to the previous screen
                },
                showMenu: false, // Set to true if you want the menu
              ),
              const SizedBox(height: 10), // Space for card overlap
            ],
          ), 
          // Supervisor Card
          /*
          SupervisorCard(
                  supervisorName: widget.supervisorName,
                  directorName: "",
                  userType: globalcurrentusertype, // "supervisor" or "director"
                  currentUserBranch: globalcurrentuserbranch, // Branch of the supervisor
                ),        
          */
          // page content
            Positioned(
              left: 0,
              right: 0,
              top:  90,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                // switch between numbers and statistics
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 15.0),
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
                                      backgroundColor: isRightButtonSelected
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
                                        isRightButtonSelected = true;
                                      });
                                    },
                                    child: Text(
                                      "عدد الطلاب",
                                      style: TextStyle(
                                        color: isRightButtonSelected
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
                                      backgroundColor: !isRightButtonSelected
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
                                        isRightButtonSelected = false;
                                      });
                                    },
                                    child: Text(
                                      "إحصائيات عامة",
                                      style: TextStyle(
                                        color: !isRightButtonSelected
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
                  
                 // numbers       
                if (isRightButtonSelected)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 0.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         // Total number of sections
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
                          child: Text(
                             "إجمالي عدد الحلقات : ${widget.supervisor.teachersList.length}",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),

                        // Dropdown for section names (modern style)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 15.0),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(color: Colors.grey[400]!),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              hint: Text(
                                "اختر الحلقة",
                                style: TextStyle(fontSize: 16),
                              ),
                              value: selectedSection,
                              items: [
                                DropdownMenuItem<String>(
                                  value: "All",
                                  child: Text("كل الحلقات", style: TextStyle(fontSize: 16)),
                                ),
                                ...sectionNames.map((section) {
                                  return DropdownMenuItem<String>(
                                    value: section,
                                    child: Text(section, style: TextStyle(fontSize: 16)),
                                  );
                                }).toList(),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    selectedSection = value;
                                    if (value == "All") {
                                      _showAllSectionsData(); // Show aggregated data
                                    } else {
                                      _updateSectionData(value); // Filter for the selected section
                                    }
                                  });
                                }
                              },
                            ),
                          ),
                        ),

                        // Total number of students
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 15.0),
                          child: Text(
                            selectedSection == "All"
                                ? "إجمالي عدد الطلاب : $totalStudentsAllSections"
                                : "إجمالي عدد الطلاب : $totalStudents",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),

                        // Gender distribution circle
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal:0.0),
                          child: Column(
                            children: [
                              // Custom-painted gender distribution circle
                              CustomPaint(
                                size: Size(120, 120),
                                painter: GenderDistributionPainter(
                                  selectedSection == "All"
                                      ? malePercentageAllSections
                                      : malePercentage,
                                  selectedSection == "All"
                                      ? femalePercentageAllSections
                                      : femalePercentage,
                                ),
                              ),
                              SizedBox(height: 20),

                              // Male and Female statistics with icons
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.male, color: Colors.blue, size: 18),
                                      SizedBox(width: 5),
                                      Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: selectedSection == "All" ? "ذكور: " : "ذكور: ",
                                              style: TextStyle(fontSize: 14), // Regular text style
                                            ),
                                            TextSpan(
                                              text: selectedSection == "All"
                                                  ? "$maleCountAllSections"
                                                  : "$maleCount",
                                              style: TextStyle(
                                                fontSize: 20, // Bigger font for the number
                                                fontWeight: FontWeight.bold, // Bold style for the number
                                                color:Colors.blueAccent,
                                              ),
                                            ),
                                            TextSpan(
                                              text: selectedSection == "All"
                                                  ? " (${malePercentageAllSections.toStringAsFixed(1)}%)"
                                                  : " (${malePercentage.toStringAsFixed(1)}%)",
                                              style: TextStyle(fontSize: 14), // Regular text for the percentage
                                            ),
                                          ],
                                        ),
                                      ),

                                    ],
                                  ),
                                  SizedBox(width: 20),
                                  Row(
                                    children: [
                                      Icon(Icons.female, color: Colors.pink, size: 18),
                                      SizedBox(width: 5),
                                    Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: selectedSection == "All" ? "إناث: " : "إناث: ",
                                            style: TextStyle(fontSize: 14), // Regular text style
                                          ),
                                          TextSpan(
                                            text: selectedSection == "All"
                                                ? "$femaleCountAllSections"
                                                : "$femaleCount",
                                            style: TextStyle(
                                              fontSize: 20, // Bigger font for the number
                                              fontWeight: FontWeight.bold, // Bold style for the number
                                              color:Colors.red,
                                            ),
                                          ),
                                          TextSpan(
                                            text: selectedSection == "All"
                                                ? " (${femalePercentageAllSections.toStringAsFixed(1)}%)"
                                                : " (${femalePercentage.toStringAsFixed(1)}%)",
                                            style: TextStyle(fontSize: 14), // Regular text for the percentage
                                          ),
                                        ],
                                      ),
                                    ),

                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      
                      
                      ],
                    ),
                  ),


                // statistics
if (!isRightButtonSelected)
  Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
    child: SingleChildScrollView( // Make the content scrollable
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // First row: Label and Dropdown for option 1
          Row(
            children: [
              Expanded(
                child: Text(
                  "عرض حسب مستوى الحفظ", // First label
                  style: TextStyle(fontSize: 16),
                ),
              ),
              SizedBox(width: 5),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[200], // Light background color
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: Colors.grey[400]!),
                  ),
                  height: 40, // Fixed height for the dropdown
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      hint: Text(
                        "الكل",
                        style: TextStyle(fontSize: 16),
                      ),
                      value: selectedLevelFilter, // Replace with your variable
                      items: levelfilter.map((option) {
                        return DropdownMenuItem<String>(
                          value: option,
                          child: Text(
                            option,
                            style: TextStyle(fontSize: 16),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            selectedLevelFilter = value; // Update selected option
                          });
                        }
                      },
                      isExpanded: true, // Ensures the dropdown takes up the full width
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 5), // Space between rows

          // Second row: Label and Dropdown for option 2
          Row(
            children: [
              Expanded(
                child: Text(
                  "عرض حسب الفئة العمرية", // Second label
                  style: TextStyle(fontSize: 16),
                ),
              ),
              SizedBox(width: 5),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[200], // Light background color
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: Colors.grey[400]!),
                  ),
                  height: 40, // Set a fixed height for the dropdown
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      hint: Text(
                        "الكل",
                        style: TextStyle(fontSize: 16),
                      ),
                      value: selectedAgeFilter, // Replace with your variable
                      items: agefilter.map((option) {
                        return DropdownMenuItem<String>(
                          value: option,
                          child: Text(
                            option,
                            style: TextStyle(fontSize: 16),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            selectedAgeFilter = value; // Update selected option

                          });
                        }
                      },
                      isExpanded: true, // Ensures the dropdown takes up the full width
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 7), // Space between dropdown and table

              // Search bar and table layout

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search bar
                  /*
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0), // Adjust padding around the search bar
                    child: TextField(
                      controller: _searchController,  // TextEditingController for search input
                      onChanged: (query) {
                        setState(() {
                          searchQuery = query;  // Update searchQuery when the text changes
                        });
                      },
                      decoration: InputDecoration(
                        contentPadding: EdgeInsets.symmetric(vertical: 10.0, horizontal: 12.0), // Adjust padding for better height and spacing
                        labelText: 'ابحث عن طالب',  // Search label in Arabic
                        hintText: 'أدخل اسم الطالب، الحلقة أو الأستاذ',  // Hint text in Arabic
                        labelStyle: TextStyle(
                          color: const Color.fromARGB(255, 42, 122, 168), // Blue color for label
                          fontWeight: FontWeight.w500, // Make the label less bold
                          fontSize: 14, // Reduced font size for label
                        ),
                        hintStyle: TextStyle(
                          color: Colors.grey, // Hint text color for better visibility
                          fontSize: 14, // Reduced font size for hint
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20.0), // More rounded corners
                          borderSide: BorderSide(
                            color: const Color.fromARGB(255, 42, 122, 168), // Border color
                            width: 1, // Border width
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30.0), // More rounded corners
                          borderSide: BorderSide(
                            color: const Color.fromARGB(255, 42, 122, 168), // Light blue for enabled state
                            width: 1.0, // Border width
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30.0), // More rounded corners
                          borderSide: BorderSide(
                            color: const Color.fromARGB(255, 42, 122, 168), // Light blue when focused
                            width: 1.0, // Border width on focus
                          ),
                        ),
                        prefixIcon: Icon(Icons.search, color: const Color.fromARGB(255, 42, 122, 168)), // Search icon with blue color
                      ),
                    ),
                  ),
*/

                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                                    child: Row(
                                      children: [
                                        // Search Field
                                        Expanded(
                                          child: TextField(
                                            controller: _searchController,
                                            onChanged: (query) {
                                              setState(() {
                                                searchQuery = query;
                                              });
                                            },
                                            decoration: InputDecoration(
                                              contentPadding: EdgeInsets.symmetric(vertical: 10.0, horizontal: 12.0),
                                              labelText: 'ابحث عن طالب',
                                              hintText: 'أدخل اسم الطالب، الحلقة أو الأستاذ',
                                              labelStyle: TextStyle(
                                                color: Color.fromARGB(255, 42, 122, 168),
                                                fontWeight: FontWeight.w500,
                                                fontSize: 14,
                                              ),
                                              hintStyle: TextStyle(
                                                color: Colors.grey,
                                                fontSize: 14,
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(20.0),
                                                borderSide: BorderSide(
                                                  color: Color.fromARGB(255, 42, 122, 168),
                                                  width: 1,
                                                ),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(30.0),
                                                borderSide: BorderSide(
                                                  color: Color.fromARGB(255, 42, 122, 168),
                                                  width: 1.0,
                                                ),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(30.0),
                                                borderSide: BorderSide(
                                                  color: Color.fromARGB(255, 42, 122, 168),
                                                  width: 1.0,
                                                ),
                                              ),
                                              prefixIcon: Icon(Icons.search, color: Color.fromARGB(255, 42, 122, 168)),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        // Excel Button
                                        IconButton(
                                          onPressed: () async {
                                            await exportExcel();
                                          },
                                          icon: Icon(Icons.file_present, color: Color.fromARGB(255, 42, 122, 168)),
                                          tooltip: 'تصدير إلى Excel',
                                        ),
                                      ],
                                    ),
                                  ),

               
                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal, // Enable horizontal scrolling
                                    child: Container(
                                      height: 450,// Fixed height for the table
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.vertical, // Enable vertical scrolling
                                        child: Table(
                                          border: TableBorder.all(
                                            color: const Color.fromARGB(255, 25, 106, 172), // Border color for the table
                                            width: 0.5, // Border width
                                            style: BorderStyle.solid, // Border style
                                          ),
                                          columnWidths: {
                                            0: FixedColumnWidth(60), // Fixed width for the first column (رقم)
                                            1: FixedColumnWidth(120), // Fixed width for the second column (الاسم)
                                            2: FixedColumnWidth(100), // Fixed width for the third column (المستوى)
                                            3: FixedColumnWidth(150), // Fixed width for the fourth column (اسم المعلم)
                                            4: FixedColumnWidth(150), // Fixed width for the fifth column (اسم الحلقة)
                                            5: FixedColumnWidth(80),  // Fixed width for the sixth column (العمر)
                                            6: FixedColumnWidth(100),  // Fixed width for the sixth column (phone)
                                          },
                                          children: [
                                            // Table header row
                                            buildTableHeaderRow(),
                                            

                                            // Table data rows with search filter applied
                                            ...buildTableRows(widget.supervisor, searchQuery),
                                          ],
                                        ),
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
              ),
            ),
          ],
      ),
    ),
  ),
  );
}
 
void _updateSectionData(String section) {
  final studentsInSection = widget.supervisor.teachersList
      .expand((teacher) => teacher.studentsList)
      .where((student) => student.studentInfo['sectionName'] == section)
      .toList();

  setState(() {
    totalStudents = studentsInSection.length;
    maleCount = studentsInSection
        .where((student) => student.studentInfo['studentGender'] == 'ذكر')
        .length;
    femaleCount = studentsInSection
        .where((student) => student.studentInfo['studentGender'] == 'أنثى')
        .length;
    malePercentage = totalStudents > 0 ? (maleCount / totalStudents) * 100 : 0;
    femalePercentage = totalStudents > 0 ? (femaleCount / totalStudents) * 100 : 0;
  });
}
  void _showAllSectionsData() {
    final allStudents = widget.supervisor.teachersList
        .expand((teacher) => teacher.studentsList)
        .toList();

    setState(() {
      totalStudentsAllSections = allStudents.length;
      maleCountAllSections = allStudents
          .where((student) => student.studentInfo['studentGender'] == 'ذكر')
          .length;
      femaleCountAllSections = allStudents
          .where((student) => student.studentInfo['studentGender'] == 'أنثى')
          .length;
      malePercentageAllSections = totalStudentsAllSections > 0
          ? (maleCountAllSections / totalStudentsAllSections) * 100
          : 0;
      femalePercentageAllSections = totalStudentsAllSections > 0
          ? (femaleCountAllSections / totalStudentsAllSections) * 100
          : 0;
    });
  }



// Method to build table header
TableRow buildTableHeaderRow() {
  return TableRow(
    decoration: BoxDecoration(
      color: Colors.blue[100], // Background color for header row
    ),
    children: [
      buildTableHeader("رقم"),
      buildTableHeader("الاسم"),
      buildTableHeader("المستوى"),
      buildTableHeader("اسم الأستاذ"),
      buildTableHeader("اسم الحلقة"),
      buildTableHeader("العمر"),
      buildTableHeader("الهاتف"),

    ],
  );
}

// Method to build table rows

List<TableRow> buildTableRows(Supervisor supervisor, String searchQuery) {
  // Step 1: Flatten the supervisors list and extract students, and calculate pages
  var studentData = supervisor.teachersList
      .expand((teacher) => teacher.studentsList)
      .map((student) => {
        'student': student,
        'pages': recap2levels(student.studentRecap)[0], // Calculate pages for sorting
        'branchName' : supervisor.supervisorInfo['branchName'],
      }
    )
    .toList();

  // Step 2: Apply filtering (filtering logic depends on your criteria)
  studentData = studentData.where((data) {
    var student = data['student'] as Student?;
    if (student == null) return false;
     
    // Filter logic 
    bool matchesSearchQuery = (student.studentInfo['studentName'] ?? '').contains(searchQuery); // search
    bool matchesAge =  filterByAge(student.studentInfo, selectedAgeFilter);
    int pages = recap2levels(student.studentRecap)[0]; // Calculate pages from student recap
    bool matchesLevel = filterByLevel(pages, selectedLevelFilter);


    return matchesSearchQuery && matchesAge && matchesLevel;
  }).toList();

  // Step 3: Sort the students by pages in ascending order
  studentData.sort((b, a) {
    // Add null check for 'pages' before comparing
    int pagesA = a['pages'] as int? ?? 0; // Default to 0 if null
    int pagesB = b['pages'] as int? ?? 0; // Default to 0 if null
    return pagesA.compareTo(pagesB);
  });

  // Step 4: Generate the TableRow widgets for each student with indexing
  return studentData
    .asMap() // Use asMap to get index along with the data
    .map((index, data) {
      var student = data['student'] as Student;
      int pages = data['pages'] as int? ?? 0; // Default to 0 if null
      final phone = student.studentInfo['studentPhone'].toString();

      // Adjust the index to reflect the filtered and sorted order
      return MapEntry(
        index,
        TableRow(
          children: [
            buildTableCell((index + 1).toString()), // Index after sorting and filtering
            buildTableCell(student.studentInfo['studentName'] ?? 'N/A'),
            buildTableCell(pages == 0 ? '0' : pagesToJiz2(pages).toString()),
            buildTableCell(student.studentInfo['teacherName'] ?? 'N/A'),
            buildTableCell(student.studentInfo['sectionName'] ?? 'N/A'),
            buildTableCell(calculateAge(student.studentInfo['birthday']).toString()),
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
        ),
      );
    })
    .values
    .toList();
}

// Method to build a cell for the table
Widget buildTableCell(String content) {
  return Padding(
    padding: const EdgeInsets.all(8.0),
    child: Text(content, style: TextStyle(fontSize: 14)),
  );
}

// Method to get the student index
String getStudentIndex(Student student) {
  return (widget.supervisor.teachersList
    .expand((teacher) => teacher.studentsList)
    .toList()
    .indexOf(student) + 1)
    .toString();
}

// share to excel

Future<void> exportExcel() async {
  try {
    var excel = xls.Excel.createExcel();
    String sheetName = 'Feuille1';
    xls.Sheet sheet = excel[sheetName];

    // Ligne d'en-tête avec colonne supplémentaire "اسم الفرع"
    sheet.appendRow([
      'رقم',
      'الاسم',
      'المستوى',
      'اسم الأستاذ',
      'اسم الحلقة',
      'العمر',
      'الهاتف',

    ]);

    // Extraire et filtrer les données comme dans buildTableRows
    var studentData = widget.supervisor.teachersList
            .expand((teacher) => teacher.studentsList)
            .map((student) => {
                  'student': student,
                  'pages': recap2levels(student.studentRecap)[0],
                  'branchName': widget.supervisor.supervisorInfo['branchName'],
                }).where((data) {
          var student = data['student'] as Student?;
          if (student == null) return false;

          bool matchesSearchQuery =
              (student.studentInfo['studentName'] ?? '').contains(searchQuery);
          bool matchesAge =
              filterByAge(student.studentInfo, selectedAgeFilter);
          int pages = recap2levels(student.studentRecap)[0];
          bool matchesLevel = filterByLevel(pages, selectedLevelFilter);

          return matchesSearchQuery && matchesAge && matchesLevel;
        })
        .toList();

    // Trier les étudiants
    studentData.sort((b, a) {
      int pagesA = a['pages'] as int? ?? 0;
      int pagesB = b['pages'] as int? ?? 0;
      return pagesA.compareTo(pagesB);
    });

    // Remplir les lignes avec nom du branche
    for (int index = 0; index < studentData.length; index++) {
      var data = studentData[index];
      var student = data['student'] as Student;
      int pages = data['pages'] as int? ?? 0;
      String niveau = pages == 0 ? '0' : pagesToJiz2(pages).toString();
      String age = calculateAge(student.studentInfo['birthday']).toString();
      String branchName = data['branchName'] ?? '';

      sheet.appendRow([
        (index + 1).toString(),
        student.studentInfo['studentName'] ?? '',
        niveau,
        student.studentInfo['teacherName'] ?? '',
        student.studentInfo['sectionName'] ?? '',
        age,
        branchName,
        student.studentInfo['studentPhone'] ?? '',

      ]);
    }

    // Sauvegarde et partage
    Directory? directory = await getExternalStorageDirectory();
    if (directory == null) {
      showToast("Erreur : impossible d'accéder au stockage");
      return;
    }

    String outputFile = '${directory.path}/statistiques_étudiants.xlsx';

    final file = File(outputFile);
    file.createSync(recursive: true);
    file.writeAsBytesSync(excel.encode()!);

    showToast("✅ Fichier exporté : ${file.path}");

    await Share.shareXFiles([XFile(file.path)], text: 'Statistiques des étudiants 📄');
  } catch (e) {
    showToast("❌ Erreur : $e");
    log("❌ Erreur : $e");
  }
}


}

