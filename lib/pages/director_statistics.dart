
import 'package:flutter/material.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import '../widget/supervisor_card.dart';
import 'package:excel/excel.dart' as xls;
import 'package:path_provider/path_provider.dart';
import 'modify_password.dart';
import 'dart:io';
import '../widget/supervisor_topmenu.dart';
import 'dart:developer';
import 'package:share_plus/share_plus.dart';

class DirStatisticsPage extends StatefulWidget {
  final String directorName;
  final Director director;

  const DirStatisticsPage({
    super.key,
    required this.directorName,
    required this.director,
  });

  @override
  DirStatisticsPageState createState() => DirStatisticsPageState();
}

class DirStatisticsPageState extends State<DirStatisticsPage> {

  List<Supervisor> supervisorsList = [];
  List<Teacher> teachersList = [];
  bool isRightButtonSelected = true;

  // numbers
  String? selectedSection = "All"; // Default selection
  String? selectedBranch = "All";
  Map<String, List<String>> sectionNames = {};
  List<String> branchNames = [];

  int totalStudents = 0;
  int totalSections = 0;

  double malePercentage = 0.0;
  double femalePercentage = 0.0;
  int maleCount = 0;
  int femaleCount = 0;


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
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "director";
    globalcurrentusername = widget.directorName;
    isRightButtonSelected = true; // Default to the right button being selected

