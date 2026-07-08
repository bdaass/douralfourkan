import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import '../responsive_layout.dart';
import '../static_classes.dart';

/// Modern pill switch between student counts and detailed statistics.
class RoleStatisticsTabSwitch extends StatelessWidget {
  final bool showCounts;
  final ValueChanged<bool> onChanged;

  const RoleStatisticsTabSwitch({
    super.key,
    required this.showCounts,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EDF3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _TabChip(
            label: 'عدد الطلاب',
            icon: Icons.groups_rounded,
            selected: showCounts,
            onTap: () => onChanged(true),
          ),
          _TabChip(
            label: 'إحصائيات عامة',
            icon: Icons.analytics_rounded,
            selected: !showCounts,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? AppColors.primary : AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: selected ? AppColors.primaryDark : AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoleStatisticsHero extends StatelessWidget {
  final String subtitle;

  const RoleStatisticsHero({super.key, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: AppDecorations.heroCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'الإحصائيات',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class RoleStatisticsMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const RoleStatisticsMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.surfaceCard(accent: color),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: AppDecorations.iconTile(color),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class RoleStatisticsFilterField extends StatelessWidget {
  final String label;
  final Widget child;

  const RoleStatisticsFilterField({
    super.key,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: child,
        ),
      ],
    );
  }
}

class RoleStatisticsGenderPanel extends StatelessWidget {
  final int maleCount;
  final int femaleCount;
  final double malePercentage;
  final double femalePercentage;

  const RoleStatisticsGenderPanel({
    super.key,
    required this.maleCount,
    required this.femaleCount,
    required this.malePercentage,
    required this.femalePercentage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.surfaceCard(accent: AppColors.primary),
      child: Column(
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: CustomPaint(
              painter: GenderDistributionPainter(
                malePercentage,
                femalePercentage,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _GenderLegendTile(
                  icon: Icons.male_rounded,
                  label: 'ذكور',
                  count: maleCount,
                  percent: malePercentage,
                  color: const Color(0xFF1E88E5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _GenderLegendTile(
                  icon: Icons.female_rounded,
                  label: 'إناث',
                  count: femaleCount,
                  percent: femalePercentage,
                  color: const Color(0xFFEC407A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GenderLegendTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final double percent;
  final Color color;

  const _GenderLegendTile({
    required this.icon,
    required this.label,
    required this.count,
    required this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            '${percent.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class RoleStatisticsSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onExport;

  const RoleStatisticsSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: 'ابحث عن طالب، حلقة أو أستاذ...',
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onExport,
            borderRadius: BorderRadius.circular(14),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Icon(Icons.download_rounded, color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

class RoleStatisticsStudentRow {
  final int rank;
  final String name;
  final String level;
  final String teacher;
  final String section;
  final String age;
  final String phone;
  final String? branch;

  const RoleStatisticsStudentRow({
    required this.rank,
    required this.name,
    required this.level,
    required this.teacher,
    required this.section,
    required this.age,
    required this.phone,
    this.branch,
  });
}

/// Pre-indexed students with memoized page counts for fast statistics filtering.
class RoleStatisticsStudentIndex {
  final List<_IndexedStudent> _entries;

  RoleStatisticsStudentIndex._(this._entries);

  factory RoleStatisticsStudentIndex.fromSupervisor(Supervisor supervisor) {
    final branch = supervisor.supervisorInfo['branchName']?.toString();
    final entries = supervisor.teachersList
        .expand((teacher) => teacher.studentsList)
        .map(
          (student) => _IndexedStudent(
            student: student,
            pages: recap2levels(student.studentRecap)[0],
            branch: branch,
          ),
        )
        .toList();
    return RoleStatisticsStudentIndex._(entries);
  }

  factory RoleStatisticsStudentIndex.fromDirector(Director director) {
    final entries = <_IndexedStudent>[];
    for (final supervisor in director.supervisorsList) {
      final branch = supervisor.supervisorInfo['branchName']?.toString();
      for (final teacher in supervisor.teachersList) {
        for (final student in teacher.studentsList) {
          entries.add(
            _IndexedStudent(
              student: student,
              pages: recap2levels(student.studentRecap)[0],
              branch: branch,
            ),
          );
        }
      }
    }
    return RoleStatisticsStudentIndex._(entries);
  }

  List<RoleStatisticsStudentRow> compileRows({
    required String searchQuery,
    required String ageFilter,
    required String levelFilter,
    String? branchFilter,
    String? sectionFilter,
  }) {
    final filtered = _entries.where((entry) {
      final info = entry.student.studentInfo;
      final name = info['studentName']?.toString() ?? '';
      final teacher = info['teacherName']?.toString() ?? '';
      final section = info['sectionName']?.toString() ?? '';
      final matchesSearch = name.contains(searchQuery) ||
          teacher.contains(searchQuery) ||
          section.contains(searchQuery);
      final matchesBranch = branchFilter == null ||
          branchFilter == 'All' ||
          entry.branch == branchFilter;
      final matchesSection = matchesDirectorSectionFilter(
        studentBranch: entry.branch,
        studentSection: section,
        branchFilter: branchFilter,
        sectionFilter: sectionFilter,
      );
      final matchesAge = filterByAge(info, ageFilter);
      final matchesLevel = filterByLevel(entry.pages, levelFilter);
      return matchesSearch &&
          matchesBranch &&
          matchesSection &&
          matchesAge &&
          matchesLevel;
    }).toList();

    filtered.sort((a, b) => b.pages.compareTo(a.pages));

    return filtered.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      final info = item.student.studentInfo;
      final phone = info['studentPhone']?.toString() ?? '';
      return RoleStatisticsStudentRow(
        rank: index + 1,
        name: info['studentName']?.toString() ?? 'N/A',
        level: item.pages == 0 ? '0' : pagesToJiz2(item.pages).toString(),
        teacher: info['teacherName']?.toString() ?? 'N/A',
        section: info['sectionName']?.toString() ?? 'N/A',
        age: safeCalculateAge(info['birthday']).toString(),
        phone: phone,
        branch: item.branch,
      );
    }).toList();
  }
}

class _IndexedStudent {
  final Student student;
  final int pages;
  final String? branch;

  const _IndexedStudent({
    required this.student,
    required this.pages,
    this.branch,
  });
}

/// Composite section key when filtering across branches: `branch§§section`.
const String kDirectorSectionKeySep = '§§';

bool matchesDirectorSectionFilter({
  required String? studentBranch,
  required String studentSection,
  String? branchFilter,
  String? sectionFilter,
}) {
  final branch = branchFilter ?? 'All';
  final section = sectionFilter ?? 'All';

  if (section == 'All') {
    return branch == 'All' || studentBranch == branch;
  }

  if (branch != 'All') {
    return studentBranch == branch && studentSection == section;
  }

  if (section.contains(kDirectorSectionKeySep)) {
    final sepIndex = section.indexOf(kDirectorSectionKeySep);
    final filterBranch = section.substring(0, sepIndex);
    final filterSection = section.substring(sepIndex + kDirectorSectionKeySep.length);
    return studentBranch == filterBranch && studentSection == filterSection;
  }

  return false;
}

String directorSectionFilterKey(String branch, String section) {
  return '$branch$kDirectorSectionKeySep$section';
}

/// Keeps both statistics tabs mounted for instant switching.
class RoleStatisticsTabBody extends StatelessWidget {
  final bool showCounts;
  final Widget numbersTab;
  final Widget detailedTab;

  const RoleStatisticsTabBody({
    super.key,
    required this.showCounts,
    required this.numbersTab,
    required this.detailedTab,
  });

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: showCounts ? 0 : 1,
      sizing: StackFit.loose,
      children: [
        numbersTab,
        detailedTab,
      ],
    );
  }
}

class RoleStatisticsStudentList extends StatelessWidget {
  final List<RoleStatisticsStudentRow> rows;

  const RoleStatisticsStudentList({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: AppDecorations.surfaceCard(),
        child: Column(
          children: [
            Icon(Icons.person_search_rounded, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'لا توجد نتائج مطابقة',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rows.length,
      itemBuilder: (context, index) => _StudentCard(row: rows[index]),
    );
  }
}

class _StudentCard extends StatelessWidget {
  final RoleStatisticsStudentRow row;

  const _StudentCard({required this.row});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppDecorations.surfaceCard(accent: AppColors.primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${row.rank}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  row.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  row.level,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE65100),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(icon: Icons.school_rounded, label: row.teacher),
              _InfoChip(icon: Icons.menu_book_rounded, label: row.section),
              if (row.branch != null)
                _InfoChip(icon: Icons.location_city_rounded, label: row.branch!),
              _InfoChip(icon: Icons.cake_rounded, label: '${row.age} سنة'),
              if (row.phone.isNotEmpty && row.phone != 'N/A')
                _PhoneChip(phone: row.phone),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.primaryDark),
          ),
        ],
      ),
    );
  }
}

class _PhoneChip extends StatelessWidget {
  final String phone;

  const _PhoneChip({required this.phone});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.infoBanner,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () {
          final formatted = phone.replaceAll(RegExp(r'[^0-9]'), '');
          if (formatted.isNotEmpty) openWhatsApp('+961$formatted');
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.phone_rounded, size: 14, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                phone,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps statistics page body below the role toolbar.
class RoleStatisticsScaffold extends StatelessWidget {
  final Widget toolbar;
  final Widget body;

  const RoleStatisticsScaffold({
    super.key,
    required this.toolbar,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          toolbar,
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                r.horizontalPadding,
                8,
                r.horizontalPadding,
                24,
              ),
              child: body,
            ),
          ),
        ],
      ),
    );
  }
}
