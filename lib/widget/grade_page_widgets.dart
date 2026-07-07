import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import '../grade_offline_sync.dart';
import '../static_classes.dart';

/// Brand-aligned colors for memorization grades.
class GradeColors {
  static const newMemorization = Color(0xFF3949AB);
  static const revision = Color(0xFF43A047);
  static const pendingNew = Color(0xFFFF9800);
  static const pendingRevision = Color(0xFFFF7043);
  static const recencyFresh = Color(0xFF66BB6A);
  static const recencyMedium = Color(0xFFFFB74D);
  static const recencyStale = Color(0xFFEF5350);
  static const tileTrack = Color(0xFFECEFF1);
}

/// Three-way mode switch: مستوى الحفظ | الجدول الزمني | سجل الحفظ
class GradeModeSelector extends StatelessWidget {
  final String selectedMode;
  final ValueChanged<String> onModeChanged;
  final double fontSize;

  const GradeModeSelector({
    super.key,
    required this.selectedMode,
    required this.onModeChanged,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    const modes = [
      ('right', 'مستوى الحفظ'),
      ('middle', 'الجدول الزمني'),
      ('left', 'سجل الحفظ'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: modes.map((mode) {
          final selected = selectedMode == mode.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => onModeChanged(mode.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  mode.$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected ? Colors.white : AppColors.primaryDark,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Recency legend for memorization level view.
class GradeRecencyLegend extends StatelessWidget {
  final double fontSize;

  const GradeRecencyLegend({super.key, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.infoBanner,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'آخر تعديل منذ',
            style: TextStyle(
              fontSize: fontSize + 1,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _chip(GradeColors.recencyStale, 'أكثر من شهرين', fontSize),
              _chip(GradeColors.recencyMedium, 'أكثر من شهر', fontSize),
              _chip(GradeColors.recencyFresh, 'أقل من شهر', fontSize),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(Color color, String label, double size) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: size, color: Colors.black87)),
      ],
    );
  }
}

/// New vs revision legend for history / timeline tabs.
class GradeTypeLegend extends StatelessWidget {
  const GradeTypeLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _item(GradeColors.newMemorization, 'جديد'),
          const SizedBox(width: 16),
          _item(GradeColors.revision, 'مراجعة'),
        ],
      ),
    );
  }

  Widget _item(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.black87)),
      ],
    );
  }
}

/// Expandable section header (جزء عم، تبارك، باقي الأجزاء).
class GradeSectionHeader extends StatelessWidget {
  final String title;
  final bool expanded;
  final VoidCallback onTap;
  final double fontSize;

