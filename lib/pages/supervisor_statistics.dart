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

///////////////////////////////////////////////////////////////////// Supervisor Statistics/numbers
class SupStatisticsPage extends StatefulWidget {
  final String supervisorName;
  final Supervisor supervisor;

  const SupStatisticsPage({
    super.key,
    required this.supervisorName,
    required this.supervisor,
  });

  @override
  _SupStatisticsPageState createState() => _SupStatisticsPageState();
}

class _SupStatisticsPageState extends State<SupStatisticsPage> {
  bool isRightButtonSelected = true;

  String? selectedSection = 'All';
  late List<String> sectionNames;
  int totalStudents = 0;
  double malePercentage = 0.0;
  double femalePercentage = 0.0;
  int maleCount = 0;
  int femaleCount = 0;

  int totalStudentsAllSections = 0;
  int maleCountAllSections = 0;
  int femaleCountAllSections = 0;
  double malePercentageAllSections = 0.0;
  double femalePercentageAllSections = 0.0;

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
    globalcurrentusertype = 'supervisor';
    globalcurrentuserbranch = globalcurrentuserbranch;
    globalcurrentusername = widget.supervisorName;
    isRightButtonSelected = true;

    sectionNames = widget.supervisor.teachersList
        .expand((teacher) => teacher.studentsList
            .map((student) => student.studentInfo['sectionName'] as String? ?? 'Unknown'))
        .toSet()
        .toList();
    _studentIndex = RoleStatisticsStudentIndex.fromSupervisor(widget.supervisor);
    _showAllSectionsData();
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
    );
    if (notify && mounted) setState(() {});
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
              supervisorName: widget.supervisorName,
              usertype: 'supervisor',
              modifyPassword: (supervisorName) {
                modifyPassword(context, supervisorName, 'section');
              },
              logout: (supervisorID) => logout(supervisorID),
              showBackArrow: true,
              onBackPressed: () => Navigator.of(context).pop(),
              showMenu: false,
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RoleStatisticsHero(
                  subtitle: 'متابعة أعداد الطلاب ومستويات الحفظ في الفرع',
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
    final students =
        selectedSection == 'All' ? totalStudentsAllSections : totalStudents;
    final males = selectedSection == 'All' ? maleCountAllSections : maleCount;
    final females =
        selectedSection == 'All' ? femaleCountAllSections : femaleCount;
    final malePct =
        selectedSection == 'All' ? malePercentageAllSections : malePercentage;
    final femalePct = selectedSection == 'All'
        ? femalePercentageAllSections
        : femalePercentage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoleStatisticsFilterField(
          label: 'الحلقة',
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selectedSection,
              items: [
                const DropdownMenuItem(value: 'All', child: Text('كل الحلقات')),
                ...sectionNames.map(
                  (s) => DropdownMenuItem(value: s, child: Text(s)),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  selectedSection = value;
                  if (value == 'All') {
                    _showAllSectionsData();
                  } else {
                    _updateSectionData(value);
                  }
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: RoleStatisticsMetricCard(
                label: 'الحلقات',
                value: '${widget.supervisor.teachersList.length}',
                icon: Icons.menu_book_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RoleStatisticsMetricCard(
                label: 'الطلاب',
                value: '$students',
                icon: Icons.groups_rounded,
                color: const Color(0xFF29B6F6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RoleStatisticsGenderPanel(
          maleCount: males,
          femaleCount: females,
          malePercentage: malePct,
          femalePercentage: femalePct,
        ),
      ],
    );
  }

  Widget _buildDetailedTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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

  void _updateSectionData(String section) {
    final studentsInSection = widget.supervisor.teachersList
        .expand((teacher) => teacher.studentsList)
        .where((student) => student.studentInfo['sectionName'] == section)
        .toList();

    setState(() {
      totalStudents = studentsInSection.length;
      maleCount = studentsInSection
          .where((student) => student.studentInfo['studentGender'] == 'ذكر')
          .length;
      femaleCount = studentsInSection
          .where((student) => student.studentInfo['studentGender'] == 'أنثى')
          .length;
      malePercentage = totalStudents > 0 ? (maleCount / totalStudents) * 100 : 0;
      femalePercentage =
          totalStudents > 0 ? (femaleCount / totalStudents) * 100 : 0;
    });
  }

  void _showAllSectionsData() {
    final allStudents = widget.supervisor.teachersList
        .expand((teacher) => teacher.studentsList)
        .toList();

    setState(() {
      totalStudentsAllSections = allStudents.length;
      maleCountAllSections = allStudents
          .where((student) => student.studentInfo['studentGender'] == 'ذكر')
          .length;
      femaleCountAllSections = allStudents
          .where((student) => student.studentInfo['studentGender'] == 'أنثى')
          .length;
      malePercentageAllSections = totalStudentsAllSections > 0
          ? (maleCountAllSections / totalStudentsAllSections) * 100
          : 0;
      femalePercentageAllSections = totalStudentsAllSections > 0
          ? (femaleCountAllSections / totalStudentsAllSections) * 100
          : 0;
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
        'الهاتف',
      ]);

      final rows = _detailedRows.isNotEmpty
          ? _detailedRows
          : _studentIndex.compileRows(
              searchQuery: searchQuery,
              ageFilter: selectedAgeFilter,
              levelFilter: selectedLevelFilter,
            );
      for (final row in rows) {
        sheet.appendRow([
          row.rank.toString(),
          row.name,
          row.level,
          row.teacher,
          row.section,
          row.age,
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
