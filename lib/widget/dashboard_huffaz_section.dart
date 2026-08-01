import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import 'dashboard_content_editor.dart';
import 'dashboard_page_layout.dart';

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
    this.initiallyExpanded = false,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  static List<HuffazEntry> _sortedEntries(List<HuffazEntry> entries) {
    final list = List<HuffazEntry>.from(entries);
    list.sort((a, b) {
      final yearA = int.tryParse(a.year.trim()) ?? 0;
      final yearB = int.tryParse(b.year.trim()) ?? 0;
      if (yearA != yearB) return yearB.compareTo(yearA);
      return a.name.compareTo(b.name);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _sortedEntries(huffaz);

    return DashboardFoldableSection(
      title: 'قائمة الحفاظ',
      icon: Icons.workspace_premium,
      initiallyExpanded: initiallyExpanded,
      trailing: isAdmin
          ? IconButton(
              tooltip: 'إضافة حافظ',
              onPressed: onAdd,
              icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            )
          : null,
      child: huffaz.isEmpty
          ? Container(
              padding: const EdgeInsets.all(24),
              decoration: AppDecorations.surfaceCard(),
              child: Center(
                child: Text(
                  'لا توجد بيانات في قائمة الحفاظ',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          : Container(
              decoration: AppDecorations.surfaceCard(),
              clipBehavior: Clip.antiAlias,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sorted.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: Colors.grey.shade200,
                  indent: 52,
                ),
                itemBuilder: (context, index) => _HuffazListTile(
                  entry: sorted[index],
                  isAdmin: isAdmin,
                  onEdit: () => onEdit(sorted[index]),
                  onDelete: () => onDelete(sorted[index]),
                ),
              ),
            ),
    );
  }
}

class _HuffazListTile extends StatelessWidget {
  final HuffazEntry entry;
  final bool isAdmin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _HuffazListTile({
    required this.entry,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  String get _initial {
    final name = entry.name.trim();
    if (name.isEmpty) return '?';
    return String.fromCharCode(name.runes.first);
  }

  String get _dateLabel {
    final year = entry.year.trim();
    if (year.isEmpty) return '—';
    return year;
  }

  String get _subtitleText {
    final parts = <String>[];
    if (entry.branch.trim().isNotEmpty) {
      parts.add(entry.branch.trim());
    }
    if (entry.teacher.trim().isNotEmpty) {
      parts.add('المقرئ: ${entry.teacher.trim()}');
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = _subtitleText;
    final content = ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        child: Text(
          _initial,
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          if (entry.hasIjaza) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFFB300)),
              ),
              child: const Text(
                'إجازة',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFF57F17),
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: (subtitle.isNotEmpty ||
              (entry.hasIjaza && entry.ijazaNote.trim().isNotEmpty))
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                if (entry.hasIjaza && entry.ijazaNote.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      entry.ijazaNote.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFF57F17),
                      ),
                    ),
                  ),
              ],
            )
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _dateLabel,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          if (isAdmin && entry.id != null) ...[
            const SizedBox(width: 4),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_horiz_rounded, color: Colors.grey.shade500),
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('تعديل')),
                PopupMenuItem(value: 'delete', child: Text('حذف')),
              ],
            ),
          ] else if (!isAdmin || entry.id == null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(
                Icons.verified_rounded,
                size: 18,
                color: AppColors.primary.withValues(alpha: 0.45),
              ),
            ),
        ],
      ),
    );

    if (!isAdmin || entry.id == null) return content;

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
        color: Colors.red.shade400,
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: content,
    );
  }
}
