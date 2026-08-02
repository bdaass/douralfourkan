import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';
import 'web_layout.dart';

/// Compact live-stats row shown under the news slider.
class DashboardStatsStrip extends StatelessWidget {
  final DashboardStats stats;
  final bool isAdmin;
  final VoidCallback? onEditStudentCount;

  const DashboardStatsStrip({
    super.key,
    required this.stats,
    this.isAdmin = false,
    this.onEditStudentCount,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final items = [
      (Icons.location_city_rounded, '${stats.branchCount}', 'فرعًا', AppColors.primary, false),
      (
        Icons.school_rounded,
        '${stats.studentCount}',
        'طالب وطالبة',
        const Color(0xFF29B6F6),
        isAdmin && onEditStudentCount != null,
      ),
      (Icons.auto_stories_rounded, '${stats.huffazCount}', 'حافظ/حافظة', const Color(0xFFFFB300), false),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: items[i].$1,
                value: items[i].$2,
                label: items[i].$3,
                color: items[i].$4,
                compact: r.isPhone,
                editable: items[i].$5,
                onEdit: items[i].$5 ? onEditStudentCount : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final bool compact;
  final bool editable;
  final VoidCallback? onEdit;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.compact = false,
    this.editable = false,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final card = Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.sp(10, desktop: 14),
        vertical: r.sp(14, desktop: 18),
      ),
      decoration: AppDecorations.surfaceCard(accent: color),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: AppDecorations.iconTile(color, radius: 12),
                child: Icon(icon, color: color, size: compact ? 22 : 24),
              ),
              if (editable)
                Positioned(
                  top: -6,
                  left: -6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.edit, size: 14, color: Colors.white),
                  ),
                ),
            ],
          ),
          SizedBox(height: compact ? 8 : 10),
          Text(
            value,
            style: TextStyle(
              fontSize: r.sp(22, desktop: 28),
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: r.sp(11, desktop: 13),
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          if (editable) ...[
            const SizedBox(height: 6),
            Text(
              'اضغط للتعديل',
              style: TextStyle(
                fontSize: r.sp(10, desktop: 11),
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );

    if (!editable || onEdit == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: card,
      ),
    );
  }
}

/// Public site header — compact on phone, full web nav on desktop.
class DashboardSiteHeader extends StatelessWidget {
  final bool isContentAdmin;
  final String adminName;
  final bool hasAccountSession;
  final VoidCallback onLogin;
  final VoidCallback onOpenAccount;
  final VoidCallback onLogout;
  final ValueChanged<String>? onNavTap;

  const DashboardSiteHeader({
    super.key,
    required this.isContentAdmin,
    required this.adminName,
    this.hasAccountSession = false,
    required this.onLogin,
    required this.onOpenAccount,
    required this.onLogout,
    this.onNavTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    if (r.isWebsite) {
      return SliverAppBar(
        pinned: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: r.sp(76, desktop: 84),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        automaticallyImplyLeading: false,
        flexibleSpace: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: r.shellMaxWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
                child: Row(
                  children: [
                    Image.asset(AppAssets.logo, height: r.sp(44, desktop: 48)),
                    const SizedBox(width: 14),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'دور الفرقان',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: r.sp(20, desktop: 22),
                            color: AppColors.primaryDark,
                          ),
                        ),
                        Text(
                          'حفظ وتلاوة القرآن الكريم',
                          style: TextStyle(
                            fontSize: r.sp(12, desktop: 13),
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    _navLink(context, r, 'الأخبار'),
                    _navLink(context, r, 'الفروع'),
                    _navLink(context, r, 'من نحن'),
                    _navLink(context, r, 'تواصل معنا'),
                    const SizedBox(width: 16),
                    if (isContentAdmin)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          adminName,
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: r.sp(13, desktop: 14),
                          ),
                        ),
                      ),
                    _loginButton(context, r, compact: false),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (r.isPhone) {
      return SliverAppBar(
        pinned: true,
        elevation: 0,
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            Image.asset(AppAssets.logo, height: 32),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'دور الفرقان',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ),
          ],
        ),
        actions: [_loginButton(context, r, compact: true)],
      );
    }

    return SliverAppBar(
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: r.sp(72, desktop: 80),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      automaticallyImplyLeading: false,
      flexibleSpace: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: r.shellMaxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: r.horizontalPadding),
              child: Row(
                children: [
                  Image.asset(AppAssets.logo, height: r.sp(44, desktop: 48)),
                  const SizedBox(width: 14),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'دور الفرقان',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: r.sp(20, desktop: 22),
                          color: AppColors.primaryDark,
                        ),
                      ),
                      Text(
                        'حفظ وتلاوة القرآن الكريم — عكار',
                        style: TextStyle(
                          fontSize: r.sp(13, desktop: 14),
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (isContentAdmin)
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        adminName,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: r.sp(14, desktop: 15),
                        ),
                      ),
                    ),
                  _loginButton(context, r, compact: false),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navLink(BuildContext context, AppResponsive r, String label) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.sp(8, desktop: 12)),
      child: TextButton(
        onPressed: onNavTap == null ? null : () => onNavTap!(label),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          textStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: r.sp(14, desktop: 15),
          ),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _loginButton(
    BuildContext context,
    AppResponsive r, {
    required bool compact,
  }) {
    final VoidCallback action;
    final IconData icon;
    final String label;

    if (isContentAdmin) {
      action = onLogout;
      icon = Icons.logout;
      label = 'تسجيل الخروج';
    } else if (hasAccountSession) {
      action = onOpenAccount;
      icon = Icons.account_circle_rounded;
      label = 'حسابي';
    } else {
      action = onLogin;
      icon = Icons.login;
      label = 'تسجيل الدخول';
    }

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 0,
        vertical: compact ? 8 : 0,
      ),
      child: FilledButton.icon(
        onPressed: action,
        icon: Icon(
          icon,
          size: compact ? 20 : 22,
        ),
        label: Text(
          label,
          style: TextStyle(fontSize: r.sp(14, desktop: 15)),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: compact ? Colors.white : AppColors.primary,
          foregroundColor: compact ? AppColors.primaryDark : Colors.white,
          padding: EdgeInsets.symmetric(
            horizontal: r.isWebsite ? 16 : r.sp(16, desktop: 22),
            vertical: r.isWebsite ? 10 : r.sp(12, desktop: 14),
          ),
          minimumSize: r.isWebsite ? const Size(0, 38) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.isWebsite ? 8 : 12),
          ),
        ),
      ),
    );
  }
}

