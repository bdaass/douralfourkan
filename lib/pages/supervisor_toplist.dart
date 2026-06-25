import 'package:flutter/material.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';
import '../widget/supervisor_card.dart';
import 'package:flutter/material.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import '../widget/supervisor_card.dart';

import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';
import 'package:excel/excel.dart' as xls;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';



import 'dart:io';

class SupTOPPage extends StatefulWidget {
  final String supervisorName;
  final Supervisor supervisor;

  const SupTOPPage({
    super.key,
    required this.supervisorName,
    required this.supervisor,
  });

  @override
  _SupTOPPageState createState() => _SupTOPPageState();
}

class _SupTOPPageState extends State<SupTOPPage> {

  List<Teacher> teachersList = [];

  TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
String selectedMonth = getArabicMonths()[DateTime.now().month - 1]; // Current month in Arabic
String selectedYear = DateTime.now().year.toString(); // Current year

  @override
  void initState() {
    super.initState();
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
          // topmenu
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
        Icons.workspace_premium, // Replace with your desired icon
        color: Color(0xFFFFD700), // Gold color
        size: 30, // Adjust the size as needed
      ),
      SizedBox(width: 8), // Space between the icon and text
      Text(
        "الأوائل", // Title in Arabic
        style: const TextStyle(
          fontSize: 26, // Slightly larger font
          fontWeight: FontWeight.bold, // Bold text for emphasis
          color: Color(0xFF00796B), // Teal color for consistency
        ),
      ),
            SizedBox(width: 8), // Space between the icon and text

        Icon(
        Icons.workspace_premium, // Replace with your desired icon
        color: Color(0xFFFFD700), // Gold color
        size: 30, // Adjust the size as needed
      ),
    ],
  ),
),

          const SizedBox(height: 10), // Space between the title and the row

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
    height: 525, // Fixed height for the table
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
          6: FixedColumnWidth(100),  // Fixed width for the seventh column (الهاتف)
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
              buildTableHeader("المستوى"),
              buildTableHeader("اسم المعلم"),
              buildTableHeader("اسم الحلقة"),
              buildTableHeader("العمر"),
              buildTableHeader("الهاتف"),
            ],
          ),
          // Table data rows with search filter, sorting, and selected month/year applied
          ...() {
            // Combine all students into a single list
            final students = widget.supervisor.teachersList
                .expand((teacher) => teacher.studentsList)
                .where((student) {
                  // Filter students by the search query
                  String studentName = student.studentInfo['studentName']?.toString() ?? '';
                  String teacherName = student.studentInfo['teacherName']?.toString() ?? '';
                  String sectionName = student.studentInfo['sectionName']?.toString() ?? '';

                  bool matchesSearchQuery = studentName.contains(searchQuery) ||
                      teacherName.contains(searchQuery) ||
                      sectionName.contains(searchQuery);

                  return matchesSearchQuery;
                })
                .toList();

            // Sort the list by level in descending order, filtered by selected month/year
          
               students.sort((a, b) => 
                  recap2levels(
                    b.studentRecap,
                    selectedYear: selectedYear,
                    selectedMonth: selectedMonth,
                  
                )[0].compareTo(
                 
                    recap2levels(
                      a.studentRecap,
                      selectedYear: selectedYear,
                      selectedMonth: selectedMonth,
                    )[0],
                  
                ));


            // Map the sorted list to table rows
            return students.take(20).map((student) {
                                          final phone = student.studentInfo['studentPhone'].toString();

              return TableRow(
                children: [
                  buildTableCell((students.indexOf(student) + 1).toString()), // Use index from sorted list
                  buildTableCell(student.studentInfo['studentName'] ?? 'N/A'),
                  buildTableCell(
                    pagesToJiz2(
                      recap2levels(
                        student.studentRecap,
                        selectedYear: selectedYear,
                        selectedMonth: selectedMonth,
                      )[0],
                    ).toString(),
                  ), // Use calculated pages for the level column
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
  ),
   );
}

Future<void> exportExcel() async {
  try {
    final excel = xls.Excel.createExcel();
    final sheet = excel['Feuille1'];

    // Ajouter l'en-tête
    sheet.appendRow([
      'رقم',
      'الاسم',
      'المستوى',
      'اسم الأستاذ',
      'اسم الحلقة',
      'العمر',
    ]);

    // Collecter et filtrer les étudiants comme dans le tableau
    final students = widget.supervisor.teachersList
            .expand((teacher) => teacher.studentsList.map((student) => {
                  'student': student,
                  'branchName': widget.supervisor.supervisorInfo['branchName'] ?? '',
                })).where((data) {
          final student = data['student'] as Student;
          String studentName = student.studentInfo['studentName']?.toString() ?? '';
          String teacherName = student.studentInfo['teacherName']?.toString() ?? '';
          String sectionName = student.studentInfo['sectionName']?.toString() ?? '';

          bool matchesSearch = studentName.contains(searchQuery) ||
              teacherName.contains(searchQuery) ||
              sectionName.contains(searchQuery);

          return matchesSearch;
        })
        .toList();

    // Trier les étudiants par niveau
    students.sort((a, b) {
      final sA = a['student'] as Student;
      final sB = b['student'] as Student;

      final levelA = recap2levels(sA.studentRecap, selectedYear: selectedYear, selectedMonth: selectedMonth)[0];
      final levelB = recap2levels(sB.studentRecap, selectedYear: selectedYear, selectedMonth: selectedMonth)[0];

      return levelB.compareTo(levelA); // ordre décroissant
    });

    // Ajouter les lignes
    for (int index = 0; index < students.length; index++) {
      final data = students[index];
      final student = data['student'] as Student;
      final level = recap2levels(student.studentRecap, selectedYear: selectedYear, selectedMonth: selectedMonth)[0];
      final niveau = pagesToJiz2(level).toString();
      final age = calculateAge(student.studentInfo['birthday']).toString();

      sheet.appendRow([
        (index + 1).toString(),
        student.studentInfo['studentName'] ?? '',
        niveau,
        student.studentInfo['teacherName'] ?? '',
        student.studentInfo['sectionName'] ?? '',
        age,
      ]);
    }

    // Enregistrer le fichier
    final directory = await getExternalStorageDirectory();
    if (directory == null) {
      showToast("❌ Impossible d'accéder au stockage");
      return;
    }

    final path = '${directory.path}/statistiques_étudiants.xlsx';
    final file = File(path)..createSync(recursive: true);
    file.writeAsBytesSync(excel.encode()!);

    showToast("✅ Fichier exporté : $path");

    await Share.shareXFiles([XFile(file.path)], text: 'Statistiques des étudiants 📄');
  } catch (e) {
    showToast("❌ Erreur lors de l’export : $e");
  }
}

}
