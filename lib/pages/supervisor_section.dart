
import 'package:flutter/material.dart';
// import 'dart:developer';
import '../static_classes.dart';
import '../common_functions.dart';
import 'supervisor_detailedsection.dart';
import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';

class SupSectionsPage extends StatefulWidget {
  final String supervisorName;
  final Supervisor supervisor;
  final String branch;

  const SupSectionsPage({
    super.key,
    required this.supervisorName,
    required this.supervisor,
    required this.branch,
  });

  @override
  _SupSectionsPageState createState() => _SupSectionsPageState();
}

class _SupSectionsPageState extends State<SupSectionsPage> {

  // List<Teacher> teachersList = [];
  TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
  String selectedGender = 'all';
  List<Teacher> filteredTeachers = [];
  ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
        filteredTeachers = widget.supervisor.teachersList; 
        //log("${ widget.supervisor.teachersList[0].teacherInfo}");
   }

  @override
  void dispose() {
    // Don't forget to dispose of the controller when the widget is disposed
    _scrollController.dispose();
    super.dispose();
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
               // Main Column
      
      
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




          // Title
          Positioned(
            left: 0,
            right: 0,
            top: 100, // Fixed at the top
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Center(
                child: Text(
                  "الحلقات", // Title in Arabic
                  style: const TextStyle(
                    fontSize: 26, // Slightly larger font
                    fontWeight: FontWeight.bold, // Bold text for emphasis
                    color: Color(0xFF00796B), // Teal color for consistency
                  ),
                ),
              ),
            ),
          ),
          
  // Gender filter chips
Positioned(
  left: 0,
  right: 0,
  top: 145,
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20.0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _genderChip('الكل', 'all'),
        const SizedBox(width: 8),
        _genderChip('ذكور', 'ذكر'),
        const SizedBox(width: 8),
        _genderChip('إناث', 'أنثى'),
      ],
    ),
  ),
),

  // Search Bar
Positioned(
  left: 0,
  right: 0,
  top: 190, // Positioned below the gender filter
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20.0),
    child: Container(
      height: 40.0, // Limit the height to 40
      child: TextField(
        controller: _searchController,
        onChanged: _filterTeachers, // Call filter function on text change
        decoration: InputDecoration(
          hintText: "ابحث", // "Search for section or teacher"
          prefixIcon: Icon(Icons.search, color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25.0),
            borderSide: BorderSide(color: Colors.grey),
          ),
          filled: true,
          fillColor: const Color.fromARGB(0, 255, 255, 255),
          contentPadding: EdgeInsets.symmetric(vertical: 10.0), // Vertically centers the hint text
        ),
      ),
    ),
  ),
),



          // Sections widgets
          Positioned(
            left: 0,
            right: 0,
            top: 240, // Positioned below the search bar
            child: Container(
              height: MediaQuery.of(context).size.height - 240, // Adjust height dynamically based on the screen size
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 0.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Scrollable vertical container with teacher widgets
                      Column(
                        children: filteredTeachers.map((teacher) {
                          return GestureDetector(
                            onTap: () {
                              if (teacher.teacherInfo['sectionName']!=null){
                              Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => SupDetailedSectionPage(
                                  supervisorName : widget.supervisorName, // Available in the widget
                                  supervisor : widget.supervisor,
                                  branch: widget.branch,
                                  sectionName : teacher.teacherInfo['sectionName'],
                                  teacherName : teacher.teacherInfo['teacherName'],
                                  directorName: "",
                                  usertype: "supervisor",
                                  genderFilter: selectedGender,
                                ),
                              ),
                            );
                              }
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 12.0),
                              padding: const EdgeInsets.all(16.0),
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(255, 236, 243, 243),
                                borderRadius: BorderRadius.circular(16.0),
                                border: Border.all(
                                  color: const Color.fromARGB(255, 1, 161, 148),
                                  width: 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 12.0,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Section Name
                                        Center(
                                          child: Text(
                                            teacher.teacherInfo['sectionName'] ?? "N/A",
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Color.fromARGB(255, 18, 117, 197),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            // Teacher Name
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  "اسم المعلم",
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                                Text(
                                                  teacher.teacherInfo['teacherName'] ?? 'N/A',
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                              ],
                                            ),

                                            // Students count
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  "عدد الطلاب",
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                                Text(
                                                  teacherStudentCountForGender(
                                                    teacher,
                                                    selectedGender,
                                                  ).toString(),
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.black87,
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
                          );
                        }).toList(),
            ),
          ],
        ),
      ),
    ),
  ),
),
        ],
      ),
    ),
  );
  
}

  Widget _genderChip(String label, String value) {
    final selected = selectedGender == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          selectedGender = value;
          _filterTeachers(_searchController.text);
        });
      },
      selectedColor: const Color(0xFF00796B),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  void _filterTeachers(String query) {
    setState(() {
      filteredTeachers = widget.supervisor.teachersList.where((teacher) {
        if (!teacherVisibleForGenderFilter(teacher, selectedGender)) {
          return false;
        }
        String sectionName = teacher.teacherInfo['sectionName'] ?? '';
        String teacherName = teacher.teacherInfo['teacherName'] ?? '';
        return sectionName.contains(query) || teacherName.contains(query);
      }).toList();

    });
  }
  
}
