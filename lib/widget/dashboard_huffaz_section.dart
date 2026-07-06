import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';
import 'dashboard_content_editor.dart';
import 'dashboard_page_layout.dart';
import 'web_layout.dart';

class DashboardHuffazSection extends StatelessWidget {
  final List<HuffazEntry> huffaz;
  final List<String> branches;
  final bool isAdmin;
  final bool initiallyExpanded;
  final VoidCallback onAdd;
  final void Function(HuffazEntry entry) onEdit;
  final Future<void> Function(HuffazEntry entry) onDelete;

  const DashboardHuffazSection({
    super.key,
    required this.huffaz,
    required this.branches,
    required this.isAdmin,
    this.initiallyExpanded = true,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  Map<String, List<HuffazEntry>> _groupByYear() {
    final grouped = <String, List<HuffazEntry>>{};
    for (final entry in huffaz) {
      final year = entry.year.trim().isEmpty ? '—' : entry.year.trim();
      grouped.putIfAbsent(year, () => []).add(entry);
    }
    final years = grouped.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    return {for (final y in years) y: grouped[y]!};
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final onWeb = WebLayout.isWebsite(context);
    final grouped = _groupByYear();

    return DashboardFoldableSection(
      title: 'من أتمّوا الحفظ',
      icon: Icons.auto_awesome,
      initiallyExpanded: initiallyExpanded,
      trailing: isAdmin
          ? IconButton(
              tooltip: 'إضافة حافظ',
              onPressed: onAdd,
              icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HonorBanner(r: r),
          SizedBox(height: r.sp(16, desktop: 20)),
          if (huffaz.isEmpty)
            _emptyState(context)
          else if (onWeb)
            ...grouped.entries.map(
              (group) => _YearGroup(
                year: group.key,
                entries: group.value,
                isAdmin: isAdmin,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
            )
          else
            ...grouped.entries.map(
              (group) => _YearGroup(
                year: group.key,
                entries: group.value,
                isAdmin: isAdmin,
                onEdit: onEdit,
                onDelete: onDelete,
                compact: true,
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Center(
        child: Text(
          'لا توجد بيانات في قائمة الحفاظ',
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ),
    );
  }
}

class _HonorBanner extends StatelessWidget {
  final AppResponsive r;

  const _HonorBanner({required this.r});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(r.sp(16, desktop: 20)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5D4037), Color(0xFFFFB300), Color(0xFFFFF8E1)],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          stops: [0.0, 0.45, 1.0],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFB300).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'قائمة الشرف',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: r.sp(18, desktop: 20),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'حفاظ وحافظات أتموا حفظ كتاب الله في دور الفرقان',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: r.sp(13, desktop: 14),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YearGroup extends StatelessWidget {
  final String year;
  final List<HuffazEntry> entries;
  final bool isAdmin;
  final bool compact;
  final void Function(HuffazEntry entry) onEdit;
  final Future<void> Function(HuffazEntry entry) onDelete;

  const _YearGroup({
    required this.year,
    required this.entries,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final onWeb = WebLayout.isWebsite(context);
    final columns = compact
        ? 1
        : (r.isDesktop ? (onWeb ? 4 : 3) : (onWeb ? 3 : 2));

    return Padding(
      padding: EdgeInsets.only(bottom: r.sp(16, desktop: 20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB300).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFFFB300).withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  'عام $year',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade900,
                    fontSize: r.sp(13, desktop: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Divider(color: Colors.grey.shade300, height: 1),
              ),
              const SizedBox(width: 10),
              Text(
                '${entries.length}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: r.sp(12, desktop: 14)),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: compact ? 92 : 118,
            ),
            itemCount: entries.length,
            itemBuilder: (context, index) => _HuffazHonorCard(
              entry: entries[index],
              isAdmin: isAdmin,
              onEdit: () => onEdit(entries[index]),
              onDelete: () => onDelete(entries[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class _HuffazHonorCard extends StatelessWidget {
  final HuffazEntry entry;
  final bool isAdmin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _HuffazHonorCard({
    required this.entry,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    Widget card = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFFB300).withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFB300).withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            right: 0,
            left: 0,
            child: Container(
              height: 4,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                gradient: LinearGradient(
                  colors: [Color(0xFFFFB300), Color(0xFFFF8F00)],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.sp(12, desktop: 14),
              r.sp(14, desktop: 16),
              r.sp(10, desktop: 12),
              r.sp(12, desktop: 14),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6D4C41), Color(0xFFFFB300)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFB300).withValues(alpha: 0.35),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: r.sp(14, desktop: 15),
                          color: AppColors.primaryDarker,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry.branch,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: r.sp(12, desktop: 13),
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isAdmin && entry.id != null)
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: Icon(Icons.more_vert, color: Colors.grey.shade500, size: 20),
                    onSelected: (value) {
                      if (value == 'edit') {
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => onEdit(),
                        );
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('تعديل')),
                      PopupMenuItem(value: 'delete', child: Text('حذف')),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isAdmin && entry.id != null) {
      return Dismissible(
        key: ValueKey(entry.id),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => DashboardContentEditor.confirmDelete(
          context,
          'حذف ${entry.name} من قائمة الحفاظ؟',
        ),
        onDismissed: (_) => onDelete(),
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 20),
          decoration: BoxDecoration(
            color: Colors.red.shade400,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        child: card,
      );
    }

    return card;
  }
}
