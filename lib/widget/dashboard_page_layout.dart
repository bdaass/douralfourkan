import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';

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

/// Hero section with live stats from Firestore.
class DashboardHeroSection extends StatelessWidget {
  final AboutInfo about;
  final DashboardStats stats;

  const DashboardHeroSection({
    super.key,
    required this.about,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    final titleStyle = TextStyle(
      color: Colors.white,
      fontSize: r.sp(26, tablet: 30, desktop: 38, wide: 42),
      fontWeight: FontWeight.bold,
      height: 1.2,
    );

    final subtitleStyle = TextStyle(
      color: Colors.white.withValues(alpha: 0.92),
      fontSize: r.sp(16, tablet: 17, desktop: 19),
      height: 1.6,
    );

    final statsRow = [
      _HeroStatData(stats.branchLabel, 'فرعًا'),
      _HeroStatData(stats.studentLabel, 'طالب وطالبة'),
      _HeroStatData(stats.huffazLabel, 'حافظ/حافظة'),
    ];

    if (r.isPhone) {
      return _heroCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(about.title, style: titleStyle),
            const SizedBox(height: 12),
            Text('حفظ وتلاوة القرآن الكريم في عكار - لبنان', style: subtitleStyle),
            const SizedBox(height: 24),
            Wrap(spacing: 12, runSpacing: 12, children: statsRow.map(_statChip).toList()),
          ],
        ),
        r: r,
      );
    }

    return _heroCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(about.title, style: titleStyle),
                const SizedBox(height: 16),
                Text(
                  'حفظ وتلاوة القرآن الكريم في عكار - لبنان',
                  style: subtitleStyle,
                ),
                const SizedBox(height: 12),
                Text(
                  'منصة رقمية لمتابعة تقدّم الطلاب وخدمات الدور',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: r.sp(15, desktop: 16),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 32),
          Expanded(
            flex: 2,
            child: Row(
              children: statsRow
                  .map(
                    (s) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: _statChip(s, large: true),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
      r: r,
    );
  }

  Widget _heroCard({required Widget child, required AppResponsive r}) {
    return Container(
      margin: EdgeInsets.only(top: r.sp(16, desktop: 32)),
      padding: EdgeInsets.all(r.sp(28, desktop: 40)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.primaryDarker,
            AppColors.primaryDark,
            AppColors.primary,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(r.sp(20, desktop: 24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _statChip(_HeroStatData stat, {bool large = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 20 : 16,
        vertical: large ? 18 : 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Text(
            stat.value,
            style: TextStyle(
              color: Colors.white,
              fontSize: large ? 28 : 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            stat.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: large ? 14 : 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatData {
  final String value;
  final String label;
  const _HeroStatData(this.value, this.label);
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
