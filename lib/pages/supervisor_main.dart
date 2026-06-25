import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../SQLITE.dart';
import '../web.dart';
import 'supervisor_statistics.dart';
import 'supervisor_toplist.dart';
import 'supervisor_badlist.dart';
import 'supervisor_pending_requests.dart';
import 'supervisor_section.dart';
import 'modify_password.dart';
import '../student_request_service.dart';
import '../widget/supervisor_topmenu.dart';

class SupervisorPage extends StatefulWidget {
  final String supervisorName;
  final String branch;
  const SupervisorPage({
    super.key,
    required this.supervisorName,
    required this.branch,
  });

  @override
  _SupervisorPageState createState() => _SupervisorPageState();
}

class _SupervisorPageState extends State<SupervisorPage> {
  Map<String, dynamic> studentInfo = {};
  Map<String, dynamic> supervisorInfo = {};

  List <String> studentsNames = [];
  List<Student> studentsList = [];
  List<Teacher> teachersList = [];

  late Supervisor _supervisor = Supervisor(teachersList: teachersList, supervisorInfo : supervisorInfo);
  bool _isLoading = false; // To track loading sta

    DateTime? lastUpdateTime;
    Timer? updateTimer;
    String lastUpdateString = "...";
    
  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "supervisor";

    globalcurrentuserbranch = widget.branch;
    globalcurrentusername = widget.supervisorName;
    _initializeLastUpdate();

