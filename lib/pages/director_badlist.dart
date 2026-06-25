
import 'package:flutter/material.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../widget/supervisor_card.dart';

import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';


class DirBadlistPage extends StatefulWidget {
  final String directorName;
  final Director director;

  const DirBadlistPage({
    super.key,
    required this.directorName,
    required this.director,
  });

  @override
  _DirBadlistPageState createState() => _DirBadlistPageState();
}

class _DirBadlistPageState extends State<DirBadlistPage> {

  List<Teacher> teachersList = [];
  String selectedOption = "absence"; // Default selection

  TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
  String selectedMonth = getArabicMonths()[DateTime.now().month - 1]; // Current month in Arabic
  String selectedYear = DateTime.now().year.toString(); // Current year

  List<String> branchNames = [];
  String? selectedBranch = "All";

  @override
  void initState() {
    super.initState();
       // all branchesName
    for (var supervisor in widget.director.supervisorsList) {
      String branchName = supervisor.supervisorInfo['branchName'] as String? ?? 'Unknown';
      if (!branchNames.contains(branchName)) {
        branchNames.add(branchName);
      }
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
                 
                    

          // page content
          Positioned(
  left: 0,
  right: 0,
  top: 80,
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
                Icon(
                  Icons.warning, // Replace with your desired icon
                  color: Color.fromARGB(255, 248, 0, 0),
                  size: 30, // Adjust the size as needed
                ),
                SizedBox(width: 8), // Space between the icon and text
                Text(
                  "الغياب والتقصير", // Title in Arabic
                  style: const TextStyle(
                    fontSize: 20, // Slightly larger font
                    fontWeight: FontWeight.bold, // Bold text for emphasis
                    color: Color(0xFF00796B), // Teal color for consistency
                  ),
                ),
                      SizedBox(width: 8), // Space between the icon and text

                  Icon(
                  Icons.warning, // Replace with your desired icon
                  color: Color.fromARGB(255, 248, 0, 0),
                  size: 30, // Adjust the size as needed
                ),
              ],
            ),
          ),
          const SizedBox(height: 10), 
          
