import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';

/// Thin top bar — phone and social links (matches the public website).
class DashboardTopBar extends StatelessWidget {
  final String phone;

  const DashboardTopBar({super.key, required this.phone});

  static const _facebook = 'https://www.facebook.com/maahadelfourkan';
  static const _instagram = 'https://www.instagram.com/maahad.alfurqan/';

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Material(
      color: const Color(0xFF94E9A2),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: r.shellMaxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: r.horizontalPadding,
                vertical: r.sp(6, desktop: 8),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: _call,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF09722C),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.phone, color: Colors.white, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            phone,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: r.sp(13, desktop: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'تابعنا',
                    style: TextStyle(
                      color: Colors.grey.shade900,
                      fontSize: r.sp(13, desktop: 14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => _open(_facebook),
                    icon: Icon(Icons.facebook, size: r.sp(20, desktop: 22)),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => _open(_instagram),
                    icon: Icon(Icons.camera_alt_outlined, size: r.sp(20, desktop: 22)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact live-stats row shown under the news slider.
class DashboardStatsStrip extends StatelessWidget {
  final DashboardStats stats;

  const DashboardStatsStrip({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final items = [
      (stats.branchCount > 0 ? '${stats.branchCount}' : '18', 'فرعًا'),
      (stats.studentCount > 0 ? '${stats.studentCount}' : '1500+', 'طالب وطالبة'),
      (stats.huffazCount > 0 ? '${stats.huffazCount}' : '—', 'حافظ/حافظة'),
    ];

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.sp(12, desktop: 16),
        vertical: r.sp(14, desktop: 18),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Container(
                width: 1,
                height: 40,
                color: Colors.grey.shade200,
              ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    items[i].$1,
                    style: TextStyle(
                      fontSize: r.sp(22, desktop: 26),
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    items[i].$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: r.sp(12, desktop: 13),
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Public site header — compact on phone, full web nav on desktop.
class DashboardSiteHeader extends StatelessWidget {
  final bool isContentAdmin;
  final String adminName;
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  const DashboardSiteHeader({
    super.key,
    required this.isContentAdmin,
    required this.adminName,
    required this.onLogin,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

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

  Widget _loginButton(
    BuildContext context,
    AppResponsive r, {
    required bool compact,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 0,
        vertical: compact ? 8 : 0,
      ),
      child: FilledButton.icon(
        onPressed: isContentAdmin ? onLogout : onLogin,
        icon: Icon(
          isContentAdmin ? Icons.logout : Icons.login,
          size: compact ? 20 : 22,
        ),
        label: Text(
          isContentAdmin ? 'تسجيل الخروج' : 'تسجيل الدخول',
          style: TextStyle(fontSize: r.sp(14, desktop: 15)),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: compact ? Colors.white : AppColors.primary,
          foregroundColor: compact ? AppColors.primaryDark : Colors.white,
          padding: EdgeInsets.symmetric(
            horizontal: r.sp(16, desktop: 22),
            vertical: r.sp(12, desktop: 14),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
