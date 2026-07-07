import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../student_session_cache.dart';
import '../teacher_session_cache.dart';
import '../web.dart';
import 'modify_password.dart';
import '../widget/student_page_layout.dart';
import '../widget/student_topmenu.dart';

enum _AttendanceFilter { all, present, absent }

class _AttendanceRecord {
  final String year;
  final int day;
  final int month;
  final bool isPresent;

  const _AttendanceRecord({
    required this.year,
    required this.day,
    required this.month,
    required this.isPresent,
  });

  DateTime get date => DateTime(int.parse(year), month, day);

  String get dayMonthKey => '$day-$month';
}

class _MonthGroup {
  final String year;
  final int month;
  final List<_AttendanceRecord> records;

  const _MonthGroup({
    required this.year,
    required this.month,
    required this.records,
  });

  int get presentCount => records.where((r) => r.isPresent).length;
  int get absentCount => records.length - presentCount;
  double get rate =>
      records.isEmpty ? 0 : presentCount / records.length;
}

class AttendancePage extends StatefulWidget {
  final String studentName;
  final Student student;

  const AttendancePage({
    super.key,
    required this.studentName,
    required this.student,
  });

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late Student student;
  late ScrollController _scrollController;

  String? _selectedYear;
  _AttendanceFilter _filter = _AttendanceFilter.all;