    // all branchesName
    for (var supervisor in widget.director.supervisorsList) {
      String branchName = supervisor.supervisorInfo['branchName'] as String? ?? 'Unknown';
      if (!branchNames.contains(branchName)) {
        branchNames.add(branchName);
      }

    // Extract and store section names for each branch
    sectionNames[branchName] = supervisor.teachersList
        .expand((teacher) => teacher.studentsList
            .map((student) => student.studentInfo['sectionName'] as String? ?? 'Unknown'))
        .toSet()
        .toList();
    }
    _showAllDataNumbers(selectedBranch, selectedSection);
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
                          supervisorName: widget.directorName,
                          usertype: "director",
                          modifyPassword: ( supervisorName) {
                            modifyPassword(context,  widget.directorName, "section");
                          },
                          logout: (directorID) {
                            logout(directorID);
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
                    // director Card
                    /*
                    SupervisorCard(
                            supervisorName: "",
                            directorName: widget.directorName,
                            userType: globalcurrentusertype, // "supervisor" or "director"
                            currentUserBranch: globalcurrentuserbranch, // Branch of the supervisor
                          ),        
                    */
                    // page content
                      Positioned(
              left: 0,
              right: 0,
              top: 80,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10.0),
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
                    padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Dropdown for branch names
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
                              value: selectedBranch,
                              items: [
                                DropdownMenuItem<String>(
                                  value: "All",
                                  child: Text("كل الفروع", style: TextStyle(fontSize: 16)),
                                ),
                                ...branchNames.map((branch) {
                                  return DropdownMenuItem<String>(
                                    value: branch,
                                    child: Text(branch, style: TextStyle(fontSize: 16)),
                                  );
                                }),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    selectedBranch = value;

                                    // Reset selectedSection if it's not in the new section list
                                    List<String> availableSections = (selectedBranch == "All")
                                        ? sectionNames.values.expand((sections) => sections).toSet().toList()
                                        : (sectionNames[selectedBranch] ?? []);

                                    if (!availableSections.contains(selectedSection)) {
                                      selectedSection = "All"; // Reset to "All" when switching branches
                                    }
                                        _showAllDataNumbers(selectedBranch, selectedSection);

                                  });
                                }
                              },
                            ),
                          ),
                        ),

                        SizedBox(height: 10),
                        
                      

                        // Dropdown for section names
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
                              value: selectedSection,
                              items: [
                                DropdownMenuItem<String>(
                                  value: "All",
                                  child: Text("كل الحلقات", style: TextStyle(fontSize: 16)),
                                ),
                                if (selectedBranch == "All")
                                  ...sectionNames.values.expand((sections) => sections).toSet().map((section) {
                                    return DropdownMenuItem<String>(
                                      value: section,
                                      child: Text(section, style: TextStyle(fontSize: 16)),
                                    );
                                  })
                                else if (selectedBranch != null && sectionNames.containsKey(selectedBranch))
                                  ...sectionNames[selectedBranch]!.map((section) {
                                    return DropdownMenuItem<String>(
                                      value: section,
                                      child: Text(section, style: TextStyle(fontSize: 16)),
                                    );
                                  }),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    selectedSection = value;
                                        _showAllDataNumbers(selectedBranch, selectedSection);

                                  });
                                }
                              },
                            ),
                          ),
                        ),
                        
                        // Total number of sections
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 15.0),
                          child: Text(
                            "إجمالي عدد الحلقات : $totalSections",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        // Total number of students
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 15.0),
                          child: Text(
                            "إجمالي عدد الطلاب : $totalStudents",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),

                        // Gender distribution circle
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15.0),
                          child: Column(
                            children: [
                              // Custom-painted gender distribution circle
                              CustomPaint(
                                size: Size(120, 120),
                                painter: GenderDistributionPainter(
                                  malePercentage,
                                   femalePercentage,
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
                                              text:maleCount.toString(),
                                              style: TextStyle(
                                                fontSize: 20, // Bigger font for the number
                                                fontWeight: FontWeight.bold, // Bold style for the number
                                                color:Colors.blueAccent,
                                              ),
                                            ),
                                            TextSpan(
                                              text: " (${malePercentage.toStringAsFixed(1)}%)",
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
                                            text: "$femaleCount",
                                            style: TextStyle(
                                              fontSize: 20, // Bigger font for the number
                                              fontWeight: FontWeight.bold, // Bold style for the number
                                              color:Colors.red,
                                            ),
                                          ),
                                          TextSpan(
                                            text: " (${femalePercentage.toStringAsFixed(1)}%)",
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
                           // Dropdown for branch names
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
                              value: selectedBranch,
                              items: [
                                DropdownMenuItem<String>(
                                  value: "All",
                                  child: Text("كل الفروع", style: TextStyle(fontSize: 16)),
                                ),
                                ...branchNames.map((branch) {
                                  return DropdownMenuItem<String>(
                                    value: branch,
                                    child: Text(branch, style: TextStyle(fontSize: 16)),
                                  );
                                }),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    selectedBranch = value;

                                    // Reset selectedSection if it's not in the new section list
                                    List<String> availableSections = (selectedBranch == "All")
                                        ? sectionNames.values.expand((sections) => sections).toSet().toList()
                                        : (sectionNames[selectedBranch] ?? []);

                                    if (!availableSections.contains(selectedSection)) {
                                      selectedSection = "All"; // Reset to "All" when switching branches
                                    }
                                        _showAllDataNumbers(selectedBranch, selectedSection);

                                  });
                                }
                              },
                            ),
                          ),
                        ),

                        SizedBox(height: 20),

                          // First row: Label and Dropdown for filter 1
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

                          // Second row: Label and Dropdown for filter 2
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
                                           // showToast(selectedAgeFilter);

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
                                      height: 400,// Fixed height for the table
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
                                            ...buildTableRows(widget.director.supervisorsList, searchQuery),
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
 