          // Dropdown for branches
          Center(
          child :Container(
          padding: const EdgeInsets.symmetric(horizontal: 15.0),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(color: Colors.grey[400]!),
          ),
          child: DropdownButtonHideUnderline(
            child: IntrinsicWidth( // Ensures the dropdown width adapts to the content
              child: DropdownButton<String>(
                isExpanded: true, // Ensures the dropdown button expands to fill the available width
                value: selectedBranch,
                items: [
                  DropdownMenuItem<String>(
                    value: "All",
                    child: Center( // Centers the text
                      child: Text("كل الفروع", style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  ...branchNames.map((branch) {
                    return DropdownMenuItem<String>(
                      value: branch,
                      child: Center( // Centers the text
                        child: Text(branch, style: TextStyle(fontSize: 16)),
                      ),
                    );
                  }).toList(),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      selectedBranch = value;
                      // _filterSectionsDirector("", selectedBranch);

                    });
                  }
                },
              ),
            ),
          ),
        ),
                    
                  ),
                  
          SizedBox(height: 10),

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
            
          // Search bar
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 5.0), // Adjust padding around the search bar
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

        // Search bar and table layout for abcense
        if (selectedOption == "absence")
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

          SingleChildScrollView(
            scrollDirection: Axis.horizontal, // Enable horizontal scrolling
            child: Container(
              height: 440, // Fixed height for the table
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
                    2: FixedColumnWidth(100), // Fixed width for the third column (الغياب)
                    3: FixedColumnWidth(100), // Fixed width for the second column (الفرع)
                    4: FixedColumnWidth(150), // Fixed width for the fourth column (اسم المعلم)
                    5: FixedColumnWidth(150), // Fixed width for the fifth column (اسم الحلقة)
                    6: FixedColumnWidth(80),  // Fixed width for the sixth column (العمر)
                    7: FixedColumnWidth(100),  // Fixed width for the sixth column (phone)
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
                        buildTableHeader("الفرع"),
                        buildTableHeader("اسم المعلم"),
                        buildTableHeader("اسم الحلقة"),
                        buildTableHeader("العمر"),
                        buildTableHeader("الهاتف"),
                      ],
                    ),
                    // Table data rows with search filter, sorting, and selected month/year applied
          ...() {
            // Combine all students from all supervisors into a single list while keeping supervisor reference
            final students = widget.director.supervisorsList
                .expand((supervisor) => supervisor.teachersList
                    .expand((teacher) => teacher.studentsList.map((student) => {
                          'student': student,
                          'branchName': supervisor.supervisorInfo['branchName'] ?? 'N/A' // Keep branchName from supervisor
                        })))
                .where((entry) {
                  final student = entry['student'];
                  final branchName = entry['branchName']; // Get branch name from supervisor

                  // Apply branch filtering
                  if (selectedBranch != "All" && branchName != selectedBranch) {
                    return false; // Skip students not in the selected branch
                  }

                  // Apply search query filtering
                  String studentName = student.studentInfo['studentName']?.toString() ?? '';
                  String teacherName = student.studentInfo['teacherName']?.toString() ?? '';
                  String sectionName = student.studentInfo['sectionName']?.toString() ?? '';

                  return studentName.contains(searchQuery) ||
                      teacherName.contains(searchQuery) ||
                      sectionName.contains(searchQuery);
                })
                .toList();

            // Sort students by descending absences count
            students.sort((a, b) {
              List<int> absenceStatsA = recap2absence(
                a['student'].studentRecap,
                selectedYear: selectedYear,
                selectedMonth: selectedMonth,
              );
              List<int> absenceStatsB = recap2absence(
                b['student'].studentRecap,
                selectedYear: selectedYear,
                selectedMonth: selectedMonth,
              );
              return absenceStatsB[0].compareTo(absenceStatsA[0]); // Sorting in descending order
            });

            // Map the sorted list to table rows
            return students.take(100).map((entry) {
              final student = entry['student'];
              final branchName = entry['branchName']; // Correctly get branchName from supervisor

              // Get the total absence and presence
              List<int> absenceStats = recap2absence(
                student.studentRecap,
                selectedYear: selectedYear,
                selectedMonth: selectedMonth,
              );

              // Get the percentage flag (1 if Absence > 50% of A+P, otherwise 0)
              int percentageFlag = absenceStats[2];

              // If percentageFlag is 1, set the row color to red
              Color rowColor = percentageFlag == 1 ? Colors.red[100]! : Colors.transparent;
                            final phone = student.studentInfo['studentPhone'].toString();

              return TableRow(
                decoration: BoxDecoration(
                  color: rowColor, // Set the row color based on percentageFlag
                ),
                children: [
                  buildTableCell((students.indexOf(entry) + 1).toString()), // Use index from sorted list
                  buildTableCell(student.studentInfo['studentName'] ?? 'N/A'),
                  buildTableCell("${absenceStats[0]} / ${absenceStats[1]}"), // Absence / A+P
                  buildTableCell(branchName), // Correctly display Branch Name from supervisor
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

      SingleChildScrollView(
        scrollDirection: Axis.horizontal, // Enable horizontal scrolling
        child: Container(
          height: 440, // Fixed height for the table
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
                2: FixedColumnWidth(100), // Fixed width for the third column (الحفظ)
                3: FixedColumnWidth(100), // Fixed width for the third column (revision)
                4: FixedColumnWidth(100), // Fixed width for the second column (الفرع)
                5: FixedColumnWidth(150), // Fixed width for the fourth column (اسم المعلم)
                6: FixedColumnWidth(150), // Fixed width for the fifth column (اسم الحلقة)
                7: FixedColumnWidth(80),  // Fixed width for the sixth column (العمر)
                8: FixedColumnWidth(100),  // Fixed width for the sixth column (phone)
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
                    buildTableHeader("الفرع"),
                    buildTableHeader("اسم المعلم"),
                    buildTableHeader("اسم الحلقة"),
                    buildTableHeader("العمر"),
                    buildTableHeader("الهاتف"),
                  ],
                ),
                // Table data rows with search filter, sorting, and selected month/year applied
        
              ...() {
  // Combine all students from all supervisors into a single list while keeping supervisor reference
  final students = widget.director.supervisorsList
      .expand((supervisor) => supervisor.teachersList
          .expand((teacher) => teacher.studentsList.map((student) => {
                'student': student,
                'branchName': supervisor.supervisorInfo['branchName'] ?? 'N/A' // Keep branchName from supervisor
              })))
      .where((entry) {
        final student = entry['student'];
        final branchName = entry['branchName']; // Get branch name from supervisor

        // Apply branch filtering
        if (selectedBranch != "All" && branchName != selectedBranch) {
          return false; // Skip students not in the selected branch
        }

        // Apply search query filtering
        String studentName = student.studentInfo['studentName']?.toString() ?? '';
        String teacherName = student.studentInfo['teacherName']?.toString() ?? '';
        String sectionName = student.studentInfo['sectionName']?.toString() ?? '';

        return studentName.contains(searchQuery) ||
            teacherName.contains(searchQuery) ||
            sectionName.contains(searchQuery);
      })
      .toList();

  // Sort students by level (ascending order)
  students.sort((a, b) => 
                  recap2levels(a['student'].studentRecap, selectedYear: selectedYear, selectedMonth: selectedMonth)
                      .fold(0, (sum, element) => sum + element)
                      .compareTo(
                    recap2levels(b['student'].studentRecap, selectedYear: selectedYear, selectedMonth: selectedMonth)
                        .fold(0, (sum, element) => sum + element)
                  )
                );

  // Map the sorted list to table rows
  return students.take(100).map((entry) {
    final student = entry['student'];
    final branchName = entry['branchName']; // Correctly get branchName from supervisor

    // Get the level (number of pages) and handle null or empty levels
    final level = pagesToJiz2(
      recap2levels(
        student.studentRecap,
        selectedYear: selectedYear,
        selectedMonth: selectedMonth,
      )[0],
    );
    final levelInt = recap2levels(
      student.studentRecap,
      selectedYear: selectedYear,
      selectedMonth: selectedMonth,
    )[0];

    // Check if the level is null or empty, and set it to 0 if necessary
    final levelOrZero = ( level == 0) ? 0 : level;
    final levelOrZeroint = (levelInt == 0) ? 0 : levelInt;
    // REVISION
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
                    
                    // Check if the level is null or empty, and set it to 0 if necessary
                    final levelROrZero = ( levelR == 0) ? 0 : levelR;
                    final levelROrZeroint = ( levelRint == 0) ? 0 : levelRint;
                    // Define the row color condition for levels less than 2
                    final rowColor = ((levelOrZeroint < 2) && (levelROrZeroint < 5) ) ? Colors.red[100] : Colors.transparent;
                            final phone = student.studentInfo['studentPhone'].toString();

    // Define the row color condition for levels less than 2

    return TableRow(
      decoration: BoxDecoration(
        color: rowColor, // Set row color if level is less than 2
      ),
      children: [
        buildTableCell((students.indexOf(entry) + 1).toString()), // Use index from sorted list
        buildTableCell(student.studentInfo['studentName'] ?? 'N/A'),
        buildTableCell(levelOrZeroint == 0 ? "0" : levelOrZero.toString()), // Use calculated level (or 0)
        buildTableCell(levelROrZeroint == 0 ? "0" : levelROrZero.toString()), // Use calculated level (or 0)

        buildTableCell(branchName), // Correctly display Branch Name from supervisor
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

]
        ,
      ),
    ),
  ),
),




        ],
      ),
    ),
  );
  
}

}
