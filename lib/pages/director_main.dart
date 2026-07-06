
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../SQLITE.dart';
import '../web.dart';
import 'director_statistics.dart';
import 'director_toplist.dart';
import 'director_section.dart';
import 'modify_password.dart';
import '../director_session_cache.dart';
import '../widget/supervisor_topmenu.dart';
import '../responsive_layout.dart';
import '../widget/web_layout.dart';
import '../widget/role_home_widgets.dart';
import 'messages_page.dart';
import 'director_branch_requests.dart';
import '../notification_service.dart';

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

  bool _isLoading = false;
  bool _isRecapSyncing = false;
  Future<void>? _activeRecapSync;


  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "director";
    globalcurrentusername = widget.directorName;
        _initializeLastUpdate();
    _initializeDirectorData();
    unawaited(NotificationService.bindUser(
      role: 'director',
      name: widget.directorName,
      branch: 'all',
    ));
  }


  @override
  void dispose() {
        updateTimer?.cancel(); // Stop the timer when the screen is destroyed

    super.dispose();
  }

  Future<void> _initializeDirectorData() async {
    try {
      final cached = DirectorSessionCache.read(widget.directorName);
      if (cached != null && cached.supervisorsList.isNotEmpty) {
        setState(() => _director = cached);
        unawaited(_backgroundLightSync());
        return;
      }

      Director director =
          Director(supervisorsList: supervisorsList, directorInfo: directorInfo);
      if (!kIsWeb) {
        director = await _getDirectorDataFromLocalDatabase();
      }

      if (director.supervisorsList.isNotEmpty) {
        DirectorSessionCache.write(widget.directorName, director);
        setState(() => _director = director);
        unawaited(_backgroundLightSync());
        return;
      }

      setState(() => _isLoading = true);

      director = await downloadDirectorDatabase(
        mode: DirectorSyncMode.light,
        clearLocal: !kIsWeb,
        showCompletionToast: false,
      );

      if (director.supervisorsList.isEmpty) {
        showToast("حدث خطأ");
        if (mounted) Navigator.pop(context);
        return;
      }

      DirectorSessionCache.write(widget.directorName, director);
      setState(() => _director = director);
      await _refreshAndRestartTimer();
    } catch (e) {
      showToast("خطأ في تحديث البيانات: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _backgroundLightSync() async {
    if (_isLoading) return;
    if (!isSyncStale(lastUpdateTime)) return;
    try {
      if (!await hasNetworkConnection()) return;
      final director = await downloadDirectorDatabase(
        mode: DirectorSyncMode.light,
        existingSupervisors: _director.supervisorsList,
        existingDirectorInfo: _director.directorInfo,
        clearLocal: false,
        showCompletionToast: false,
      );
      DirectorSessionCache.write(widget.directorName, director);
      if (!mounted) return;
      setState(() => _director = director);
      await _refreshAndRestartTimer();
    } catch (_) {}
  }

  void _reloadFromCache() {
    final cached = DirectorSessionCache.read(widget.directorName);
    if (cached == null || !mounted) return;
    if (cached.supervisorsList.isEmpty) return;
    setState(() => _director = cached);
  }

  /// Pull: always fetch fresh roster from the server.
  Future<void> _pullToRefresh() async {
    if (!await hasNetworkConnection()) {
      showToast('لا يوجد اتصال بالإنترنت');
      return;
    }
    await _syncFromServer(
      showSuccessToast: false,
      clearLocal: !kIsWeb,
      force: true,
    );
  }

  Future<void> _syncFromServer({
    DirectorSyncMode mode = DirectorSyncMode.light,
    bool showSuccessToast = true,
    bool clearLocal = false,
    bool force = false,
  }) async {
    if (_isLoading && !force) return;
    setState(() => _isLoading = true);
    try {
      final director = await downloadDirectorDatabase(
        mode: mode,
        existingSupervisors:
            clearLocal ? null : _director.supervisorsList,
        existingDirectorInfo:
            clearLocal ? null : _director.directorInfo,
        clearLocal: clearLocal,
        showCompletionToast: showSuccessToast,
      );

      DirectorSessionCache.write(widget.directorName, director);

      if (!mounted) return;
      setState(() => _director = director);
      await _refreshAndRestartTimer();
      if (showSuccessToast) showToast("تم تحديث البيانات");
    } catch (e) {
      showToast("هناك خطأ: $e");
      log("هناك خطأ: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _directorNeedsRecap(List<Supervisor> supervisors) {
    for (final supervisor in supervisors) {
      for (final teacher in supervisor.teachersList) {
        for (final student in teacher.studentsList) {
          if (studentRecapIsEmpty(student.studentRecap)) return true;
        }
      }
    }
    return false;
  }

  Director _directorFromCacheOrState() {
    final cached = DirectorSessionCache.read(widget.directorName);
    if (cached != null && cached.supervisorsList.isNotEmpty) {
      return cached;
    }
    return _director;
  }

  Future<void> _ensureRecapSynced({bool force = false}) {
    if (_activeRecapSync != null) return _activeRecapSync!;
    if (!force && !_directorNeedsRecap(_director.supervisorsList)) {
      return Future.value();
    }
    _activeRecapSync = _runRecapSync(force: force).whenComplete(() {
      _activeRecapSync = null;
    });
    return _activeRecapSync!;
  }

  Future<void> _runRecapSync({bool force = false}) async {
    if (_isRecapSyncing) return;
    if (!force && !_directorNeedsRecap(_director.supervisorsList)) return;

    _isRecapSyncing = true;
    if (mounted) setState(() {});

    try {
      final director = await downloadDirectorDatabase(
        mode: DirectorSyncMode.recapOnly,
        existingSupervisors: _director.supervisorsList,
        existingDirectorInfo: _director.directorInfo,
        showCompletionToast: false,
        forceRecapRefresh: force,
      );

      DirectorSessionCache.write(widget.directorName, director);

      if (!mounted) return;
      setState(() => _director = director);
    } catch (_) {
      // Keep roster visible even if recap sync fails.
    } finally {
      _isRecapSyncing = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _openRecapDependentPage(
    Widget Function(Director director) pageBuilder, {
    bool refreshRosterOnReturn = false,
  }) async {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('جاري تحميل بيانات الختم...'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    try {
      await _ensureRecapSynced();
      if (!mounted) return;
      final director = _directorFromCacheOrState();
      Navigator.of(context).pop();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => pageBuilder(director)),
      );
      if (refreshRosterOnReturn && mounted) {
        await _pullToRefresh();
      }
    } catch (_) {
      if (mounted) Navigator.of(context, rootNavigator: true).maybePop();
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

  int get _branchCount {
    final branches = <String>{};
    for (final supervisor in _director.supervisorsList) {
      final branch = supervisor.supervisorInfo['branchName']?.toString() ?? '';
      if (branch.isNotEmpty) branches.add(branch);
    }
    return branches.length;
  }

  int get _sectionCount => _director.supervisorsList.fold<int>(
        0,
        (sum, supervisor) => sum + supervisor.teachersList.length,
      );

  int get _studentCount => _director.supervisorsList.fold<int>(0, (sum, supervisor) {
        return sum +
            supervisor.teachersList.fold<int>(
              0,
              (tSum, teacher) => tSum + teacher.studentsList.length,
            );
      });

    @override
  Widget build(BuildContext context) {
    final directorName = widget.directorName.isNotEmpty
        ? widget.directorName
        : 'مدير';

    return ResponsiveScaffold(
      body: WillPopScope(
      onWillPop: () async {
        return await showLogoutConfirmation("studentid") ?? false;
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: WebLayout.pageBackground(context),
          body: Stack(
            children: [
              Column(
                children: [
                  CustomToolbar(
                    supervisorName: widget.directorName,
                    usertype: "director",
                    modifyPassword: (supervisorName) {
                      modifyPassword(context, widget.directorName, "section");
                    },
                    logout: (directorID) {
                      logout(directorID);
                    },
                    showBackArrow: false,
                    onBackPressed: () {
                      Navigator.of(context).pop();
                    },
                    showMenu: true,
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: _pullToRefresh,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 32),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RoleHomeHeader(
                            name: directorName,
                            roleLabel: 'مدير الدور',
                            subtitle: 'دور الفرقان للحفظ والتلاوة',
                            stats: [
                              RoleStatChip(
                                icon: Icons.location_city_outlined,
                                label: 'فرع',
                                value: '$_branchCount',
                              ),
                              RoleStatChip(
                                icon: Icons.groups_outlined,
                                label: 'حلقة',
                                value: '$_sectionCount',
                              ),
                              RoleStatChip(
                                icon: Icons.school_outlined,
                                label: 'طالب',
                                value: '$_studentCount',
                              ),
                            ],
                          ),
                          RoleSyncBar(
                            isLoading: _isLoading,
                            isRecapSyncing: _isRecapSyncing,
                            lastUpdateText: lastUpdateString,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                            child: Text(
                              'الخدمات',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final crossAxisCount =
                                    context.responsive.gridColumns;
                                return GridView.count(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  crossAxisCount: crossAxisCount,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                      childAspectRatio:
                                          context.responsive.isWebsite ? 1.15 : 0.92,
                                  children: [
                                    RoleActionTile(
                                      icon: Icons.bar_chart_rounded,
                                      label: 'إحصائيات عامة',
                                      color: AppColors.primary,
                                      onTap: () => _openRecapDependentPage(
                                        (director) => DirStatisticsPage(
                                          directorName: directorName,
                                          director: director,
                                        ),
                                      ),
                                    ),
                                    RoleActionTile(
                                      icon: Icons.workspace_premium_rounded,
                                      label: 'الأوائل',
                                      color: const Color(0xFFFFB300),
                                      onTap: () => _openRecapDependentPage(
                                        (director) => DirTOPPage(
                                          directorName: directorName,
                                          director: director,
                                        ),
                                      ),
                                    ),
                                    RoleActionTile(
                                      icon: Icons.people_alt_rounded,
                                      label: 'الحلقات',
                                      color: const Color(0xFF29B6F6),
                                      onTap: () => _openRecapDependentPage(
                                        (director) => DirSectionsPage(
                                          directorName: directorName,
                                          director: director,
                                        ),
                                        refreshRosterOnReturn: true,
                                      ),
                                    ),
                                    RoleActionTile(
                                      icon: Icons.add_business_outlined,
                                      label: 'طلبات الفروع',
                                      color: const Color(0xFF43A047),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                DirectorBranchRequestsPage(
                                              directorName: directorName,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    RoleActionTile(
                                      icon: Icons.mail_rounded,
                                      label: 'الرسائل',
                                      color: const Color(0xFF7E57C2),
                                      onTap: () => openMessagesPage(
                                        context,
                                        userRole: 'director',
                                        userName: directorName,
                                        branch: 'all',
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
                ],
              ),
              if (_isLoading) const RoleLoadingOverlay(),
            ],
          ),
        ),
      ),
    ),
    );
  }

}
