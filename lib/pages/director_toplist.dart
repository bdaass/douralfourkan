import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';
import '../widget/role_statistics_widgets.dart';
import '../widget/role_toplist_widgets.dart';
import 'package:excel/excel.dart' as xls;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';

class DirTOPPage extends StatefulWidget {
  final String directorName;
  final Director director;

  const DirTOPPage({
    super.key,
    required this.directorName,
    required this.director,
  });

  @override
  _DirTOPPageState createState() => _DirTOPPageState();
}

class _DirTOPPageState extends State<DirTOPPage> {
  final List<String> branchNames = [];
  String? selectedBranch = 'All';

  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
  String selectedMonth = getArabicMonths()[DateTime.now().month - 1];
  String selectedYear = DateTime.now().year.toString();

  @override
  void initState() {
    super.initState();
    for (final supervisor in widget.director.supervisorsList) {
      final branchName =
          supervisor.supervisorInfo['branchName'] as String? ?? 'Unknown';
      if (!branchNames.contains(branchName)) {
        branchNames.add(branchName);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _periodLabel {
    if (selectedMonth == 'كل الأشهر' && selectedYear == 'كل السنوات') {
      return 'كل الفترات';
    }
    if (selectedMonth == 'كل الأشهر') return selectedYear;
    if (selectedYear == 'كل السنوات') return selectedMonth;
    return '$selectedMonth $selectedYear';
  }

  @override
  Widget build(BuildContext context) {
    final rows = _compileToplistRows();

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
                RoleToplistHero(
                  subtitle: 'أفضل الطلاب على مستوى جميع الفروع',
                  periodLabel: _periodLabel,
                ),
                const SizedBox(height: 16),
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
                      onChanged: (value) {
                        if (value != null) setState(() => selectedBranch = value);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: RoleStatisticsFilterField(
                        label: 'السنة',
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: selectedYear,
                            items: ['كل السنوات', ...getYears()]
                                .map((y) => DropdownMenuItem(value: y, child: Text(y)))
                                .toList(),
                            onChanged: (value) {
                              if (value != null) setState(() => selectedYear = value);
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: RoleStatisticsFilterField(
                        label: 'الشهر',
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: selectedMonth,
                            items: ['كل الأشهر', ...getArabicMonths()]
                                .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                                .toList(),
                            onChanged: (value) {
                              if (value != null) setState(() => selectedMonth = value);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                RoleStatisticsSearchBar(
                  controller: _searchController,
                  onChanged: (q) => setState(() => searchQuery = q),
                  onExport: exportExcel,
                ),
                const SizedBox(height: 12),
                Text(
                  'أفضل ${rows.length} طالباً',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (rows.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  RoleToplistPodium(topThree: rows.take(3).toList()),
                ],
                const SizedBox(height: 12),
                RoleToplistStudentList(rows: rows),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<RoleStatisticsStudentRow> _compileToplistRows() {
    final studentData = widget.director.supervisorsList
        .expand((supervisor) => supervisor.teachersList
            .expand((teacher) => teacher.studentsList.map((student) => {
                  'student': student,
                  'branchName': supervisor.supervisorInfo['branchName']?.toString() ?? '',
                })))
        .where((data) {
          final student = data['student'] as Student;
          final branchName = data['branchName'] as String;
          final studentName = student.studentInfo['studentName']?.toString() ?? '';
          final teacherName = student.studentInfo['teacherName']?.toString() ?? '';
          final sectionName = student.studentInfo['sectionName']?.toString() ?? '';
          final matchesSearch = studentName.contains(searchQuery) ||
              teacherName.contains(searchQuery) ||
              sectionName.contains(searchQuery);
          final matchesBranch =
              selectedBranch == 'All' || branchName == selectedBranch;
          return matchesSearch && matchesBranch;
        })
        .toList();

    studentData.sort((a, b) {
      final sA = a['student'] as Student;
      final sB = b['student'] as Student;
      final levelA = recap2levels(
        sA.studentRecap,
        selectedYear: selectedYear,
        selectedMonth: selectedMonth,
      )[0];
      final levelB = recap2levels(
        sB.studentRecap,
        selectedYear: selectedYear,
        selectedMonth: selectedMonth,
      )[0];
      return levelB.compareTo(levelA);
    });

    return studentData.take(20).toList().asMap().entries.map((entry) {
      final index = entry.key;
      final data = entry.value;
      final student = data['student'] as Student;
      final branch = data['branchName'] as String;
      final pages = recap2levels(
        student.studentRecap,
        selectedYear: selectedYear,
        selectedMonth: selectedMonth,
      )[0];
      final phone = student.studentInfo['studentPhone']?.toString() ?? '';
      return RoleStatisticsStudentRow(
        rank: index + 1,
        name: student.studentInfo['studentName']?.toString() ?? 'N/A',
        level: pagesToJiz2(pages).toString(),
        teacher: student.studentInfo['teacherName']?.toString() ?? 'N/A',
        section: student.studentInfo['sectionName']?.toString() ?? 'N/A',
        age: safeCalculateAge(student.studentInfo['birthday']).toString(),
        phone: phone,
        branch: branch,
      );
    }).toList();
  }

  Future<void> exportExcel() async {
    try {
      final excel = xls.Excel.createExcel();
      final sheet = excel['Feuille1'];

      sheet.appendRow([
        'رقم',
        'الاسم',
        'المستوى',
        'الفرع',
        'اسم الأستاذ',
        'اسم الحلقة',
        'العمر',
      ]);

      final rows = _compileToplistRows();
      for (final row in rows) {
        sheet.appendRow([
          row.rank.toString(),
          row.name,
          row.level,
          row.branch ?? '',
          row.teacher,
          row.section,
          row.age,
        ]);
      }

      final directory = await getExternalStorageDirectory();
      if (directory == null) {
        showToast("❌ Impossible d'accéder au stockage");
        return;
      }

      final path = '${directory.path}/الاوائل.xlsx';
      final file = File(path)..createSync(recursive: true);
      file.writeAsBytesSync(excel.encode()!);

      showToast('✅ Fichier exporté : $path');
      await Share.shareXFiles([XFile(file.path)], text: 'قائمة الأوائل 📄');
    } catch (e) {
      showToast("❌ Erreur lors de l'export : $e");
    }
  }
}
