import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';
import 'dashboard_content_editor.dart';
import 'dashboard_page_layout.dart';
import 'web_layout.dart';

class DashboardHuffazSection extends StatefulWidget {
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

  @override
  State<DashboardHuffazSection> createState() => _DashboardHuffazSectionState();
}

class _DashboardHuffazSectionState extends State<DashboardHuffazSection> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _branchFilter;
  final Set<String> _expandedYears = {};

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      final next = _searchCtrl.text.trim();
      if (next == _query) return;
      setState(() => _query = next);
    });
    _syncExpandedYears();
  }

  @override
  void didUpdateWidget(covariant DashboardHuffazSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.huffaz != widget.huffaz) {
      _syncExpandedYears();
    }
  }

  void _syncExpandedYears() {
    final years = _groupByYear(_filteredEntries()).keys.toList();
    if (years.isEmpty) return;
    _expandedYears
      ..clear()
      ..add(years.first);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<HuffazEntry> _filteredEntries() {
    final q = _query.toLowerCase();
    return widget.huffaz.where((entry) {
      if (_branchFilter != null &&
          _branchFilter!.isNotEmpty &&
          entry.branch != _branchFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return entry.name.toLowerCase().contains(q) ||
          entry.branch.toLowerCase().contains(q) ||
          entry.year.contains(q);
    }).toList();
  }

  Map<String, List<HuffazEntry>> _groupByYear(List<HuffazEntry> entries) {
    final grouped = <String, List<HuffazEntry>>{};
    for (final entry in entries) {
      final year = entry.year.trim().isEmpty ? '—' : entry.year.trim();
      grouped.putIfAbsent(year, () => []).add(entry);
    }
    for (final list in grouped.values) {
      list.sort((a, b) => a.name.compareTo(b.name));
    }
    final years = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final y in years) y: grouped[y]!};
  }

  List<String> get _branchOptions {
    final fromData =
        widget.huffaz.map((e) => e.branch).where((b) => b.isNotEmpty);
    final options = {...widget.branches, ...fromData}.toList()..sort();
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final filtered = _filteredEntries();
    final grouped = _groupByYear(filtered);
    final branchOptions = _branchOptions;

    return DashboardFoldableSection(
      title: 'من أتمّوا الحفظ',
      icon: Icons.auto_awesome,
      initiallyExpanded: widget.initiallyExpanded,
      trailing: widget.isAdmin
          ? IconButton(
              tooltip: 'إضافة حافظ',
              onPressed: widget.onAdd,
              icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HonorBanner(total: widget.huffaz.length, r: r),
          SizedBox(height: r.sp(14, desktop: 18)),
          if (widget.huffaz.isEmpty)
            _emptyState()
          else ...[
            _SearchFilterBar(
              controller: _searchCtrl,
              branchFilter: _branchFilter,
              branches: branchOptions,
              shownCount: filtered.length,
              totalCount: widget.huffaz.length,
              onBranchChanged: (value) => setState(() => _branchFilter = value),
              onClear: () {
                _searchCtrl.clear();
                setState(() {
                  _query = '';
                  _branchFilter = null;
                });
              },
            ),
            SizedBox(height: r.sp(12, desktop: 14)),
            if (filtered.isEmpty)
              _noResultsState()
            else
              ...grouped.entries.map(
                (group) => _YearExpansion(
                  year: group.key,
                  entries: group.value,
                  isAdmin: widget.isAdmin,
                  expanded: _expandedYears.contains(group.key),
                  onExpansionChanged: (open) {
                    setState(() {
                      if (open) {
                        _expandedYears.add(group.key);
                      } else {
                        _expandedYears.remove(group.key);
                      }
                    });
                  },
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppDecorations.surfaceCard(),
      child: Center(
        child: Text(
          'لا توجد بيانات في قائمة الحفاظ',
          style: TextStyle(color: AppColors.textMuted),
        ),
      ),
    );
  }

  Widget _noResultsState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.surfaceCard(),
      child: Row(
        children: [
          Icon(Icons.search_off_rounded, color: Colors.grey.shade500),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'لا توجد نتائج — جرّب بحثًا آخر أو أزل التصفية',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _HonorBanner extends StatelessWidget {
  final int total;
  final AppResponsive r;

  const _HonorBanner({required this.total, required this.r});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(r.sp(14, desktop: 18)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDarker, AppColors.primaryDark],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'قائمة الشرف',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: r.sp(17, desktop: 19),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  total > 0
                      ? '$total حافظ/حافظة أتموا حفظ كتاب الله'
                      : 'حفاظ وحافظات دور الفرقان',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: r.sp(12, desktop: 13),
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

class _SearchFilterBar extends StatelessWidget {
  final TextEditingController controller;
  final String? branchFilter;
  final List<String> branches;
  final int shownCount;
  final int totalCount;
  final ValueChanged<String?> onBranchChanged;
  final VoidCallback onClear;

  const _SearchFilterBar({
    required this.controller,
    required this.branchFilter,
    required this.branches,
    required this.shownCount,
    required this.totalCount,
    required this.onBranchChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final onWeb = WebLayout.isWebsite(context);
    final hasFilter = (branchFilter != null && branchFilter!.isNotEmpty) ||
        controller.text.trim().isNotEmpty;

    final searchField = TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'ابحث بالاسم أو الفرع أو السنة...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.trim().isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: onClear,
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      ),
    );

    final branchDropdown = DropdownButtonFormField<String?>(
      value: branchFilter,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'الفرع',
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('كل الفروع'),
        ),
        ...branches.map(
          (b) => DropdownMenuItem<String?>(value: b, child: Text(b)),
        ),
      ],
      onChanged: onBranchChanged,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onWeb && r.isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: searchField),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: branchDropdown),
            ],
          )
        else ...[
          searchField,
          const SizedBox(height: 10),
          branchDropdown,
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.filter_list_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Text(
              shownCount == totalCount
                  ? 'عرض $totalCount اسم'
                  : 'عرض $shownCount من $totalCount',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (hasFilter)
              TextButton(
                onPressed: onClear,
                child: const Text('مسح التصفية'),
              ),
          ],
        ),
      ],
    );
  }
}

