import 'dart:async';
import 'package:flutter/material.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../widget/supervisor_topmenu.dart';
import 'modify_password.dart';

import '../supervisor_session_cache.dart';

class SupDetailedSectionPage extends StatefulWidget {
  final String supervisorName;
  final Supervisor supervisor;
  final String? branch;
  final String sectionName;
  final String teacherName;
  final String directorName;
  final String usertype;
  final String genderFilter;

  const SupDetailedSectionPage({
    super.key,
    required this.supervisorName,
    required this.supervisor,
    this.branch,
    required this.sectionName,
    required this.teacherName,
    required this.directorName,
    required this.usertype,
    this.genderFilter = 'all',
  });

  @override
  _SupDetailedSectionPageState createState() => _SupDetailedSectionPageState();
}

class _SupDetailedSectionPageState extends State<SupDetailedSectionPage> {

  List<Teacher> teachersList = [];
  String selectedOption = "absence"; // Default selection
  late Supervisor _supervisor;
  bool _recapLoading = true;

  String searchQuery = '';
  String selectedMonth = getArabicMonths()[DateTime.now().month - 1]; // Current month in Arabic
  String selectedYear = DateTime.now().year.toString(); // Current year

  @override
  void initState() {
    super.initState();
    _supervisor = widget.supervisor;
    unawaited(_loadSectionRecap());
   }

  Future<void> _loadSectionRecap() async {
    try {
      final teachers = await syncSupervisorSectionRecap(
        teachers: _supervisor.teachersList,
        sectionName: widget.sectionName,
        supervisorInfo: _supervisor.supervisorInfo,
        branch: widget.branch,
      );
      if (!mounted) return;
      _supervisor = Supervisor(
        teachersList: teachers,
        supervisorInfo: _supervisor.supervisorInfo,
      );
      final branch = widget.branch;
      if (branch != null && branch.isNotEmpty) {
        SupervisorSessionCache.write(
          branch,
          widget.supervisorName,
          {
            'teachersList': teachers,
            'supervisorInfo': _supervisor.supervisorInfo,
          },
        );
      }
    } finally {
      if (mounted) setState(() => _recapLoading = false);
    }
  }

@override
Widget build(BuildContext context) {

  return WillPopScope(
    onWillPop: () async {
      Navigator.of(context).pop(); // Fermer la boîte de dialogue
      return false;
    },
    child: Scaffold(
      body: Stack(
        children: [
          // topmenu
          Column(
              children: [
                CustomToolbar(
                  supervisorName: widget.supervisorName,
                  usertype: widget.usertype,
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
          // Supervisor/director Card
          /*
          SupervisorCard(
                  supervisorName: widget.supervisorName,
                  directorName: widget.directorName,
                  userType: globalcurrentusertype, // "supervisor" or "director"
                  currentUserBranch: globalcurrentuserbranch, // Branch of the supervisor
                ),
                */
          // page content
          Positioned(
  left: 0,
  right: 0,
  top: 90,
  child: SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical : 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row Title
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min, // To make the Row fit the content
              children: [
               
                SizedBox(width: 8), // Space between the icon and text
                Text(
                  widget.sectionName, // Title in Arabic
                  style: const TextStyle(
                    fontSize: 20, // Slightly larger font
                    fontWeight: FontWeight.bold, // Bold text for emphasis
                    color: Color(0xFF00796B), // Teal color for consistency
                  ),
                ),
                
              ],
            ),
          ),
          const SizedBox(height: 10), 
           // Row Title
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min, // To make the Row fit the content
              children: [
                SizedBox(width: 8), // Space between the icon and text
                Text(
                  "الأستاذ (ة) ${widget.teacherName} ", // Title in Arabic
                  style: const TextStyle(
                    fontSize: 16, // Slightly larger font
                    color: Color.fromARGB(255, 0, 0, 0), // Teal color for consistency
                  ),
                ),
                
              ],
            ),
          ),
          const SizedBox(height: 10), 

 
          // Row for Radio Buttons below the dropdowns
          Row(
            mainAxisAlignment: MainAxisAlignment.center, // Align to the start
            children: [
              // Absence Radio Button
              Row(
                children: [
                  Radio<String>(
                    value: "absence", // Value for Absence option
                    groupValue: selectedOption, // Replace with your state variable
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          selectedOption = value; // Update selected option to Absence
                        });
                      }
                    },
                  ),
                  const Text(
                    "الغياب", // "Absence" in Arabic
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),

              const SizedBox(width: 20), // Space between the two radio buttons

              // Less Memory Radio Button
             Row(
                mainAxisAlignment: MainAxisAlignment.center, // Centers the row horizontally
                children: [
                  Radio<String>(
                    value: "lessMemo", // Value for Less Memory option
                    groupValue: selectedOption, // Replace with your state variable
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          selectedOption = value; // Update selected option to Less Memory
                        });
                      }
                    },
                  ),
                  const Text(
                    "الحفظ", // "Less Memory" in Arabic
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            
            ],
          ),
         
          // Row for Year and Month Dropdowns
          Row(
            children: [

              // Year Dropdown
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[200], // Light background color
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: Colors.grey[400]!),
                  ),
                  height: 50, // Fixed height for dropdown
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedYear, // Replace with your state variable
                      hint: const Text(
                        "كل السنوات",
                        style: TextStyle(fontSize: 16),
                      ),
                      items: ["كل السنوات", ...getYears()] // Add "all" option with years
                          .map((year) => DropdownMenuItem<String>(
                                value: year,
                                child: Text(
                                  year,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            selectedYear = value; // Update the selected year
                          });
                        }
                      },
                      isExpanded: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10), // Space between the two dropdowns