  const GradeSectionHeader({
    super.key,
    required this.title,
    required this.expanded,
    required this.onTap,
    this.fontSize = 15,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withOpacity(0.12),
                AppColors.primary.withOpacity(0.04),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              Icon(Icons.menu_book_rounded, color: AppColors.primaryDark, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: fontSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(
                expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Teacher action: mark full juz at once.
class GradeFullPartButton extends StatelessWidget {
  final VoidCallback onPressed;

  const GradeFullPartButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.check_circle_outline, size: 18),
          label: const Text('الجزء كاملاً'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            side: BorderSide(color: AppColors.primary.withOpacity(0.5)),
            padding: const EdgeInsets.symmetric(vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
    );
  }
}

/// Surah progress chip used in AMMA / TABARAK grids.
class GradeSurahTile extends StatelessWidget {
  final double width;
  final double height;
  final String label;
  final double completedPercentage;
  final Color progressColor;
  final VoidCallback? onTap;

  const GradeSurahTile({
    super.key,
    required this.width,
    this.height = 36,
    required this.label,
    required this.completedPercentage,
    required this.progressColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
          color: GradeColors.tileTrack,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (completedPercentage > 0)
              Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: completedPercentage.clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: ColoredBox(color: progressColor),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Center(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                    height: 1.1,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular part progress card for juz 1–28.
class GradePartTile extends StatelessWidget {
  final Widget progressWidget;
  final String label;
  final VoidCallback? onTap;
  final double fontSize;

  const GradePartTile({
    super.key,
    required this.progressWidget,
    required this.label,
    this.onTap,
    this.fontSize = 13,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        margin: const EdgeInsets.all(5),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            progressWidget,
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Student sync status row.
class GradeSyncBar extends StatelessWidget {
  final String lastUpdateText;
  final VoidCallback onSync;
  final double fontSize;

  const GradeSyncBar({
    super.key,
    required this.lastUpdateText,
    required this.onSync,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.sync_rounded, color: AppColors.primary, size: 22),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: onSync,
            tooltip: 'تحديث',
          ),
          Expanded(
            child: Text(
              'آخر تحديث: منذ $lastUpdateText',
              style: TextStyle(fontSize: fontSize, color: Colors.black54),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// White card wrapper for expandable grade sections.
class GradeSectionPanel extends StatelessWidget {
  final Widget child;
  final double? height;

  const GradeSectionPanel({
    super.key,
    required this.child,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final panel = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: child,
    );

    if (height != null) {
      return SizedBox(height: height, child: panel);
    }
    return panel;
  }
}

/// Timeline of memorization entries with optional multi-select delete for teachers.
class StudyTimelineDisplay extends StatefulWidget {
  final Map<String, dynamic> studentParts;
  final String branch;
  final String section;
  final String studentId;
  final String teacherName;
  final String studentName;
  final String userType;
  final Future<void> Function(Map<String, dynamic> change)? onGradesChanged;
  final Future<void> Function(List<Map<String, dynamic>> changes)?
      onBatchGradesChanged;

  const StudyTimelineDisplay({
    super.key,
    required this.studentParts,
    required this.branch,
    required this.section,
    required this.studentId,
    required this.teacherName,
    required this.studentName,
    required this.userType,
    this.onGradesChanged,
    this.onBatchGradesChanged,
  });

  @override
  State<StudyTimelineDisplay> createState() => _StudyTimelineDisplayState();
}

class _StudyTimelineDisplayState extends State<StudyTimelineDisplay> {
  final Set<String> _selectedKeys = {};

  bool get _isTeacher => widget.userType == 'teacher';

  static const _newColor = Color.fromARGB(255, 28, 12, 172);
  static const _revisionColor = Color.fromARGB(255, 57, 207, 132);

  String _rowKey(Map<String, dynamic> row) =>
      '${row['partId']}|${row['pageId']}|${row['studyDate']}|${row['dateWithPrefix']}';

  List<Map<String, dynamic>> _buildRowData() {
    if (widget.studentParts.isEmpty) return [];

    final ammaItem = AMMAItem();
    final tabarakItem = TABARAKItem();
    final rowData = <Map<String, dynamic>>[];

    widget.studentParts.forEach((partKey, partValue) {
      if (partValue is! Map) return;

      var rawPartId = partValue['partID']?.toString() ?? '';
      if (rawPartId.isEmpty) rawPartId = partKey.toString();
      final isAmmaOrTabarak = rawPartId == 'AMMA' || rawPartId == 'TABARAK';
      var partLabel = rawPartId;
      if (rawPartId == 'AMMA') partLabel = 'عم';
      if (rawPartId == 'TABARAK') partLabel = 'تبارك';

      final pages = partValue['pages'];
      if (pages is! Map) return;

      pages.forEach((pageKey, pageValue) {
        if (pageValue is! Map) return;

        final pageId = pageKey.toString();
        final pageNumber = isAmmaOrTabarak
            ? pageId
            : (pageValue['pagenumber'] ?? pageKey).toString();
        final toAya = int.tryParse(pageValue['toAya']?.toString() ?? '') ?? -1;
        final pageCount = pageValue['pagenumber']?.toString() ?? '';
        final studyHistoryRaw = pageValue['studyHistory'];

        if (isAmmaOrTabarak) {
          final items =
              rawPartId == 'AMMA' ? ammaItem.items : tabarakItem.items;
          final isMaxAya = items.any((item) {
            final parts = item.split('-');
            return parts.length > 1 &&
                parts[1] == toAya.toString() &&
                parts[0] == pageNumber;
          });
          if (!isMaxAya) return;
        }

        final studyHistory = <String>[];
        if (studyHistoryRaw is String) {
          studyHistory.addAll(
            studyHistoryRaw.split(',').map((item) => item.trim()),
          );
        } else if (studyHistoryRaw is List) {
          studyHistory.addAll(studyHistoryRaw.map((e) => e.toString()));
        }

        for (final study in studyHistory) {
          if (study.isEmpty) continue;
          final dateWithPrefix = study;
          final isPending = GradeOfflineSync.isPendingEntry(dateWithPrefix);
          if (!_isTeacher && isPending) continue;
          final normalized = GradeOfflineSync.fromPendingEntry(dateWithPrefix);
          final isNew = normalized.startsWith('N-');
          final studyDate = normalized.replaceFirst(RegExp(r'^[NR]-'), '');

          rowData.add({
            'partId': rawPartId,
            'partLabel': partLabel,
            'pageId': pageId,
            'pageNumber': pageNumber,
            'studyDate': studyDate,
            'dateWithPrefix': dateWithPrefix,
            'textColor': isPending
                ? (isNew ? GradeColors.pendingNew : GradeColors.pendingRevision)
                : (isNew ? _newColor : _revisionColor),
            'status': isNew ? 'New' : 'Revision',
            'pageCount': pageCount,
            'isPending': isPending,
          });
        }
      });
    });

    rowData.sort((a, b) => b['studyDate'].compareTo(a['studyDate']));
    return rowData;
  }

  void _toggleRow(Map<String, dynamic> row, bool? selected) {
    final key = _rowKey(row);
    setState(() {
      if (selected == true) {
        _selectedKeys.add(key);
      } else {
        _selectedKeys.remove(key);
      }
    });
  }

  void _toggleSelectAll(List<Map<String, dynamic>> rows, bool selectAll) {
    setState(() {
      if (selectAll) {
        _selectedKeys.addAll(rows.map(_rowKey));
      } else {
        _selectedKeys.clear();
      }
    });
  }

  Future<void> _confirmDeleteSelected(List<Map<String, dynamic>> rows) async {
    final selectedRows = rows
        .where((row) => _selectedKeys.contains(_rowKey(row)))
        .toList();
    if (selectedRows.isEmpty) return;

    final count = selectedRows.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text(
          count == 1
              ? 'هل أنت متأكد أنك تريد حذف هذه الصفحة؟ لا يمكن التراجع عن هذا الإجراء.'
              : 'هل أنت متأكد أنك تريد حذف $count صفحات؟ لا يمكن التراجع عن هذا الإجراء.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final items = selectedRows
        .map(
          (row) => {
            'partId': row['partId'],
            'pageId': row['pageId'],
            'selectedDate': row['studyDate'],
            'dateWithPrefix': row['dateWithPrefix'],
            'status': row['status'],
            'pageCount': row['pageCount'],
          },
        )
        .toList();

    if (items.length == 1 && widget.onGradesChanged != null) {
      final row = selectedRows.first;
      await detetePage(
        widget.branch,
        widget.section,
        widget.studentId,
        row['partId'] as String,
        row['pageId'] as String,
        row['status'] as String,
        row['studyDate'] as String,
        row['pageCount'] as String,
        context,
        widget.teacherName,
        widget.studentName,
        widget.userType,
        storedDateWithPrefix: row['dateWithPrefix'] as String?,
        onGradesChanged: widget.onGradesChanged,
      );
    } else {
      await deleteTimelinePagesBatch(
        branch: widget.branch,
        section: widget.section,
        studentID: widget.studentId,
        items: items,
        context: context,
        teacherName: widget.teacherName,
        studentName: widget.studentName,
        userType: widget.userType,
        onBatchGradesChanged: widget.onBatchGradesChanged,
      );
    }

    if (mounted) {
      setState(() => _selectedKeys.clear());
    }
  }

  Widget _legendItem(Color color, String label) {
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _centeredCell(Widget child) {
    return TableCell(
      verticalAlignment: TableCellVerticalAlignment.middle,
      child: Center(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _buildRowData();

    if (rows.isEmpty) {
      return const Text(
        'لا توجد بيانات متاحة',
        style: TextStyle(fontSize: 16, color: Colors.black),
        textDirection: TextDirection.rtl,
      );
    }

    final allSelected =
        rows.isNotEmpty && rows.every((row) => _selectedKeys.contains(_rowKey(row)));
    final someSelected = _selectedKeys.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            _legendItem(const Color(0xFF3949AB), 'جديد'),
            _legendItem(const Color(0xFF43A047), 'مراجعة'),
            if (_isTeacher) ...[
              _legendItem(GradeColors.pendingNew, 'جديد (محلي)'),
              _legendItem(GradeColors.pendingRevision, 'مراجعة (محلي)'),
            ],
          ],
        ),
        if (_isTeacher) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _toggleSelectAll(rows, !allSelected),
                icon: Icon(
                  allSelected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 20,
                ),
                label: Text(allSelected ? 'إلغاء تحديد الكل' : 'تحديد الكل'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: someSelected
                    ? () => _confirmDeleteSelected(rows)
                    : null,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(
                  _selectedKeys.isEmpty
                      ? 'حذف المحدد'
                      : 'حذف المحدد (${_selectedKeys.length})',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  disabledBackgroundColor: Colors.grey.shade300,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Table(
            border: TableBorder(
              horizontalInside: BorderSide(color: Colors.grey.shade200),
              verticalInside: BorderSide(color: Colors.grey.shade100),
            ),
            columnWidths: _isTeacher
                ? const {
                    0: FixedColumnWidth(44),
                    1: FlexColumnWidth(),
                    2: FlexColumnWidth(),
                    3: FlexColumnWidth(),
                  }
                : const {
                    0: FlexColumnWidth(),
                    1: FlexColumnWidth(),
                    2: FlexColumnWidth(),
                  },
            children: [
              TableRow(
                decoration:
                    BoxDecoration(color: AppColors.primary.withOpacity(0.08)),
                children: [
                  if (_isTeacher)
                    _centeredCell(
                      Checkbox(
                        value: allSelected
                            ? true
                            : (someSelected ? null : false),
                        tristate: true,
                        onChanged: (value) {
                          if (value == null || value == false) {
                            _toggleSelectAll(rows, false);
                          } else {
                            _toggleSelectAll(rows, true);
                          }
                        },
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  _centeredCell(const Text(
                    'الجزء',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  )),
                  _centeredCell(const Text(
                    'الصفحة',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  )),
                  _centeredCell(const Text(
                    'التاريخ',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  )),
                ],
              ),
              ...rows.map((row) {
                final key = _rowKey(row);
                final selected = _selectedKeys.contains(key);
                final textStyle =
                    TextStyle(color: row['textColor'] as Color? ?? Colors.black);

                return TableRow(
                  decoration: selected
                      ? BoxDecoration(color: Colors.red.withOpacity(0.06))
                      : null,
                  children: [
                    if (_isTeacher)
                      _centeredCell(
                        Checkbox(
                          value: selected,
                          onChanged: (value) => _toggleRow(row, value),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    _centeredCell(
                        Text(row['partLabel'] as String, style: textStyle)),
                    _centeredCell(
                        Text(row['pageNumber'] as String, style: textStyle)),
                    _centeredCell(
                        Text(row['studyDate'] as String, style: textStyle)),
                  ],
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