class _YearExpansion extends StatelessWidget {
  final String year;
  final List<HuffazEntry> entries;
  final bool isAdmin;
  final bool expanded;
  final ValueChanged<bool> onExpansionChanged;
  final void Function(HuffazEntry entry) onEdit;
  final Future<void> Function(HuffazEntry entry) onDelete;

  const _YearExpansion({
    required this.year,
    required this.entries,
    required this.isAdmin,
    required this.expanded,
    required this.onExpansionChanged,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Padding(
      padding: EdgeInsets.only(bottom: r.sp(10, desktop: 12)),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: ValueKey('huffaz_year_${year}_$expanded'),
              initiallyExpanded: expanded,
              onExpansionChanged: onExpansionChanged,
              tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              title: Text(
                'عام $year',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: r.sp(15, desktop: 16),
                  color: AppColors.primaryDark,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${entries.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.expand_more_rounded),
                ],
              ),
              children: [
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    color: Colors.grey.shade200,
                    indent: 52,
                  ),
                  itemBuilder: (context, index) => _HuffazListTile(
                    entry: entries[index],
                    isAdmin: isAdmin,
                    onEdit: () => onEdit(entries[index]),
                    onDelete: () => onDelete(entries[index]),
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

  @override
  Widget build(BuildContext context) {
    final content = ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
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
      title: Text(
        entry.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 14,
          color: AppColors.primaryDark,
        ),
      ),
      subtitle: entry.branch.isNotEmpty
          ? Text(
              entry.branch,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            )
          : null,
      trailing: isAdmin && entry.id != null
          ? PopupMenuButton<String>(
              icon: Icon(Icons.more_horiz_rounded, color: Colors.grey.shade500),
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('تعديل')),
                PopupMenuItem(value: 'delete', child: Text('حذف')),
              ],
            )
          : Icon(
              Icons.verified_rounded,
              size: 18,
              color: AppColors.primary.withValues(alpha: 0.45),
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
