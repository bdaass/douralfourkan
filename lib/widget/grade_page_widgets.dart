import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Brand-aligned colors for memorization grades.
class GradeColors {
  static const newMemorization = Color(0xFF3949AB);
  static const revision = Color(0xFF43A047);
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
