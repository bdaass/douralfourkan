
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../SQLITE.dart';
import '../web.dart';
import 'director_statistics.dart';
import 'director_toplist.dart';
import 'director_section.dart';
import 'director_badlist.dart';
import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';
import '../widget/supervisor_card.dart';

class DirectorPage extends StatefulWidget {
  final String directorName;
  const DirectorPage({
    super.key,
    required this.directorName,
  });

  @override
  _DirectorPageState createState() => _DirectorPageState();
}

class _DirectorPageState extends State<DirectorPage> {
  Map<String, dynamic> studentInfo = {};
  Map<String, dynamic> supervisorInfo = {};
  Map<String, dynamic> directorInfo = {};

  List <String> studentsNames = [];
  List <Student> studentsList = [];
  List <Teacher> teachersList = [];
  List <Supervisor> supervisorsList = [];
    DateTime? lastUpdateTime;
    Timer? updateTimer;
    String lastUpdateString = "...";
    

  late Director _director = Director(directorInfo: {}, supervisorsList: []);

  bool _isLoading = false; // To track loading sta


  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "director";
    globalcurrentusername = widget.directorName;
        _initializeLastUpdate(); // LASTUPDATE
    enableOfflinePersistence();
    _initializeDirectorData();
  }


  @override
  void dispose() {
        updateTimer?.cancel(); // Stop the timer when the screen is destroyed

    super.dispose();
  }

  Future<void> _initializeDirectorData() async {
    try {
      Director director = Director(supervisorsList: supervisorsList, directorInfo: directorInfo);
      if (!kIsWeb){
       director = await _getDirectorDataFromLocalDatabase();
      }

      if (director.supervisorsList == [] || director.supervisorsList.isEmpty) {
          setState(() {
            _isLoading = true; // Show loading spinner
          });
          director = await downloadDirectorDatabase();
          if ( director.supervisorsList.isEmpty) {
            showToast("حدث خطأ");
            Navigator.pop(context);
            setState(() {
            _isLoading = false; // Show loading spinner
          });
            return;
          }
          _refreshAndRestartTimer();

      }
      

      // Update state with retrieved data
      setState(() {
        _director = director;         
      });
      
      
    } catch (e) {
      showToast("خطأ في تحديث البيانات: $e");
    }finally {
      setState(() {
        _isLoading = false; // Hide loading spinner
      });
    }
  }

// LAST update
  Future<void> _initializeLastUpdate() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // Ensure we get the latest value

    String? lastUpdateStr = prefs.getString("lastUpdate");
    lastUpdateTime = lastUpdateStr != null ? DateTime.tryParse(lastUpdateStr) : DateTime.now();

    setState(() {
      lastUpdateString = getTimeDifference(lastUpdateTime!);
    });

    _startTimer();
  }
  Future<void> _refreshAndRestartTimer() async {

    SharedPreferences prefs = await SharedPreferences.getInstance();
    lastUpdateTime = DateTime.now(); // Reset last update to NOW
    String newTimestamp = lastUpdateTime!.toIso8601String();

    // Save the new timestamp in SharedPreferences
    await prefs.setString("lastUpdate", newTimestamp);
    await prefs.reload(); // Ensure it's stored correctly

    setState(() {
      lastUpdateString = "Now"; // Reset UI immediately
    });

    _startTimer(); // Restart the timer from 0
  }
  void _startTimer() {
    updateTimer?.cancel(); // Stop any existing timer

    updateTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (!mounted || lastUpdateTime == null) {
        timer.cancel();
        return;
      }

      setState(() {
        lastUpdateString = getTimeDifference(lastUpdateTime!);
      });
    });
  }