/// Collapsible section with dark title text (not on white-on-white).
class DashboardFoldableSection extends StatefulWidget {
  final String title;
  final IconData icon;
  final Widget? trailing;
  final Widget child;
  final bool initiallyExpanded;

  const DashboardFoldableSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
    this.initiallyExpanded = false,
  });

  @override
  State<DashboardFoldableSection> createState() =>
      _DashboardFoldableSectionState();
}

class _DashboardFoldableSectionState extends State<DashboardFoldableSection> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    if (WebLayout.isWebsite(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WebSectionHeading(
            title: widget.title,
            icon: widget.icon,
            trailing: widget.trailing,
          ),
          widget.child,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.sp(14, desktop: 16),
                vertical: r.sp(14, desktop: 16),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(widget.icon, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: r.sp(18, desktop: 20),
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  if (widget.trailing != null) widget.trailing!,
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded) ...[
          const SizedBox(height: 12),
          widget.child,
        ],
      ],
    );
  }
}

/// Section title with icon — responsive sizing.
class DashboardSectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? trailing;

  const DashboardSectionTitle({
    super.key,
    required this.title,
    required this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(r.sp(10, desktop: 12)),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary, size: r.sp(24, desktop: 28)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: r.sp(22, tablet: 24, desktop: 28),
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
