import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';

class TeacherSectionPanel extends StatefulWidget {
  final Teacher teacher;

  const TeacherSectionPanel({super.key, required this.teacher});

  @override
  State<TeacherSectionPanel> createState() => _TeacherSectionPanelState();
}

class _TeacherSectionPanelState extends State<TeacherSectionPanel> {
  String selectedMonth = 'كل الأشهر';
  String selectedYear = 'كل السنوات';
  late final List<String> months;
  late final List<String> years;
  List<TableRow> tableRows = [
    TableRow(children: List.generate(6, (_) => const SizedBox.shrink())),
  ];

  @override
  void initState() {
    super.initState();
    final currentYear = DateTime.now().year;
    years = ['كل السنوات', (currentYear - 1).toString(), currentYear.toString()];
    months = [
      'كل الأشهر',
      'كانون الثاني',
      'شباط',
      'آذار',
      'نيسان',
      'أيار',
      'حزيران',
      'تموز',
      'آب',
      'أيلول',
      'تشرين الأول',
      'تشرين الثاني',
      'كانون الأول',
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateTableData());
  }

  @override
  void didUpdateWidget(covariant TeacherSectionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teacher.studentsList.length != widget.teacher.studentsList.length ||
        oldWidget.teacher != widget.teacher) {
      _updateTableData();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.teacher.studentsList.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'لا يوجد طلاب لعرضهم في الجدول',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _buildMonthDropdown()),
            const SizedBox(width: 12),
            Expanded(child: _buildYearDropdown()),
          ],
        ),
        const SizedBox(height: 16),
        _buildTable(),
      ],
    );
  }

  Widget _buildMonthDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedMonth,
      decoration: InputDecoration(
        labelText: 'الشهر',
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      ),
      items: months
          .map((month) => DropdownMenuItem(value: month, child: Text(month)))
          .toList(),
      onChanged: (value) {
        setState(() {
          selectedMonth = value ?? selectedMonth;
          _updateTableData();
        });
      },
    );
  }

  Widget _buildYearDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedYear,
      decoration: InputDecoration(
        labelText: 'السنة',
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      ),
      items: years
          .map((year) => DropdownMenuItem(value: year, child: Text(year)))
          .toList(),
      onChanged: (value) {
        setState(() {
          selectedYear = value ?? selectedYear;
          _updateTableData();
        });
      },
    );
  }

  Widget _buildTable() {
    if (tableRows.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {
              0: FixedColumnWidth(110),
              1: FixedColumnWidth(80),
              2: FixedColumnWidth(90),
              3: FixedColumnWidth(90),
              4: FixedColumnWidth(70),
              5: FixedColumnWidth(100),
            },
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AppColors.primaryDark),
                children: [
                  _headerCell('الاسم'),
                  _headerCell('الحضور'),
                  _headerCell('الحفظ'),
                  _headerCell('المراجعة'),
                  _headerCell('العمر'),
                  _headerCell('الهاتف'),
                ],
              ),
              ...tableRows,
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.white,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _dataCell(String text, {bool alt = false}) {
    return Container(
      color: alt ? AppColors.infoBanner.withValues(alpha: 0.35) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13),
      ),
    );
  }

  void _updateTableData() {
    setState(() {
      tableRows = widget.teacher.studentsList.asMap().entries.map((entry) {
        final index = entry.key;
        final student = entry.value;
        final alt = index.isOdd;
        final attendance = _studentAttendance(student);
        final gradeValues = _studentGrades(student);
        final age = calculateAge(student.studentInfo['birthday']);
        final yearLabel = (age < 11 || age >= 100) ? 'سنوات' : 'سنة';
        final phone = student.studentInfo['studentPhone'].toString();

        return TableRow(
          children: [
            _dataCell(student.studentInfo['studentName'] ?? '—', alt: alt),
            _dataCell('${attendance[0]} / ${attendance[1]}', alt: alt),
            _dataCell(gradeValues[0] == 0 ? '0' : pagesToJiz2(gradeValues[0]), alt: alt),
            _dataCell(gradeValues[1] == 0 ? '0' : pagesToJiz2(gradeValues[1]), alt: alt),
            _dataCell('$age $yearLabel', alt: alt),
            TableCell(
              child: Container(
                color: alt ? AppColors.infoBanner.withValues(alpha: 0.35) : Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: GestureDetector(
                  onTap: () {
                    if (phone != 'N/A') {
                      final formatted = phone.replaceAll(RegExp(r'[^0-9]'), '');
                      openWhatsApp('+961$formatted');
                    }
                  },
                  child: Text(
                    phone,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.primary,
                      decoration: TextDecoration.underline,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }).toList();
    });
  }

  String _monthToNumber(String month) {
    const monthsMap = {
      'كانون الثاني': '01',
      'شباط': '02',
      'آذار': '03',
      'نيسان': '04',
      'أيار': '05',
      'حزيران': '06',
      'تموز': '07',
      'آب': '08',
      'أيلول': '09',
      'تشرين الأول': '10',
      'تشرين الثاني': '11',
      'كانون الأول': '12',
    };
    return monthsMap[month] ?? '';
  }

  List<int> _studentAttendance(Student student) {
    final stats = absenceStatsForStudent(
      student,
      selectedYear: selectedYear,
      selectedMonth: selectedMonth,
    );
    final present = stats[1] - stats[0];
    return [present, stats[1]];
  }

  List<int> _studentGrades(Student student) {
    if (student.studentRecap.isNotEmpty) {
      return recap2levels(
        student.studentRecap,
        selectedYear: selectedYear,
        selectedMonth: selectedMonth,
      );
    }
    return _calculateGradeForMonthYear(student.studentParts);
  }

  List<int> _calculateGradeForMonthYear(Map<String, dynamic> grade) {
    int nCount = 0;
    int rCount = 0;
    final groupedCounts = getGroupedCounts(grade);
    if (groupedCounts.isEmpty) return [0, 0];

    groupedCounts.forEach((year, months) {
      if (selectedYear == 'كل السنوات' || year == selectedYear) {
        months.forEach((month, counts) {
          if (selectedMonth == 'كل الأشهر' ||
              month.startsWith(_monthToNumber(selectedMonth))) {
            nCount += counts['N']!.round();
            rCount += counts['R']!.round();
          }
        });
      }
    });

    return [nCount, rCount];
  }
}