  @override
  void initState() {
    super.initState();
    student = widget.student;
    _scrollController = ScrollController();
    final years = _sortedYears();
    if (years.isNotEmpty) _selectedYear = years.first;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pullRefresh() async {
    try {
      if (globalcurrentusertype == 'student') {
        final section = student.studentInfo['sectionName']?.toString() ?? '';
        if (section.isEmpty) return;

        final info = await downloadStudentDatabase(
          section: section,
          studentName: widget.studentName,
          studentId: student.studentInfo['studentID']?.toString(),
          mode: StudentSyncMode.light,
          clearLocal: false,
          existingParts: student.studentParts,
        );

        if (!mounted) return;
        setState(() {
          student = Student(
            studentInfo: Map<String, dynamic>.from(
              info['studentInfo'] ?? student.studentInfo,
            ),
            studentParts: student.studentParts,
            studentAttendances: Map<String, dynamic>.from(
              info['studentAttendances'] ?? {},
            ),
            studentHomeworks: student.studentHomeworks,
            studentRecap: student.studentRecap,
          );
          final years = _sortedYears();
          if (years.isNotEmpty &&
              (_selectedYear == null || !years.contains(_selectedYear))) {
            _selectedYear = years.first;
          }
        });
        StudentSessionCache.patchFromStudent(
          globalcurrentuserbranch,
          widget.studentName,
          student,
        );
        return;
      }

      if (globalcurrentusertype == 'teacher') {
        final studentId = student.studentInfo['studentID']?.toString() ?? '';
        final section = student.studentInfo['sectionName']?.toString() ?? '';
        if (studentId.isEmpty || section.isEmpty) return;

        final attendances = await fetchAndSaveAttendances(
          studentID: studentId,
          sectionName: section,
        );

        if (!mounted) return;
        setState(() {
          student = Student(
            studentInfo: student.studentInfo,
            studentParts: student.studentParts,
            studentAttendances: attendances,
            studentHomeworks: student.studentHomeworks,
            studentRecap: student.studentRecap,
          );
          final years = _sortedYears();
          if (years.isNotEmpty &&
              (_selectedYear == null || !years.contains(_selectedYear))) {
            _selectedYear = years.first;
          }
        });

        final teacherName =
            student.studentInfo['teacherName']?.toString() ?? globalcurrentusername;
        TeacherSessionCache.patchStudent(
          globalcurrentuserbranch,
          teacherName,
          student,
        );
      }
    } catch (e) {
      showToast('تعذّر تحديث الحضور');
    }
  }

  bool _isPresent(dynamic value) {
    if (value is bool) return value;
    return value.toString().toLowerCase() == 'true';
  }

  List<String> _sortedYears() {
    return student.studentAttendances.keys.toList()
      ..sort((a, b) => int.parse(b).compareTo(int.parse(a)));
  }

  List<_AttendanceRecord> _allRecords() {
    final records = <_AttendanceRecord>[];
    student.studentAttendances.forEach((year, monthDayMap) {
      if (monthDayMap is! Map) return;
      monthDayMap.forEach((dayMonth, value) {
        final parts = dayMonth.toString().split('-');
        if (parts.length != 2) return;
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        if (day == null || month == null) return;
        records.add(_AttendanceRecord(
          year: year,
          day: day,
          month: month,
          isPresent: _isPresent(value),
        ));
      });
    });
    records.sort((a, b) => b.date.compareTo(a.date));
    return records;
  }

  List<_AttendanceRecord> _filteredRecords() {
    return _allRecords().where((record) {
      if (_selectedYear != null && record.year != _selectedYear) return false;
      switch (_filter) {
        case _AttendanceFilter.present:
          return record.isPresent;
        case _AttendanceFilter.absent:
          return !record.isPresent;
        case _AttendanceFilter.all:
          return true;
      }
    }).toList();
  }

  List<_MonthGroup> _monthGroups(List<_AttendanceRecord> records) {
    final map = <String, List<_AttendanceRecord>>{};
    for (final record in records) {
      final key = '${record.year}-${record.month}';
      map.putIfAbsent(key, () => []).add(record);
    }

    final groups = map.entries.map((entry) {
      final parts = entry.key.split('-');
      final year = parts[0];
      final month = int.parse(parts[1]);
      final sorted = List<_AttendanceRecord>.from(entry.value)
        ..sort((a, b) => b.day.compareTo(a.day));
      return _MonthGroup(year: year, month: month, records: sorted);
    }).toList();

    groups.sort((a, b) {
      final yearCmp = int.parse(b.year).compareTo(int.parse(a.year));
      if (yearCmp != 0) return yearCmp;
      return b.month.compareTo(a.month);
    });
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final layout = StudentPageLayout.of(context);
    final teacherName = student.studentInfo['teacherName']?.toString() ?? '';
    final section = student.studentInfo['sectionName']?.toString() ?? '';
    final records = _filteredRecords();
    final monthGroups = _monthGroups(records);
    final years = _sortedYears();

    return ResponsiveScaffold(
      body: WillPopScope(
        onWillPop: () async {
          if (globalcurrentusertype == 'student') {
            Navigator.pop(context);
            return false;
          }
          if (globalcurrentusertype == 'teacher') {
            Navigator.pop(context);
            return false;
          }
          return true;
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              TopMenu(
                usertype:
                    globalcurrentusertype == 'student' ? 'طالب' : 'أستاذ',
                studentName: student.studentInfo['studentName'] ?? '',
                teacherName: teacherName,
                branch: globalcurrentuserbranch,
                section: section,
                modifyPassword: modifyPassword,
                logout: logout,
                studentID: student.studentInfo['studentID'],
                showBackArrow: true,
                showMenu: globalcurrentusertype == 'student',
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _pullRefresh,
                  child: Padding(
                    padding: layout.pagePadding(),
                    child: layout.constrainContent(
                      _allRecords().isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height: layout.contentHeight * 0.5,
                                  child: _buildEmptyState(layout),
                                ),
                              ],
                            )
                          : ListView(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 16),
                              children: [
                                _buildSummaryCard(layout, records),
                                const SizedBox(height: 10),
                                if (years.length > 1) ...[
                                  _buildYearSelector(years, layout),
                                  const SizedBox(height: 8),
                                ],
                                _buildFilterChips(layout),
                                const SizedBox(height: 10),
                                if (records.isEmpty)
                                  _buildNoResultsState(layout)
                                else
                                  ...monthGroups.map(
                                    (group) => Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: _buildMonthCard(group, layout),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(StudentPageLayout layout) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_busy_rounded,
            size: 64,
            color: AppColors.primary.withOpacity( 0.45),
          ),
          const SizedBox(height: 16),
          Text(
            'لا يوجد سجل حضور بعد',
            style: TextStyle(
              fontSize: layout.titleFontSize(normal: 18, compact: 16),
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'سيظهر هنا سجل أيام الحضور والغياب',
            style: TextStyle(
              fontSize: layout.bodyFontSize(normal: 14, compact: 13),
              color: Colors.black38,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState(StudentPageLayout layout) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(Icons.filter_alt_off_rounded, color: Colors.grey.shade400, size: 40),
          const SizedBox(height: 12),
          Text(
            'لا توجد أيام تطابق الفلتر المحدد',
            style: TextStyle(
              fontSize: layout.bodyFontSize(),
              color: Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    StudentPageLayout layout,
    List<_AttendanceRecord> records,
  ) {
    final present = records.where((r) => r.isPresent).length;
    final absent = records.length - present;
    final rate = records.isEmpty ? 0.0 : present / records.length;

    return Container(
      padding: EdgeInsets.all(layout.isCompact ? 10 : 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.18),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.fact_check_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _selectedYear != null
                      ? 'ملخص الحضور — $_selectedYear'
                      : 'ملخص الحضور',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: layout.titleFontSize(normal: 15, compact: 14),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _summaryStat(
                  label: 'حاضر',
                  value: '$present',
                  icon: Icons.check_circle_rounded,
                  color: const Color(0xFF81C784),
                  layout: layout,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _summaryStat(
                  label: 'غائب',
                  value: '$absent',
                  icon: Icons.cancel_rounded,
                  color: const Color(0xFFE57373),
                  layout: layout,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _summaryStat(
                  label: 'النسبة',
                  value: '${(rate * 100).round()}%',
                  icon: Icons.pie_chart_rounded,
                  color: const Color(0xFF64B5F6),
                  layout: layout,
                ),
              ),
            ],
          ),
          if (records.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: rate,
                minHeight: 4,
                backgroundColor: Colors.white.withOpacity(0.25),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryStat({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required StudentPageLayout layout,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: layout.isCompact ? 5 : 6,
        horizontal: 4,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: layout.titleFontSize(normal: 17, compact: 15),
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: layout.bodyFontSize(normal: 10, compact: 9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearSelector(List<String> years, StudentPageLayout layout) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(
        children: years.map((year) {
          final selected = _selectedYear == year;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: FilterChip(
              label: Text(year),
              selected: selected,
              onSelected: (_) => setState(() => _selectedYear = year),
              selectedColor: AppColors.primary.withOpacity( 0.2),
              checkmarkColor: AppColors.primaryDark,
              labelStyle: TextStyle(
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? AppColors.primaryDark : Colors.black87,
                fontSize: layout.bodyFontSize(normal: 14, compact: 13),
              ),
              side: BorderSide(
                color: selected ? AppColors.primary : Colors.grey.shade300,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFilterChips(StudentPageLayout layout) {
    return Row(
      children: [
        _filterChip('الكل', _AttendanceFilter.all, layout),
        const SizedBox(width: 8),
        _filterChip('حاضر', _AttendanceFilter.present, layout),
        const SizedBox(width: 8),
        _filterChip('غائب', _AttendanceFilter.absent, layout),
        const Spacer(),
        _legendDot(
          color: const Color(0xFF43A047),
          label: 'حاضر',
          layout: layout,
        ),
        const SizedBox(width: 12),
        _legendDot(
          color: const Color(0xFFE53935),
          label: 'غائب',
          layout: layout,
        ),
      ],
    );
  }

  Widget _filterChip(
    String label,
    _AttendanceFilter value,
    StudentPageLayout layout,
  ) {
    final selected = _filter == value;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = value),
      selectedColor: AppColors.primary.withOpacity( 0.15),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        fontSize: layout.bodyFontSize(normal: 13, compact: 12),
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        color: selected ? AppColors.primaryDark : Colors.black87,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _legendDot({
    required Color color,
    required String label,
    required StudentPageLayout layout,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: layout.bodyFontSize(normal: 11, compact: 10),
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  Widget _buildMonthCard(_MonthGroup group, StudentPageLayout layout) {
    final monthName = getMonthNameInArabic(group.month.toString().padLeft(2, '0'));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              layout.isCompact ? 10 : 12,
              layout.isCompact ? 8 : 10,
              layout.isCompact ? 10 : 12,
              6,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        monthName,
                        style: TextStyle(
                          fontSize: layout.titleFontSize(normal: 14, compact: 13),
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      Text(
                        '${group.presentCount} حاضر · ${group.absentCount} غائب',
                        style: TextStyle(
                          fontSize: layout.bodyFontSize(normal: 11, compact: 10),
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _rateColor(group.rate).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${(group.rate * 100).round()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: layout.bodyFontSize(normal: 12, compact: 11),
                      color: _rateColor(group.rate),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: layout.isCompact ? 10 : 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: group.rate,
                minHeight: 3,
                backgroundColor: Colors.grey.shade100,
                valueColor: AlwaysStoppedAnimation<Color>(_rateColor(group.rate)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.fromLTRB(
              layout.isCompact ? 6 : 8,
              0,
              layout.isCompact ? 6 : 8,
              layout.isCompact ? 8 : 10,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = layout.isWide
                    ? 9
                    : layout.isCompact
                        ? 5
                        : 6;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                    childAspectRatio: layout.isCompact ? 1.05 : 1.1,
                  ),
                  itemCount: group.records.length,
                  itemBuilder: (context, index) =>
                      _buildDayTile(group.records[index], layout),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _rateColor(double rate) {
    if (rate >= 0.85) return const Color(0xFF43A047);
    if (rate >= 0.6) return const Color(0xFFF9A825);
    return const Color(0xFFE53935);
  }

  Widget _buildDayTile(_AttendanceRecord record, StudentPageLayout layout) {
    final present = record.isPresent;
    final bgColor = present
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFFFEBEE);
    final borderColor = present
        ? const Color(0xFF43A047)
        : const Color(0xFFE53935);
    final icon = present ? Icons.check_rounded : Icons.close_rounded;

    final dayLabel = getDayNameInArabic(
      record.dayMonthKey,
      record.year,
    );
    final weekday = dayLabel.split(' ').first;
    final dayNumber = record.day.toString();

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor.withOpacity(0.45)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            dayNumber,
            style: TextStyle(
              fontSize: layout.titleFontSize(normal: 14, compact: 13),
              fontWeight: FontWeight.bold,
              color: borderColor,
              height: 1,
            ),
          ),
          Text(
            weekday,
            style: TextStyle(
              fontSize: layout.bodyFontSize(normal: 8, compact: 7),
              color: Colors.black54,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Icon(icon, size: 10, color: borderColor),
        ],
      ),
    );
  }
}
