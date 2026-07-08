import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';
import '../widget/role_statistics_widgets.dart';
import 'package:excel/excel.dart' as xls;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:async';
import 'dart:io';
import 'dart:developer';

class DirStatisticsPage extends StatefulWidget {
  final String directorName;
  final Director director;

  const DirStatisticsPage({
    super.key,
    required this.directorName,
    required this.director,
  });

  @override
  DirStatisticsPageState createState() => DirStatisticsPageState();
}

class DirStatisticsPageState extends State<DirStatisticsPage> {
  bool isRightButtonSelected = true;

  String? selectedSection = 'All';
  String? selectedBranch = 'All';
  final Map<String, List<String>> sectionNames = {};
  final List<String> branchNames = [];

  int totalStudents = 0;
  int totalSections = 0;
  double malePercentage = 0.0;
  double femalePercentage = 0.0;
  int maleCount = 0;
  int femaleCount = 0;

  String selectedAgeFilter = 'الكل';
  String selectedLevelFilter = 'الكل';
  final List<String> levelfilter = [
    'الكل',
    'جزءين أو أقل',
    'بين جزءين و 5 أجزاء',
    'بين 5 و 10 أجزاء',
    'بين 10 و 15 جزء',
    'بين 15 و 20 جزء',
    'أكثر من 20 جزء',
    'القرآن الكريم كاملاً',
  ];
  final List<String> agefilter = [
    'الكل',
    'أقل من 6 سنوات',
    'أقل من 8 سنوات',
    'أقل من 10 سنوات',
    'أقل من 12 سنة',
    'أقل من 15 سنة',
    'أقل من 20 سنة',
    'أكثر من 20 سنة',
  ];
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
  Timer? _searchDebounce;

  late final RoleStatisticsStudentIndex _studentIndex;
  List<RoleStatisticsStudentRow> _detailedRows = [];

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = 'director';
    globalcurrentusername = widget.directorName;
    isRightButtonSelected = true;

    for (final supervisor in widget.director.supervisorsList) {
      final branchName =
          supervisor.supervisorInfo['branchName'] as String? ?? 'Unknown';
      if (!branchNames.contains(branchName)) {
        branchNames.add(branchName);
      }

      sectionNames[branchName] = supervisor.teachersList
          .expand((teacher) => teacher.studentsList.map(
              (student) => student.studentInfo['sectionName'] as String? ?? 'Unknown'))
          .toSet()
          .toList();
    }
    _studentIndex = RoleStatisticsStudentIndex.fromDirector(widget.director);
    _showAllDataNumbers(selectedBranch, selectedSection);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshDetailedRows();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _refreshDetailedRows({bool notify = true}) {
    _detailedRows = _studentIndex.compileRows(
      searchQuery: searchQuery,
      ageFilter: selectedAgeFilter,
      levelFilter: selectedLevelFilter,
      branchFilter: selectedBranch,
      sectionFilter: selectedSection,
    );
    if (notify && mounted) setState(() {});
  }

  bool _isSectionValueValid(String? value) {
    if (value == null || value == 'All') return true;
    if (selectedBranch != 'All') {
      return (sectionNames[selectedBranch] ?? []).contains(value);
    }
    return value.contains(kDirectorSectionKeySep);
  }

  List<DropdownMenuItem<String>> _sectionDropdownItems() {
    return [
      const DropdownMenuItem(value: 'All', child: Text('كل الحلقات')),
      if (selectedBranch == 'All')
        for (final branch in branchNames)
          for (final section in sectionNames[branch] ?? [])
            DropdownMenuItem(
              value: directorSectionFilterKey(branch, section),
              child: Text('$branch — $section'),
            )
      else if (selectedBranch != null && sectionNames.containsKey(selectedBranch))
        ...sectionNames[selectedBranch]!
            .map((section) => DropdownMenuItem(value: section, child: Text(section))),
    ];
  }

  void _onBranchChanged(String? value, {bool refreshDetailed = false}) {
    if (value == null) return;
    setState(() {
      selectedBranch = value;
      if (!_isSectionValueValid(selectedSection)) {
        selectedSection = 'All';
      }
      _showAllDataNumbers(selectedBranch, selectedSection);
      if (refreshDetailed) _refreshDetailedRows(notify: false);
    });
  }

  void _onSectionChanged(String? value, {bool refreshDetailed = false}) {
    if (value == null) return;
    setState(() {
      selectedSection = value;
      _showAllDataNumbers(selectedBranch, selectedSection);
      if (refreshDetailed) _refreshDetailedRows(notify: false);
    });
  }