              // Month Dropdown
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[200], // Light background color
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: Colors.grey[400]!),
                  ),
                  height: 50, // Fixed height for dropdown
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedMonth, // Replace with your state variable
                      hint: const Text(
                        "كل الأشهر",
                        style: TextStyle(fontSize: 16),
                      ),
                      items: ["كل الأشهر", ...getArabicMonths()] // Add "all" option with months
                          .map((month) => DropdownMenuItem<String>(
                                value: month,
                                child: Text(
                                  month,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            selectedMonth = value; // Update the selected month
                          });
                        }
                      },
                      isExpanded: true,
                    ),
                  ),
                ),
              ),
            
            
            ],
          ),
          
          const SizedBox(height: 20), 

        // Search bar and table layout for abcense
        if (selectedOption == "absence")
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        
        SingleChildScrollView(
          scrollDirection: Axis.horizontal, // Enable horizontal scrolling
          child: Container(
            height: 500, // Fixed height for the table
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical, // Enable vertical scrolling
              child: Table(
                border: TableBorder.all(
                  color: const Color.fromARGB(255, 25, 106, 172), // Border color for the table
                  width: 0.5, // Border width
                  style: BorderStyle.solid, // Border style
                ),
                columnWidths: {
                  0: FixedColumnWidth(50), // Fixed width for the first column (رقم)
                  1: FixedColumnWidth(120), // Fixed width for the second column (الاسم)
                  2: FixedColumnWidth(100), // Fixed width for the third column (الغياب)
                  3: FixedColumnWidth(70),  // Fixed width for the sixth column (العمر)
                  4: FixedColumnWidth(100),  // Fixed width for the sixth column (phone)
                },
                children: [
                  // Table header row
                  TableRow(
                    decoration: BoxDecoration(
                      color: Colors.blue[100], // Background color for header row
                    ),
                    children: [
                      buildTableHeader("رقم"),
                      buildTableHeader("الاسم"),
                      buildTableHeader("الغياب"),
                      buildTableHeader("العمر"),
                      buildTableHeader("الهاتف"),
                    ],
                  ),
                  // Table data rows with search filter, sorting, and selected month/year applied
                  ...() {
                    // Combine all students into a single list
                  final students = _supervisor.teachersList
                    .expand((teacher) => teacher.studentsList)
                    .where((student) {
                      // Check if the student's section matches the widget's section name
                      String studentSection = student.studentInfo['sectionName']?.toString() ?? '';
                      if (studentSection != widget.sectionName) return false;
                      return studentMatchesGenderFilter(
                        student.studentInfo,
                        widget.genderFilter,
                      );
                    })
                    .toList();

                    // Sort students by ascending absences count (absenceStats[0] represents absence)
                    students.sort((a, b) {
                      List<int> absenceStatsA = absenceStatsForStudent(
                        a,
                        selectedYear: selectedYear,
                        selectedMonth: selectedMonth,
                      );
                      List<int> absenceStatsB = absenceStatsForStudent(
                        b,
                        selectedYear: selectedYear,
                        selectedMonth: selectedMonth,
                      );
                      return absenceStatsA[0].compareTo(absenceStatsB[0]); // Sorting in ascending order
                    });

                    // Map the sorted list to table rows
                    return students.map((student) {
                      // Get the total absence and presence
                      List<int> absenceStats = absenceStatsForStudent(
                        student,
                        selectedYear: selectedYear,
                        selectedMonth: selectedMonth,
                      );
                            final phone = student.studentInfo['studentPhone'].toString();

                     
                      return TableRow(
                       
                        children: [
                          buildTableCell((students.indexOf(student) + 1).toString()), // Use index from sorted list
                          buildTableCell(student.studentInfo['studentName'] ?? 'N/A'),
                          buildTableCell("${absenceStats[0]} / ${absenceStats[1]}"), // Absence / A+P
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
                      );
                    }).toList();
                  }(),
                ],
              ),
            ),
          ),
        )

        
          ],
        ),

        if (selectedOption == "lessMemo")
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search bar
        
              SingleChildScrollView(
                scrollDirection: Axis.horizontal, // Enable horizontal scrolling
                child: Container(
                  height: 500, // Fixed height for the table
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical, // Enable vertical scrolling
                    child: Table(
                      border: TableBorder.all(
                        color: const Color.fromARGB(255, 25, 106, 172), // Border color for the table
                        width: 0.5, // Border width
                        style: BorderStyle.solid, // Border style
                      ),
                      columnWidths: {
                        0: FixedColumnWidth(40), // Fixed width for the first column (رقم)
                        1: FixedColumnWidth(120), // Fixed width for the second column (الاسم)
                        2: FixedColumnWidth(100), // Fixed width for the third column (الحفظ)
                        3: FixedColumnWidth(100), // Fixed width for the third column (المراجعة)
                        4: FixedColumnWidth(80),  // Fixed width for the sixth column (العمر)
                        5: FixedColumnWidth(100),  // Fixed width for the sixth column (phone)

                      },
                      children: [
                        // Table header row
                        TableRow(
                          decoration: BoxDecoration(
                            color: Colors.blue[100], // Background color for header row
                          ),
                          children: [
                            buildTableHeader("رقم"),
                            buildTableHeader("الاسم"),
                            buildTableHeader("الحفظ"),
                            buildTableHeader("المراجعة"),
                            buildTableHeader("العمر"),
                            buildTableHeader("الهاتف"),

                          ],
                        ),
                        // Table data rows with search filter, sorting, and selected month/year applied
                        ...() {
                          // Combine all students into a single list
                          final students = _supervisor.teachersList
                              .expand((teacher) => teacher.studentsList)
                              .where((student) {
                               String sectionName = student.studentInfo['sectionName']?.toString() ?? '';
                                if (!sectionName.contains(widget.sectionName)) {
                                  return false;
                                }
                                return studentMatchesGenderFilter(
                                  student.studentInfo,
                                  widget.genderFilter,
                                );
                              })
                              .toList();

                          // Sort the list by level N + R in ascending order, filtered by selected month/year
                          students.sort((b, a) => 
                            (recap2levels(
                              a.studentRecap,
                              selectedYear: selectedYear,
                              selectedMonth: selectedMonth,
                            ).reduce((value, element) => value + element)) // Somme de totalN et totalR
                            .compareTo(
                              recap2levels(
                                b.studentRecap,
                                selectedYear: selectedYear,
                                selectedMonth: selectedMonth,
                              ).reduce((value, element) => value + element))
                          );


                          // Map the sorted list to table rows
                          return students.map((student) {
                            // Get the level (number of pages) and handle null or empty levels
                            final level = pagesToJiz2(
                              recap2levels(
                                student.studentRecap,
                                selectedYear: selectedYear,
                                selectedMonth: selectedMonth,
                              )[0],
                            );
                            final levelint = recap2levels(
                                student.studentRecap,
                                selectedYear: selectedYear,
                                selectedMonth: selectedMonth,
                            )[0];
                            final levelR = pagesToJiz2(
                              recap2levels(
                                student.studentRecap,
                                selectedYear: selectedYear,
                                selectedMonth: selectedMonth,
                              )[1],
                            );
                            final levelRint = recap2levels(
                                student.studentRecap,
                                selectedYear: selectedYear,
                                selectedMonth: selectedMonth,
                            )[1];
                            final phone = student.studentInfo['studentPhone'].toString();

                            return TableRow(
                                children: [
                                buildTableCell((students.indexOf(student) + 1).toString()), // Use index from sorted list
                                buildTableCell(student.studentInfo['studentName'] ?? 'N/A'),
                                buildTableCell(levelint == 0 ? "0" : level),
                                buildTableCell(levelRint == 0 ? "0" : levelR),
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
                            );
                          }).toList();
                        }(),
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),

        ],
      ),
    ),
  ),
),

          if (_recapLoading)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x33000000),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),

        ],
      ),
    ),
  );
  
}

}