Future<Director> _getDirectorDataFromLocalDatabase() async {
  Director directornull = Director(directorInfo: {}, supervisorsList: []);

  try {
    // Fetch director info from SQLite
    final List<Map<String, dynamic>> directorInfoList = await sqlDatabaseHelper.getDirectorInfo();
    
    if (directorInfoList.isEmpty) {
      //showToast("Director not found in the local database.");
      return directornull;
    }

    // Extract director details
    final directorInfo = {
      'directorID': directorInfoList.first["directorID"] ?? '',
      'directorName': directorInfoList.first["directorName"] ?? '',
    };

    // Fetch all supervisors under this director
    final List<Map<String, dynamic>> supervisorsInfo = await sqlDatabaseHelper.getSupervisorsByDirectorID(directorInfo['directorID']);

    List<Supervisor> supervisorsList = [];

    for (var supervisorData in supervisorsInfo) {
      final supervisorInfo = {
        'supervisorID': supervisorData["supervisorID"] ?? '',
        'supervisorName': supervisorData["supervisorName"] ?? '',
        'branchName': supervisorData["branchName"] ?? '',
      };

      // Fetch all sections under this supervisor
      final List<Map<String, dynamic>> sectionsInfo = await sqlDatabaseHelper.getSectionsBySupervisorID(supervisorInfo['supervisorID']);

      List<Teacher> teachersList = [];

      for (var section in sectionsInfo) {
        final String sectionName = section['sectionName'] ?? '';

        // Fetch teachers assigned to this section
        final List<Map<String, dynamic>> teachersInSection = await sqlDatabaseHelper.getTeachersBySection(sectionName);

        for (var teacherData in teachersInSection) {
          final teacherInfo = {
            'teacherID': teacherData["teacherID"] ?? '',
            'teacherName': teacherData["teacherName"] ?? 'Unknown',
            'teacherGender': teacherData["teacherGender"] ?? 'Unknown',
            'sectionName': sectionName,
          };

          // Fetch student names and details for this teacher
          List<String> studentsNames = await sqlDatabaseHelper.getstudentsNAMES(sectionName);
          List<Student> studentsList = await sqlDatabaseHelper.getStudentsforsupervisor(sectionName);

          // Add teacher to the list
          teachersList.add(Teacher(
            teacherInfo: teacherInfo,
            studentsNames: studentsNames,
            studentsList: studentsList,
          ));
        }
      }

      // Add supervisor with their teachers to the supervisors list
      supervisorsList.add(Supervisor(
        teachersList: teachersList,
        supervisorInfo: supervisorInfo,
      ));
    }

    // Return director data with supervisors and teachers
    return Director(directorInfo: directorInfo, supervisorsList: supervisorsList);
  } catch (e) {
    showToast('Error fetching director data from local database: $e');
    log('Error fetching director data from local database: $e');

    return directornull;
  }
}

    @override
  Widget build(BuildContext context) {
    double widgetWidth = 130;
    double widgetHeight = 130;

    return  ResponsiveScaffold(
      body:  WillPopScope(
      onWillPop: () async {
        return await showLogoutConfirmation("studentid") ?? false;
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
                          showBackArrow: false, // Set to true if you want the back arrow
                          onBackPressed: () {
                            Navigator.of(context).pop(); // Navigate back to the previous screen
                          },
                          showMenu: true, // Set to true if you want the menu
                        ),
                        const SizedBox(height: 10), // Space for card overlap
                      ],
                    ), 
                    // director Card
                    SupervisorCard(
                            supervisorName: "",
                            directorName: widget.directorName,
                            userType: globalcurrentusertype, // "supervisor" or "director"
                            currentUserBranch: globalcurrentuserbranch, // Branch of the supervisor
                          ),        
           
            // Page Content
            Padding(
              padding: const EdgeInsets.only(top: 210),
              child: Column(
                children: [
                      // Update Button Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.sync,
                        size: 40.0,
                        color: Colors.blue,
                      ),
                      onPressed: () async {
                        try {
                          showLoadingDialog(context);

                          Director directorInformation = await downloadDirectorDatabase();
                          
                          log("$directorInformation");
                          
                          setState(() {
                            _director = directorInformation;
                          });
                                   // Show success message after data update
                          Navigator.pop(context);
                          _refreshAndRestartTimer();

                          showToast("تم تحديث البيانات");
                        } catch (e) {
                        showToast("هناك خطأ: $e");
                        log("هناك خطأ: $e");
                        Navigator.pop(context);


                        }
                      },
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: 5.0),
                      child: Text(
                      "آخر تحديث : $lastUpdateString", // Replace this with the dynamic text as needed
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 15.0,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
             
                  // First Row of Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        buildCardButton(
                          context,
                          icon: const Icon(Icons.bar_chart, color: Colors.teal, size: 50),
                          label: "إحصائيات عامة",
                          width: widgetWidth,
                          height: widgetHeight,
                          iconSize: 50,
                          onPressed: () {
                          //showToast("KL = ${_director.directorInfo}");

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DirStatisticsPage(
                                directorName: widget.directorName.isNotEmpty
                              ? widget.directorName
                              : "No name available",
                                director : _director, // Available in the widget
                              ),
                            ),
                          );
                          
                          },
                        ),
                        const SizedBox(width: 10),
                        buildCardButton(
                          context,
                          icon: const Icon(Icons.workspace_premium, color: Color.fromARGB(255, 255, 208, 0), size: 50),
                          label: "الأوائل",
                          width: widgetWidth,
                          height: widgetHeight,
                          iconSize: 50,
                          onPressed: () {
                            Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DirTOPPage(
                                directorName: widget.directorName.isNotEmpty
                              ? widget.directorName
                              : "No name available",
                                director : _director, // Available in the widget
                              ),
                            ),
                          );
                          },
                        ),
                      ],
                    ),
                  ),
                  // Second Row of Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
                    child : Center(
                      child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        buildCardButton(
                          context,
                          icon: const Icon(Icons.people, color: Color.fromARGB(255, 21, 171, 230), size: 50),
                          label: "الحلقات",
                          width: widgetWidth,
                          height: widgetHeight,
                          iconSize: 50,
                          onPressed: () {
                               Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DirSectionsPage(
                                directorName: widget.directorName.isNotEmpty
                              ? widget.directorName
                              : "No name available",
                                director : _director, // Available in the widget
                              ),
                            ),
                          );
                          },
                        ),
                        const SizedBox(width: 10),
                        buildCardButton(
                          context,
                          icon: const Icon(Icons.warning, color: Color.fromARGB(255, 248, 0, 0), size: 50),
                          label: "الغياب والتقصير",
                          width: widgetWidth,
                          height: widgetHeight,
                          iconSize: 50,
                          onPressed: () {
                            
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => DirBadlistPage(
                                    directorName : widget.directorName, // Available in the widget
                                    director : _director,
                                  ),
                                ),
                              );
                              
                          },
                        ),
                      ],
                    ),
                    ),
                  
                  ),
                   
            
                ],
              ),
            ),
          
                // Loading               
                  if (_isLoading)
                          Container(
                            color: Colors.black.withOpacity(0.5), // Semi-transparent background
                            child: Center(
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                          ),

],
        ),
      ),
    ),
    );
  }

}