  void _onSearchChanged(String query) {
    searchQuery = query;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) _refreshDetailedRows();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.of(context).pop();
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: RoleStatisticsScaffold(
            toolbar: CustomToolbar(
              supervisorName: widget.directorName,
              usertype: 'director',
              modifyPassword: (_) {
                modifyPassword(context, widget.directorName, 'section');
              },
              logout: (directorID) => logout(directorID),
              showBackArrow: true,
              onBackPressed: () => Navigator.of(context).pop(),
              showMenu: false,
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RoleStatisticsHero(
                  subtitle: 'نظرة شاملة على الطلاب والحلقات عبر جميع الفروع',
                ),
                const SizedBox(height: 16),
                RoleStatisticsTabSwitch(
                  showCounts: isRightButtonSelected,
                  onChanged: (value) => setState(() => isRightButtonSelected = value),
                ),
                const SizedBox(height: 16),
                RoleStatisticsTabBody(
                  showCounts: isRightButtonSelected,
                  numbersTab: _buildNumbersTab(),
                  detailedTab: _buildDetailedTab(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumbersTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoleStatisticsFilterField(
          label: 'الفرع',
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selectedBranch,
              items: [
                const DropdownMenuItem(value: 'All', child: Text('كل الفروع')),
                ...branchNames.map(
                  (b) => DropdownMenuItem(value: b, child: Text(b)),
                ),
              ],
              onChanged: _onBranchChanged,
            ),
          ),
        ),
        const SizedBox(height: 12),
        RoleStatisticsFilterField(
          label: 'الحلقة',
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _isSectionValueValid(selectedSection) ? selectedSection : 'All',
              items: _sectionDropdownItems(),
              onChanged: _onSectionChanged,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: RoleStatisticsMetricCard(
                label: 'الحلقات',
                value: '$totalSections',
                icon: Icons.menu_book_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RoleStatisticsMetricCard(
                label: 'الطلاب',
                value: '$totalStudents',
                icon: Icons.groups_rounded,
                color: const Color(0xFF29B6F6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RoleStatisticsGenderPanel(
          maleCount: maleCount,
          femaleCount: femaleCount,
          malePercentage: malePercentage,
          femalePercentage: femalePercentage,
        ),
      ],
    );
  }

  Widget _buildDetailedTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoleStatisticsFilterField(
          label: 'الفرع',
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selectedBranch,
              items: [
                const DropdownMenuItem(value: 'All', child: Text('كل الفروع')),
                ...branchNames.map(
                  (b) => DropdownMenuItem(value: b, child: Text(b)),
                ),
              ],
              onChanged: (value) => _onBranchChanged(value, refreshDetailed: true),
            ),
          ),
        ),
        const SizedBox(height: 12),
        RoleStatisticsFilterField(
          label: 'الحلقة',
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _isSectionValueValid(selectedSection) ? selectedSection : 'All',
              items: _sectionDropdownItems(),
              onChanged: (value) => _onSectionChanged(value, refreshDetailed: true),
            ),
          ),
        ),
        const SizedBox(height: 12),
        RoleStatisticsFilterField(
          label: 'مستوى الحفظ',
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selectedLevelFilter,
              items: levelfilter
                  .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                selectedLevelFilter = value;
                _refreshDetailedRows();
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        RoleStatisticsFilterField(
          label: 'الفئة العمرية',
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selectedAgeFilter,
              items: agefilter
                  .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                selectedAgeFilter = value;
                _refreshDetailedRows();
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        RoleStatisticsSearchBar(
          controller: _searchController,
          onChanged: _onSearchChanged,
          onExport: exportExcel,
        ),
        const SizedBox(height: 8),
        Text(
          '${_detailedRows.length} طالب',
          style: const TextStyle(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 12),
        RoleStatisticsStudentList(rows: _detailedRows),
      ],
    );
  }

  void _showAllDataNumbers(String? selectedBranch, String? selectedSection) {
    final filteredStudents = <Student>[];

    for (final supervisor in widget.director.supervisorsList) {
      final branchName =
          supervisor.supervisorInfo['branchName']?.toString() ?? '';

      for (final teacher in supervisor.teachersList) {
        for (final student in teacher.studentsList) {
          if (matchesDirectorSectionFilter(
            studentBranch: branchName,
            studentSection:
                student.studentInfo['sectionName']?.toString() ?? '',
            branchFilter: selectedBranch,
            sectionFilter: selectedSection,
          )) {
            filteredStudents.add(student);
          }
        }
      }
    }

    setState(() {
      totalStudents = filteredStudents.length;
      final uniqueSections =
          filteredStudents.map((student) => student.studentInfo['sectionName']).toSet();
      totalSections = uniqueSections.length;
      maleCount = filteredStudents
          .where((student) => student.studentInfo['studentGender'] == 'ذكر')
          .length;
      femaleCount = filteredStudents
          .where((student) => student.studentInfo['studentGender'] == 'أنثى')
          .length;
      malePercentage = totalStudents > 0 ? (maleCount / totalStudents) * 100 : 0;
      femalePercentage =
          totalStudents > 0 ? (femaleCount / totalStudents) * 100 : 0;
    });
  }

  Future<void> exportExcel() async {
    try {
      final excel = xls.Excel.createExcel();
      const sheetName = 'Feuille1';
      final sheet = excel[sheetName];

      sheet.appendRow([
        'رقم',
        'الاسم',
        'المستوى',
        'اسم الأستاذ',
        'اسم الحلقة',
        'العمر',
        'اسم الفرع',
        'الهاتف',
      ]);

      final rows = _detailedRows.isNotEmpty
          ? _detailedRows
          : _studentIndex.compileRows(
              searchQuery: searchQuery,
              ageFilter: selectedAgeFilter,
              levelFilter: selectedLevelFilter,
              branchFilter: selectedBranch,
              sectionFilter: selectedSection,
            );
      for (final row in rows) {
        sheet.appendRow([
          row.rank.toString(),
          row.name,
          row.level,
          row.teacher,
          row.section,
          row.age,
          row.branch ?? '',
          row.phone,
        ]);
      }

      final directory = await getExternalStorageDirectory();
      if (directory == null) {
        showToast("Erreur : impossible d'accéder au stockage");
        return;
      }

      final outputFile = '${directory.path}/statistiques_étudiants.xlsx';
      final file = File(outputFile);
      file.createSync(recursive: true);
      file.writeAsBytesSync(excel.encode()!);

      showToast('✅ Fichier exporté : ${file.path}');
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Statistiques des étudiants 📄',
      );
    } catch (e) {
      showToast('❌ Erreur : $e');
      log('❌ Erreur : $e');
    }
  }
}
