
import 'package:flutter/material.dart';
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
import '../supervisor_session_cache.dart';
import '../widget/supervisor_topmenu.dart';
import '../responsive_layout.dart';
import '../widget/web_layout.dart';
import '../widget/role_home_widgets.dart';
import 'messages_page.dart';
import 'director_branch_requests.dart';
import '../notification_service.dart';
import '../recap_rebuild_service.dart';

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

  late Director _director = Director(directorInfo: {}, supervisorsList: []);

  bool _isLoading = false;
  bool _isRecapSyncing = false;
  bool _isRecapRebuilding = false;
  Future<void>? _activeRecapSync;
  Future<void>? _activeServerSync;

  final _lastUpdate = LastUpdateController();
  bool _recapReadyInSession = false;

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "director";
    globalcurrentusername = widget.directorName;
    unawaited(_lastUpdate.loadFromPrefs());
    _initializeDirectorData();
    unawaited(NotificationService.bindUser(
      role: 'director',
      name: widget.directorName,
      branch: 'all',
    ));
  }


  @override
  void dispose() {
    _lastUpdate.dispose();
    super.dispose();
  }

  Future<void> _hydrateRecapFromSqlite() async {
    if (kIsWeb || _director.supervisorsList.isEmpty) return;

    final hydratedSupervisors = await mapConcurrent(
      _director.supervisorsList,
      (supervisor) async {
        final hydratedTeachers =
            await hydrateTeachersRecapFromSqlite(supervisor.teachersList);
        return Supervisor(
          teachersList: hydratedTeachers,
          supervisorInfo: supervisor.supervisorInfo,
        );
      },
      concurrency: directorFetchConcurrency,
    );

    if (!mounted) return;

    setState(() {
      _director = Director(
        directorInfo: _director.directorInfo,
        supervisorsList: hydratedSupervisors,
      );
      if (!_directorNeedsRecap(hydratedSupervisors)) {
        _recapReadyInSession = true;
      }
    });

    DirectorSessionCache.write(widget.directorName, _director);
  }

  void _startBackgroundRecapPrefetch() {
    if (_recapReadyInSession || _director.supervisorsList.isEmpty) return;
    unawaited(_ensureRecapSynced());
  }

  Future<void> _initializeDirectorData() async {
    try {
      final cached = DirectorSessionCache.read(widget.directorName);
      if (cached != null && cached.supervisorsList.isNotEmpty) {
        setState(() => _director = cached);
        await _hydrateRecapFromSqlite();
        _startBackgroundRecapPrefetch();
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
        await _hydrateRecapFromSqlite();
        _startBackgroundRecapPrefetch();
        unawaited(_backgroundLightSync());
        return;
      }

      setState(() => _isLoading = true);

      director = await downloadDirectorDatabase(
        mode: DirectorSyncMode.light,
        clearLocal: false,
        showCompletionToast: false,
      );

      if (director.supervisorsList.isEmpty) {
        showToast("حدث خطأ");
        if (mounted) Navigator.pop(context);
        return;
      }

      DirectorSessionCache.write(widget.directorName, director);
      setState(() => _director = director);
      await _hydrateRecapFromSqlite();
      _startBackgroundRecapPrefetch();
      await _lastUpdate.markSynced();
    } catch (e) {
      showToast("خطأ في تحديث البيانات: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _backgroundLightSync({bool force = false}) async {
    if (_isLoading) return;
    if (!force && !isSyncStale(_lastUpdate.lastUpdateTime)) return;
    try {
      if (!await hasNetworkConnection()) return;
      final director = await downloadDirectorDatabase(
        mode: DirectorSyncMode.light,
        existingSupervisors: _director.supervisorsList,
        existingDirectorInfo: _director.directorInfo,
        clearLocal: false,
        showCompletionToast: false,
        refreshRecap: false,
      );
      DirectorSessionCache.write(widget.directorName, director);
      if (!mounted) return;
      setState(() => _director = director);
      await _lastUpdate.markSynced();
    } catch (_) {}
  }

  void _reloadFromCache() {
    final cached = DirectorSessionCache.read(widget.directorName);
    if (cached == null || !mounted) return;
    if (cached.supervisorsList.isEmpty) return;
    setState(() {
      _director = cached;
      if (!_directorNeedsRecap(cached.supervisorsList)) {
        _recapReadyInSession = true;
      }
    });
  }

  /// Pull: roster first, then one bulk recap pass (avoids double-fetch).
  Future<void> _pullToRefresh() async {
    if (!await hasNetworkConnection()) {
      showToast('لا يوجد اتصال بالإنترنت');
      return;
    }
    _recapReadyInSession = false;
    await _syncFromServer(
      showSuccessToast: false,
      clearLocal: false,
      force: true,
      refreshRecap: false,
    );
    await _ensureRecapSynced(force: true);
    if (mounted) showToast('تم تحديث البيانات');
  }

  Future<void> _syncFromServer({
    DirectorSyncMode mode = DirectorSyncMode.light,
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
    DirectorSyncMode mode = DirectorSyncMode.light,
    bool showSuccessToast = true,
    bool clearLocal = false,
    bool refreshRecap = false,
  }) async {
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
        refreshRecap: refreshRecap,
      );

      DirectorSessionCache.write(widget.directorName, director);

      if (!mounted) return;
      setState(() => _director = director);
      await _lastUpdate.markSynced();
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
    if (!force && _recapReadyInSession) return Future.value();
    if (_activeRecapSync != null) return _activeRecapSync!;
    if (!force && !_directorNeedsRecap(_director.supervisorsList)) {
      _recapReadyInSession = true;
      return Future.value();
    }
    _activeRecapSync = _runRecapSync(force: force).whenComplete(() {
      _activeRecapSync = null;
    });
    return _activeRecapSync!;
  }

  Future<void> _runRecapSync({bool force = false}) async {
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
      _recapReadyInSession = true;
    } catch (_) {
      // Keep roster visible even if recap sync fails.
    } finally {
      _isRecapSyncing = false;
      if (mounted) setState(() {});
    }
  }

  bool get _recapStatsBusy => _isRecapSyncing || _isRecapRebuilding;

  Future<void> _openRecapDependentPage(
    Widget Function(Director director) pageBuilder, {
    bool refreshRosterOnReturn = false,
  }) async {
    if (!mounted || _recapStatsBusy) return;

    final pageContext = context;
    await AppDialogs.showLoading(
      pageContext,
      message: 'جاري تحميل الإحصائيات...',
      subtitle: 'قد يستغرق بضع ثوانٍ',
    );

    try {
      if (!kIsWeb) {
        await _hydrateRecapFromSqlite();
      }

      if (!_recapReadyInSession) {
        await _ensureRecapSynced(force: true);
      }

      if (!mounted) return;
      final director = _directorFromCacheOrState();
      AppDialogs.hideLoading();
      await Navigator.push(
        pageContext,
        MaterialPageRoute(builder: (context) => pageBuilder(director)),
      );
    } catch (_) {
      AppDialogs.hideLoading();
      if (mounted) showToast('تعذّر فتح الصفحة');
    }

    if (!mounted) return;
    _reloadFromCache();
    if (refreshRosterOnReturn) {
      unawaited(_backgroundLightSync());
    }
  }

  Future<void> _showRecapRebuildDialog() async {
    if (_isRecapRebuilding) return;

    final years = getYears();
    final months = getArabicMonths();
    var selectedYear = DateTime.now().year.toString();
    if (!years.contains(selectedYear)) {
      selectedYear = years.first;
    }
    var selectedMonth = months[DateTime.now().month - 1];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('تحديث الملخص من الصفحات'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'يعيد حساب ملخص الحفظ/المراجعة لهذا الشهر من بيانات الصفحات، '
                    'ويحدّث الحضور/الغياب من سجلات الأساتذة.\n'
                    'لن يتم تعديل الصفحات نفسها.',
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedYear,
                    decoration: const InputDecoration(labelText: 'السنة'),
                    items: years
                        .map(
                          (y) => DropdownMenuItem(value: y, child: Text(y)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setDialogState(() => selectedYear = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedMonth,
                    decoration: const InputDecoration(labelText: 'الشهر'),
                    items: months
                        .map(
                          (m) => DropdownMenuItem(value: m, child: Text(m)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setDialogState(() => selectedMonth = v);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('بدء التحديث'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final year = int.tryParse(selectedYear);
    final month = months.indexOf(selectedMonth) + 1;
    if (year == null || month < 1) {
      showToast('شهر/سنة غير صالحين');
      return;
    }

    await _runRecapRebuild(year: year, month: month, monthLabel: selectedMonth);
  }

  Future<void> _runRecapRebuild({
    required int year,
    required int month,
    required String monthLabel,
  }) async {
    var cancelled = false;
    final progressNotifier = ValueNotifier<RecapRebuildProgress>(
      RecapRebuildProgress(currentLabel: 'جاري التحضير...'),
    );

    setState(() => _isRecapRebuilding = true);

    final dialogFuture = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text('تحديث ملخص $monthLabel $year'),
            content: ValueListenableBuilder<RecapRebuildProgress>(
              valueListenable: progressNotifier,
              builder: (context, progress, _) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!progress.done)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(),
                      ),
                    Text(
                      'الطلاب: ${progress.students}\n'
                      'تم التحديث: ${progress.updated}\n'
                      'بدون تغيير: ${progress.unchanged}\n'
                      'أخطاء: ${progress.errors}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      progress.currentLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                );
              },
            ),
            actions: [
              ValueListenableBuilder<RecapRebuildProgress>(
                valueListenable: progressNotifier,
                builder: (context, progress, _) {
                  if (progress.done) {
                    return FilledButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('إغلاق'),
                    );
                  }
                  return TextButton(
                    onPressed: () {
                      cancelled = true;
                    },
                    child: const Text('إيقاف'),
                  );
                },
              ),
            ],
          ),
        );
      },
    );

    try {
      final result = await rebuildAllRecapsForMonth(
        year: year,
        month: month,
        isCancelled: () => cancelled,
        onProgress: (p) {
          progressNotifier.value = p;
        },
      );

      if (!mounted) return;

      // Refresh in-memory/SQLite recap so director screens match Firestore.
      _recapReadyInSession = false;
      unawaited(_ensureRecapSynced(force: true));

      showToast(
        cancelled
            ? 'تم إيقاف التحديث بعد ${result.updated} طالب'
            : 'تم تحديث الملخص: ${result.updated} طالب'
                '${result.errors > 0 ? ' (أخطاء: ${result.errors})' : ''}',
      );
    } catch (e) {
      debugPrint('Recap rebuild failed: $e');
      if (mounted) showToast('فشل تحديث الملخص');
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } finally {
      if (mounted) {
        setState(() => _isRecapRebuilding = false);
      }
      await dialogFuture;
      progressNotifier.dispose();
    }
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
          List<Student> studentsList = await sqlDatabaseHelper.getStudentsforsupervisor(
            sectionName,
            includeRecap: false,
          );
          final studentsNames = studentsList
              .map((s) => s.studentInfo['studentName']?.toString() ?? '')
              .where((n) => n.isNotEmpty)
              .toList();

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
                            lastUpdateText: _lastUpdate.lastUpdateText,
                            lastUpdateController: _lastUpdate,
                          ),
                          const RoleSectionTitle(
                            title: 'الخدمات',
                            subtitle: 'إحصائيات ومتابعة الفروع',
                            icon: Icons.grid_view_rounded,
                          ),
                          if (_isRecapSyncing) const RoleRecapLoadingNote(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final crossAxisCount =
                                    context.responsive.gridColumns;
                                return GridView.count(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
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
                                      enabled: !_recapStatsBusy,
                                      showBusy: _recapStatsBusy,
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
                                      enabled: !_recapStatsBusy,
                                      showBusy: _recapStatsBusy,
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
                                    RoleActionTile(
                                      icon: Icons.auto_fix_high_rounded,
                                      label: 'تحديث الملخص',
                                      color: const Color(0xFF00897B),
                                      enabled: !_isRecapRebuilding,
                                      showBusy: _isRecapRebuilding,
                                      onTap: _showRecapRebuildDialog,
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