    enableOfflinePersistence();
    _initializeSupervisorData();
  }


  @override
  void dispose() {
    updateTimer?.cancel(); // Stop the timer when the screen is destroyed

    super.dispose();
  }

  Future<void> _initializeSupervisorData() async {
    try {
      Map<String, dynamic>? supervisorInformation = {};
      if (!kIsWeb){
       supervisorInformation = await _getSupervisorDataFromLocalDatabase();
      }
      if (supervisorInformation == null || supervisorInformation.isEmpty) {
          setState(() {
            _isLoading = true; // Show loading spinner
          });
          supervisorInformation = await downloadSupervisorDatabase();

          if ( supervisorInformation.isEmpty) {
            showToast("حدث خطأ");
            return;
          }
                     _refreshAndRestartTimer();

      }

      // Update state with retrieved data
      setState(() {
        _supervisor = Supervisor(
          teachersList: supervisorInformation?['teachersList'] ?? [],
          supervisorInfo : supervisorInformation?['supervisorInfo'],
         );
      });
      
    } catch (e) {
      showToast("خطأ في تحديث البيانات: $e");
    }finally {
      setState(() {
        _isLoading = false; // Hide loading spinner
      });
    }
  }

  Future<Map<String, dynamic>?> _getSupervisorDataFromLocalDatabase() async {

    try {
      // Fetch supervisor info from SQLite
      final List<Map<String, dynamic>> supervisorInfoList = await sqlDatabaseHelper.getSupervisorInfo();

      if (supervisorInfoList.isEmpty) {
        //showToast("Supervisor not found in the local database.");
        return null;
      }

      final supervisorInfo = {
        'supervisorID': supervisorInfoList.first["supervisorID"] ?? '',
        'supervisorName': supervisorInfoList.first["supervisorName"] ?? '',
        'directorID': supervisorInfoList.first["directorID"] ?? '',
      };

      // Fetch all sections under this supervisor
      final List<Map<String, dynamic>> sectionsInfo = await sqlDatabaseHelper.getSectionsBySupervisorID(supervisorInfo['supervisorID']);

      List<Teacher> teachersList = [];

      for (var section in sectionsInfo) {
        final String sectionName = section['sectionName'] ?? '';

        // Fetch teacher info for this section
        final List<Map<String, dynamic>> teachersInSection = await sqlDatabaseHelper.getTeachersBySection(sectionName);

        for (var teacherData in teachersInSection) {
          final teacherInfo = {
            'teacherID': teacherData["teacherID"] ?? '',
            'teacherName': teacherData["teacherName"] ?? 'Unknown',
            'teacherGender': teacherData["teacherGender"] ?? 'Unknown',
            'sectionName': sectionName,
          };

          // Fetch students names and details for this teacher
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

      // Return supervisor with the list of teachers
      return {
        'supervisorInfo' : supervisorInfo,
        'teachersList': teachersList,
      };
    } catch (e) {
      showToast('Error fetching supervisor data from local database: $e');
      return null;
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

    @override
  Widget build(BuildContext context) {
    double widgetWidth = 120;
    double widgetHeight = 120;

    return  ResponsiveScaffold(
      body:  WillPopScope(
      onWillPop: () async {
        return await showLogoutConfirmation("studentid") ?? false;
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
                  showBackArrow: false, // Set to true if you want the back arrow
                  onBackPressed: () {
                    Navigator.of(context).pop(); // Navigate back to the previous screen
                  },
                  showMenu: true, // Set to true if you want the menu
                ),
                const SizedBox(height: 10), // Space for card overlap
              ],
            ),
            // Supervisor Card
            Positioned(
              top: 90, // Adjust for overlap
              left: 16,
              right: 16,
              child: SizedBox(
                height: 105,
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.supervisorName.isNotEmpty
                              ? widget.supervisorName
                              : "No name available",
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF00796B),
                          ),
                        ),
                        const Divider(
                          color: Color(0xFF00796B), // Teal color
                          thickness: 1.5, // Adjust thickness
                          indent: 40, // Left margin
                          endIndent: 40, // Right margin
                        ),                      Text(
                          " مشرف فرع : ${widget.branch}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'sans-serif-condensed',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Page Content
            Padding(
              padding: const EdgeInsets.only(top: 200),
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

                          Map<String, dynamic> supervisorInformation = await downloadSupervisorDatabase();
                                    _refreshAndRestartTimer();

                          setState(() {
                            teachersList = supervisorInformation["teachersList"] ?? {};
                            _supervisor = Supervisor(teachersList: teachersList, supervisorInfo : supervisorInformation["supervisorInfo"] ?? {});
                          });
                                   // Show success message after data update
                          Navigator.pop(context);

                          showToast("تم تحديث البيانات");
                        } catch (e) {
                        showToast("هناك خطأ: $e");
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
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SupStatisticsPage(
                                supervisorName : widget.supervisorName, // Available in the widget
                                supervisor : _supervisor,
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
                              builder: (context) => SupTOPPage(
                                supervisorName : widget.supervisorName, // Available in the widget
                                supervisor : _supervisor,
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
                                  builder: (context) => SupSectionsPage(
                                    supervisorName : widget.supervisorName,
                                    supervisor : _supervisor,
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
                                  builder: (context) => SupBadlistPage(
                                    supervisorName : widget.supervisorName, // Available in the widget
                                    supervisor : _supervisor,
                                  ),
                                ),
                              );
                          },
                        ),
                      ],
                    ),
                    ),
                  
                  ),
                
                  // Pending student requests
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
                    child: Center(
                      child: StreamBuilder<List<Map<String, dynamic>>>(
                        stream: StudentRequestService.watchPendingRequests(widget.branch),
                        builder: (context, snapshot) {
                          final pendingCount = snapshot.data?.length ?? 0;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              buildCardButton(
                                context,
                                icon: const Icon(
                                  Icons.pending_actions,
                                  color: Color(0xFFFF9800),
                                  size: 50,
                                ),
                                label: "طلبات الطلاب",
                                width: widgetWidth * 2 + 10,
                                height: widgetHeight,
                                iconSize: 50,
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => SupervisorPendingRequestsPage(
                                        supervisorName: widget.supervisorName,
                                        branch: widget.branch,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              if (pendingCount > 0)
                                Positioned(
                                  top: 4,
                                  left: 4,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$pendingCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                                   SizedBox(height: 50),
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