void _showAllDataNumbers(String? selectedBranch, String? selectedSection) {

List<Student> filteredStudents = [];

for (var supervisor in widget.director.supervisorsList) {
  // Only check for the selected branch if it's not "All"
  bool isSelectedBranch = selectedBranch != "All" && supervisor.supervisorInfo['branchName'] == selectedBranch;

  for (var teacher in supervisor.teachersList) {
    for (var student in teacher.studentsList) {
      // If both selectedBranch and selectedSection are "All", add all students          OKOKOK
      if (selectedBranch == "All" && selectedSection == "All") {
        filteredStudents.add(student);
      }
      // If selectedBranch is "All" but selectedSection is not, filter by section
      else if (selectedBranch == "All" && selectedSection != "All" &&
          student.studentInfo['sectionName'] == selectedSection) {
        filteredStudents.add(student);
      }
      // If selectedBranch is not "All", filter by both branch and section          OKOKOK
      else if (selectedBranch != "All" && selectedSection != "All" &&
          student.studentInfo['sectionName'] == selectedSection && isSelectedBranch) {
        filteredStudents.add(student);
      }
      // If selectedSection is "All", but selectedBranch is not, filter by branch
      else if (selectedBranch != "All" && selectedSection == "All" && isSelectedBranch) {
        filteredStudents.add(student);
      }
    }
  }
}
  // Calculate total students, male, female, and their percentages for the filtered students
  setState(() {
    totalStudents = filteredStudents.length;
    Set<dynamic> uniqueSections = filteredStudents.map((student) => student.studentInfo['sectionName']).toSet();
    totalSections = uniqueSections.length;
    // Count male students
    maleCount = filteredStudents
        .where((student) => student.studentInfo['studentGender'] == 'ذكر')
        .length;

    // Count female students
    femaleCount = filteredStudents
        .where((student) => student.studentInfo['studentGender'] == 'أنثى')
        .length;
    // Calculate male percentage
    malePercentage = totalStudents > 0
        ? (maleCount / totalStudents) * 100
        : 0;

    // Calculate female percentage
    femalePercentage = totalStudents > 0
        ? (femaleCount / totalStudents) * 100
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

List<TableRow> buildTableRows(List<Supervisor> supervisorsList, String searchQuery) {
  // Step 1: Flatten the supervisors list and extract students, and calculate pages
  var studentData = supervisorsList
    .expand((supervisor) => supervisor.teachersList
      .expand((teacher) => teacher.studentsList)
      .map((student) => {
        'student': student,
        'pages': recap2levels(student.studentRecap)[0], // Calculate pages for sorting
        'branchName' : supervisor.supervisorInfo['branchName'],
      })
    )
    .toList();

  // Step 2: Apply filtering (filtering logic depends on your criteria)
  studentData = studentData.where((data) {
    var student = data['student'] as Student?;
    if (student == null) return false;
     
    // Filter logic 
    bool matchesSearchQuery = (student.studentInfo['studentName'] ?? '').contains(searchQuery); // search
    String branchName = data['branchName'] ?? '';
    bool matchesBranch = (selectedBranch == "All") || (branchName == selectedBranch);
    bool matchesAge =  filterByAge(student.studentInfo, selectedAgeFilter);
    int pages = recap2levels(student.studentRecap)[0]; // Calculate pages from student recap
    bool matchesLevel = filterByLevel(pages, selectedLevelFilter);


    return matchesSearchQuery && matchesBranch && matchesAge && matchesLevel;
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
  return (widget.director.supervisorsList
    .expand((supervisor) => supervisor.teachersList)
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
      'اسم الفرع',
    ]);

    // Extraire et filtrer les données comme dans buildTableRows
    var studentData = widget.director.supervisorsList
        .expand((supervisor) => supervisor.teachersList
            .expand((teacher) => teacher.studentsList)
            .map((student) => {
                  'student': student,
                  'pages': recap2levels(student.studentRecap)[0],
                  'branchName': supervisor.supervisorInfo['branchName'],
                }))
        .where((data) {
          var student = data['student'] as Student?;
          if (student == null) return false;

          bool matchesSearchQuery =
              (student.studentInfo['studentName'] ?? '').contains(searchQuery);
          String branchName = data['branchName'] ?? '';
          bool matchesBranch =
              (selectedBranch == "All") || (branchName == selectedBranch);
          bool matchesAge =
              filterByAge(student.studentInfo, selectedAgeFilter);
          int pages = recap2levels(student.studentRecap)[0];
          bool matchesLevel = filterByLevel(pages, selectedLevelFilter);

          return matchesSearchQuery && matchesBranch && matchesAge && matchesLevel;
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
