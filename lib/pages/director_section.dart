
import 'package:flutter/material.dart';
import '../static_classes.dart';
import '../common_functions.dart';
import 'supervisor_detailedsection.dart';

import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';

class DirSectionsPage extends StatefulWidget {
  final String directorName;
  final Director director;

  const DirSectionsPage({
    super.key,
    required this.directorName,
    required this.director,
  });

  @override
  _DirSectionsPageState createState() => _DirSectionsPageState();
}

class _DirSectionsPageState extends State<DirSectionsPage> {

  // List<Teacher> teachersList = [];
  TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
  String selectedGender = 'all';
  List<Teacher> filteredTeachers = [];
  ScrollController _scrollController = ScrollController();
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


    filteredTeachers = widget.director.supervisorsList
    .expand((supervisor) => supervisor.teachersList ) // Ensure it's a list of Teachers
    .where((teacher) => teacherVisibleForGenderFilter(teacher, selectedGender))
    .toList();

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
                   
                       

          // Page content
          Positioned(
            left: 0,
            right: 0,
            top: 80, // Fixed at the top
            child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical : 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // title
                  Center(
                      child: Text(
                        "الحلقات", // Title in Arabic
                        style: const TextStyle(
                          fontSize: 26, // Slightly larger font
                          fontWeight: FontWeight.bold, // Bold text for emphasis
                          color: Color(0xFF00796B), // Teal color for consistency
                        ),
                      ),
                    ),    
                  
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
                      _filterSectionsDirector("", selectedBranch);

                    });
                  }
                },
              ),
            ),
          ),
        ),
                    
                  ),
                  SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _genderChip('الكل', 'all'),
                      const SizedBox(width: 8),
                      _genderChip('ذكور', 'ذكر'),
                      const SizedBox(width: 8),
                      _genderChip('إناث', 'أنثى'),
                    ],
                  ),
                  SizedBox(height: 10),

                  // Search Bar
                  Center(
                    child: SizedBox(
                      width: 300, // Set the desired width
                      height: 40, // Set the desired height
                      child: TextField(
                        controller: _searchController,
                        onChanged: (query){
                          setState(() {
                            _filterSectionsDirector(query, selectedBranch);
                          });
                          }, // Call filter function on text change
                        decoration: InputDecoration(
                          hintText: "ابحث", // "Search for section or teacher"
                          prefixIcon: Icon(Icons.search, color: Colors.grey),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25.0),
                            //borderSide: BorderSide(color: Colors.grey),
                          ),
                          filled: true,
                          fillColor: Colors.transparent, // Ensure it's visible
                          contentPadding: EdgeInsets.symmetric(vertical: 10.0, horizontal: 15.0), // Padding adjustments
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 10),

                  // Sections widgets
                   SizedBox(
                      height: MediaQuery.of(context).size.height-250, // Adjust height dynamically based on the screen size
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 0.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Scrollable vertical container with teacher widgets
                              Column(
                                children: filteredTeachers.map((teacher) {
                                  // Find the supervisor associated with this teacher
                                  Supervisor? teacherSupervisor = widget.director.supervisorsList.firstWhere(
                                    (supervisor) => supervisor.teachersList.contains(teacher),
                                    orElse: () =>  Supervisor(
                                                    supervisorInfo: {'branchName': 'N/A', 'supervisorName': 'N/A'},
                                                    teachersList: [],
                                                  ), // Handle case where no supervisor is found
                                  );

                                  return GestureDetector(
                                    onTap: () {
                                          if (teacher.teacherInfo['sectionName']!=null){
                                          Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => SupDetailedSectionPage(
                                            supervisorName: teacherSupervisor.supervisorInfo['supervisorName'] ?? "N/A", 
                                            supervisor: teacherSupervisor, // Pass correct supervisor
                                            branch: teacherSupervisor.supervisorInfo['branchName']?.toString(),
                                            sectionName : teacher.teacherInfo['sectionName'],
                                            teacherName : teacher.teacherInfo['teacherName'],
                                            directorName: widget.directorName,
                                            usertype: "director",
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
                
                ],
              ),
            ),
            ),

            ),

        ],
      ),
    ),
  );
  
}

void _filterSectionsDirector(String query, selectedBranch) {
  setState(() {
    // Combine all teachers from all supervisors into a single list
    filteredTeachers = widget.director.supervisorsList
        .expand<Teacher>((supervisor) { // Explicitly specify the type as Teacher
          // Filter supervisors by selectedBranch
          if (selectedBranch == "All" ||
              supervisor.supervisorInfo['branchName'] == selectedBranch) {
            return supervisor.teachersList;
          } else {
            return <Teacher>[]; // Return an empty list of type Teacher
          }
        })
        .where((teacher) {
          if (!teacherVisibleForGenderFilter(teacher, selectedGender)) {
            return false;
          }
          // Filter teachers by the search query
          String sectionName = teacher.teacherInfo['sectionName'] ?? '';
          String teacherName = teacher.teacherInfo['teacherName'] ?? '';
          return sectionName.contains(query) || teacherName.contains(query);
        })
        .toList();
  });
}

  Widget _genderChip(String label, String value) {
    final selected = selectedGender == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          selectedGender = value;
          _filterSectionsDirector(_searchController.text, selectedBranch);
        });
      },
      selectedColor: const Color(0xFF00796B),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.w600,
      ),
    );
  }
  
}
