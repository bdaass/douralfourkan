import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../SQLITE.dart';
import '../web.dart';
import 'supervisor_statistics.dart';
import 'supervisor_toplist.dart';
import 'supervisor_pending_requests.dart';
import 'supervisor_section.dart';
import 'modify_password.dart';
import '../student_request_service.dart';
import '../supervisor_session_cache.dart';
import '../widget/supervisor_topmenu.dart';
import '../responsive_layout.dart';
import '../widget/web_layout.dart';
import '../widget/role_home_widgets.dart';
import 'messages_page.dart';
import '../messaging_service.dart';
import '../notification_service.dart';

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
  bool _isLoading = false;
  bool _isRecapSyncing = false;
  Future<void>? _activeRecapSync;
  Future<void>? _activeServerSync;

  final _lastUpdate = LastUpdateController();
  late final Stream<List<Map<String, dynamic>>> _pendingRequestsStream;

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "supervisor";

    globalcurrentuserbranch = widget.branch;
    globalcurrentusername = widget.supervisorName;
    _pendingRequestsStream =
        StudentRequestService.watchPendingRequests(widget.branch);
    unawaited(_lastUpdate.loadFromPrefs());
    _initializeSupervisorData();
    unawaited(NotificationService.bindUser(
      role: 'supervisor',
      name: widget.supervisorName,
      branch: widget.branch,
    ));
  }


  @override
  void dispose() {
    _lastUpdate.dispose();
    super.dispose();
  }

  Future<void> _initializeSupervisorData() async {
    try {
      final cached =
          SupervisorSessionCache.read(widget.branch, widget.supervisorName);
      if (cached != null) {
        final teachers = cached['teachersList'] as List? ?? [];
        if (teachers.isNotEmpty) {
          setState(() {
            _supervisor = Supervisor(
              teachersList: List<Teacher>.from(teachers),
              supervisorInfo: cached['supervisorInfo'],
            );
          });
          unawaited(_backgroundLightSync());
          return;
        }
      }

      Map<String, dynamic>? supervisorInformation;
      if (!kIsWeb) {
        supervisorInformation = await _getSupervisorDataFromLocalDatabase();
      }

      if (supervisorInformation != null) {
        final teachers = supervisorInformation['teachersList'] as List? ?? [];
        if (teachers.isNotEmpty) {
          SupervisorSessionCache.write(
            widget.branch,
            widget.supervisorName,
            supervisorInformation,
          );
          setState(() {
            _supervisor = Supervisor(
              teachersList: List<Teacher>.from(teachers),
              supervisorInfo: supervisorInformation?['supervisorInfo'],
            );
          });
          unawaited(_backgroundLightSync());
          return;
        }
      }

      setState(() => _isLoading = true);

      supervisorInformation = await downloadSupervisorDatabase(
        mode: SupervisorSyncMode.full,
        showCompletionToast: false,
      );

      if (supervisorInformation.isEmpty) {
        showToast('حدث خطأ');
        if (mounted) Navigator.pop(context);
        return;
      }

      SupervisorSessionCache.write(
        widget.branch,
        widget.supervisorName,
        supervisorInformation,
      );
      setState(() {
        _supervisor = Supervisor(
          teachersList: supervisorInformation?['teachersList'] ?? [],
          supervisorInfo: supervisorInformation?['supervisorInfo'],
        );
        _isLoading = false;
      });
      await _lastUpdate.markSynced();
    } catch (e) {
      showToast('خطأ في تحديث البيانات: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _supervisorNeedsRecap(List<Teacher> teachers) {
    for (final teacher in teachers) {
      for (final student in teacher.studentsList) {
        if (studentRecapIsEmpty(student.studentRecap)) return true;
      }
    }
    return false;
  }

  Supervisor _supervisorFromCacheOrState() {
    final cached =
        SupervisorSessionCache.read(widget.branch, widget.supervisorName);
    if (cached != null) {
      final teachers = cached['teachersList'] as List? ?? [];
      if (teachers.isNotEmpty) {
        return Supervisor(
          teachersList: List<Teacher>.from(teachers),
          supervisorInfo: Map<String, dynamic>.from(
            cached['supervisorInfo'] as Map? ?? {},
          ),
        );
      }
    }
    return _supervisor;
  }

  Future<void> _ensureRecapSynced({bool force = false}) {
    if (_activeRecapSync != null) return _activeRecapSync!;
    if (!force && !_supervisorNeedsRecap(_supervisor.teachersList)) {
      return Future.value();
    }
    _activeRecapSync = _runRecapSync(force: force).whenComplete(() {
      _activeRecapSync = null;
    });
    return _activeRecapSync!;
  }

  Future<void> _runRecapSync({bool force = false}) async {
    if (_isRecapSyncing) return;
    if (!force && !_supervisorNeedsRecap(_supervisor.teachersList)) return;

    _isRecapSyncing = true;
    if (mounted) setState(() {});

    try {
      final supervisorInformation = await downloadSupervisorDatabase(
        mode: SupervisorSyncMode.recapOnly,
        existingTeachers: _supervisor.teachersList,
        showCompletionToast: false,
        forceRecapRefresh: force,
      );

      SupervisorSessionCache.write(
        widget.branch,
        widget.supervisorName,
        supervisorInformation,
      );

      if (!mounted) return;
      setState(() {
        _supervisor = Supervisor(
          teachersList: List<Teacher>.from(
            supervisorInformation['teachersList'] ?? [],
          ),
          supervisorInfo: supervisorInformation['supervisorInfo'],
        );
      });
    } catch (_) {
      // Keep roster visible even if recap sync fails.
    } finally {
      _isRecapSyncing = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _openRecapDependentPage(
    Widget Function(Supervisor supervisor) pageBuilder, {
    bool refreshRosterOnReturn = false,
  }) async {
    if (!mounted) return;
    unawaited(AppDialogs.showLoading(context, message: 'جاري تحميل بيانات الختم...'));
    try {
      await _ensureRecapSynced();
      if (!mounted) return;
      final supervisor = _supervisorFromCacheOrState();
      AppDialogs.hideLoading(context);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => pageBuilder(supervisor)),
      );
      if (refreshRosterOnReturn && mounted) {
        unawaited(_backgroundLightSync(force: true));
      }
    } catch (_) {
      if (mounted) AppDialogs.hideLoading(context);
    }
  }

  Future<void> _backgroundLightSync({bool force = false}) async {
    if (_isLoading) return;
    if (!force && !isSyncStale(_lastUpdate.lastUpdateTime)) return;
    try {
      if (!await hasNetworkConnection()) return;
      final supervisorInformation = await downloadSupervisorDatabase(
        mode: SupervisorSyncMode.light,
        existingTeachers: _supervisor.teachersList,
        clearLocal: false,
        showCompletionToast: false,
        refreshRecap: force || isSyncStale(_lastUpdate.lastUpdateTime),
      );
      SupervisorSessionCache.write(
        widget.branch,
        widget.supervisorName,
        supervisorInformation,
      );
      if (!mounted) return;
      setState(() {
        _supervisor = Supervisor(
          teachersList: List<Teacher>.from(
            supervisorInformation['teachersList'] ?? [],
          ),
          supervisorInfo: supervisorInformation['supervisorInfo'],
        );
      });
      await _lastUpdate.markSynced();
    } catch (_) {}
  }

  void _reloadFromCache() {
    final cached =
        SupervisorSessionCache.read(widget.branch, widget.supervisorName);
    if (cached == null || !mounted) return;
    final teachers = cached['teachersList'] as List? ?? [];
    if (teachers.isEmpty) return;
    setState(() {
      teachersList = List<Teacher>.from(teachers);
      _supervisor = Supervisor(
        teachersList: teachersList,
        supervisorInfo: cached['supervisorInfo'],
      );
    });
  }

  /// Pull: roster + recap in one pass (no duplicate supervisor fetch).
  Future<void> _pullToRefresh() async {
    if (!await hasNetworkConnection()) {
      showToast('لا يوجد اتصال بالإنترنت');
      return;
    }
    await _syncFromServer(
      showSuccessToast: false,
      clearLocal: false,
      force: true,
      refreshRecap: true,
    );
    if (mounted) showToast('تم تحديث البيانات');
  }

  Future<void> _syncFromServer({
    SupervisorSyncMode mode = SupervisorSyncMode.light,
    bool showSuccessToast = true,
    bool clearLocal = false,
    bool force = false,
    bool refreshRecap = false,
  }) async {
    if (_activeServerSync != null && !force) return _activeServerSync!;
    if (_isLoading && !force) return;

    final syncFuture = _syncFromServerImpl(
      mode: mode,
      showSuccessToast: showSuccessToast,
      clearLocal: clearLocal,
      refreshRecap: refreshRecap,
    );
    _activeServerSync = syncFuture;
    try {
      await syncFuture;
    } finally {
      if (identical(_activeServerSync, syncFuture)) {
        _activeServerSync = null;
      }
    }
  }

  Future<void> _syncFromServerImpl({
    SupervisorSyncMode mode = SupervisorSyncMode.light,
    bool showSuccessToast = true,
    bool clearLocal = false,
    bool refreshRecap = false,
  }) async {
    setState(() => _isLoading = true);
    try {
      final supervisorInformation = await downloadSupervisorDatabase(
        mode: mode,
        existingTeachers: clearLocal ? null : _supervisor.teachersList,
        clearLocal: clearLocal,
        showCompletionToast: showSuccessToast,
        refreshRecap: refreshRecap,
      );

      SupervisorSessionCache.write(
        widget.branch,
        widget.supervisorName,
        supervisorInformation,
      );

      if (!mounted) return;
      setState(() {
        teachersList = List<Teacher>.from(
          supervisorInformation['teachersList'] ?? [],
        );
        _supervisor = Supervisor(
          teachersList: teachersList,
          supervisorInfo: supervisorInformation['supervisorInfo'],
        );
      });
      await _lastUpdate.markSynced();
    } catch (e) {
      showToast('هناك خطأ: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
      final List<Map<String, dynamic>> sectionsInfo =
          await sqlDatabaseHelper.getSectionsBySupervisorID(
        supervisorInfo['supervisorID'],
      );

      final sectionTeachers = await Future.wait(
        sectionsInfo.map((section) async {
          final String sectionName = section['sectionName'] ?? '';
          final List<Map<String, dynamic>> teachersInSection =
              await sqlDatabaseHelper.getTeachersBySection(sectionName);

          final List<Teacher> teachersList = [];
          for (var teacherData in teachersInSection) {
            final teacherInfo = {
              'teacherID': teacherData['teacherID'] ?? '',
              'teacherName': teacherData['teacherName'] ?? 'Unknown',
              'teacherGender': teacherData['teacherGender'] ?? 'Unknown',
              'sectionName': sectionName,
            };

            final studentsNames =
                await sqlDatabaseHelper.getstudentsNAMES(sectionName);
            final studentsList =
                await sqlDatabaseHelper.getStudentsforsupervisor(sectionName);

            teachersList.add(Teacher(
              teacherInfo: teacherInfo,
              studentsNames: studentsNames,
              studentsList: studentsList,
            ));
          }
          return teachersList;
        }),
      );

      final teachersList =
          sectionTeachers.expand((teachers) => teachers).toList();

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

  int get _sectionCount => _supervisor.teachersList.length;

  int get _studentCount => _supervisor.teachersList.fold<int>(
        0,
        (sum, teacher) => sum + teacher.studentsList.length,
      );

    @override
  Widget build(BuildContext context) {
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
                    supervisorName: widget.supervisorName,
                    usertype: "supervisor",
                    modifyPassword: (supervisorName) {
                      modifyPassword(context, supervisorName, "section");
                    },
                    logout: (supervisorID) {
                      logout(supervisorID);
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
                            name: widget.supervisorName.isNotEmpty
                                ? widget.supervisorName
                                : 'مشرف',
                            roleLabel: 'مشرف فرع',
                            subtitle: widget.branch,
                            stats: [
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
                            lastUpdateText: _lastUpdate.lastUpdateText,
                            lastUpdateController: _lastUpdate,
                          ),
                          const RoleSectionTitle(
                            title: 'الخدمات',
                            subtitle: 'إحصائيات ومتابعة الفرع',
                            icon: Icons.grid_view_rounded,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final crossAxisCount =
                                    context.responsive.gridColumns;
                                return StreamBuilder<List<Map<String, dynamic>>>(
                                  stream: _pendingRequestsStream,
                                  builder: (context, snapshot) {
                                    final pendingCount =
                                        snapshot.data?.length ?? 0;
                                    return GridView.count(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      crossAxisCount: crossAxisCount,
                                      mainAxisSpacing: 14,
                                      crossAxisSpacing: 14,
                                      childAspectRatio:
                                          context.responsive.isWebsite ? 1.15 : 0.92,
                                      children: [
                                        RoleActionTile(
                                          icon: Icons.bar_chart_rounded,
                                          label: 'إحصائيات عامة',
                                          color: AppColors.primary,
                                          onTap: () => _openRecapDependentPage(
                                            (supervisor) => SupStatisticsPage(
                                              supervisorName:
                                                  widget.supervisorName,
                                              supervisor: supervisor,
                                            ),
                                          ),
                                        ),
                                        RoleActionTile(
                                          icon: Icons.workspace_premium_rounded,
                                          label: 'الأوائل',
                                          color: const Color(0xFFFFB300),
                                          onTap: () => _openRecapDependentPage(
                                            (supervisor) => SupTOPPage(
                                              supervisorName:
                                                  widget.supervisorName,
                                              supervisor: supervisor,
                                            ),
                                          ),
                                        ),
                                        RoleActionTile(
                                          icon: Icons.people_alt_rounded,
                                          label: 'الحلقات',
                                          color: const Color(0xFF29B6F6),
                                          onTap: () => _openRecapDependentPage(
                                            (supervisor) => SupSectionsPage(
                                              supervisorName:
                                                  widget.supervisorName,
                                              supervisor: supervisor,
                                            ),
                                            refreshRosterOnReturn: true,
                                          ),
                                        ),
                                        RoleActionTile(
                                          icon: Icons.pending_actions_rounded,
                                          label: 'طلبات الطلاب',
                                          color: const Color(0xFFFF9800),
                                          badgeCount: pendingCount,
                                          onTap: () async {
                                            await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) =>
                                                    SupervisorPendingRequestsPage(
                                                  supervisorName:
                                                      widget.supervisorName,
                                                  branch: widget.branch,
                                                ),
                                              ),
                                            );
                                            if (mounted) _reloadFromCache();
                                          },
                                        ),
                                        StreamBuilder<int>(
                                          stream: MessagingService.watchUnreadCount(
                                            userKey: MessagingService.userKey(
                                              role: 'supervisor',
                                              name: widget.supervisorName,
                                              branch: widget.branch,
                                            ),
                                            role: 'supervisor',
                                            branch: widget.branch,
                                          ),
                                          builder: (context, unreadSnap) {
                                            final unread = unreadSnap.data ?? 0;
                                            return RoleActionTile(
                                              icon: Icons.mail_rounded,
                                              label: 'الرسائل',
                                              color: const Color(0xFF7E57C2),
                                              badgeCount:
                                                  unread > 0 ? unread : null,
                                              onTap: () => openMessagesPage(
                                                context,
                                                userRole: 'supervisor',
                                                userName:
                                                    widget.supervisorName,
                                                branch: widget.branch,
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    );
                                  },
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
