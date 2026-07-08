import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../responsive_layout.dart';

/// Web-specific layout helpers — mobile/native apps keep existing UI.
class WebLayout {
  WebLayout._();

  static bool isWebsite(BuildContext context) {
    if (!kIsWeb) return false;
    return AppResponsive.of(context).width >= 768;
  }

  static Color pageBackground(BuildContext context) {
    return isWebsite(context) ? const Color(0xFFF0F4F8) : AppColors.background;
  }

  /// Constrains a form block so fields do not stretch edge-to-edge on web.
  static Widget formScope(BuildContext context, Widget child) {
    if (!isWebsite(context)) {
      return child;
    }
    return context.responsive.constrainForm(child);
  }

  /// Inline primary action — not full-width on web.
  static Widget formAction(
    BuildContext context, {
    required Widget child,
    Alignment alignment = Alignment.centerRight,
  }) {
    if (!isWebsite(context)) {
      return SizedBox(width: double.infinity, child: child);
    }

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: context.responsive.buttonMaxWidth,
        ),
        child: child,
      ),
    );
  }
}

/// Modern website top bar for supervisor / director pages.
class WebRoleBar extends StatelessWidget {
  final String roleLabel;
  final String? subtitle;
  final bool showBack;
  final VoidCallback? onBack;
  final VoidCallback onLogout;
  final VoidCallback onModifyPassword;

  const WebRoleBar({
    super.key,
    required this.roleLabel,
    this.subtitle,
    this.showBack = false,
    this.onBack,
    required this.onLogout,
    required this.onModifyPassword,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Material(
      color: Colors.white,
      elevation: 0,
      child: DecoratedBox(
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
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: r.shellMaxWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: r.horizontalPadding,
                  vertical: r.sp(10, desktop: 12),
                ),
                child: Row(
                  children: [
                    if (showBack && onBack != null)
                      IconButton(
                        tooltip: 'رجوع',
                        onPressed: onBack,
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    Image.asset(AppAssets.logo, height: r.sp(36, desktop: 40)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            roleLabel,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: r.sp(17, desktop: 18),
                              color: AppColors.primaryDark,
                            ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty)
                            Text(
                              subtitle!,
                              style: TextStyle(
                                fontSize: r.sp(13, desktop: 14),
                                color: Colors.grey.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onModifyPassword,
                      icon: const Icon(Icons.lock_outline, size: 16),
                      label: const Text('كلمة المرور'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: onLogout,
                      icon: const Icon(Icons.logout, size: 16),
                      label: const Text('خروج'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(0, 38),
                        padding: EdgeInsets.symmetric(
                          horizontal: r.sp(14, desktop: 16),
                          vertical: r.sp(8, desktop: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Public site hero for the dashboard home page.
class WebHeroBanner extends StatelessWidget {
  final VoidCallback? onLogin;
  final String loginLabel;

  const WebHeroBanner({
    super.key,
    this.onLogin,
    this.loginLabel = 'دخول المعلمين والطلاب',
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Container(
      margin: EdgeInsets.only(bottom: r.sp(24, desktop: 32)),
      padding: EdgeInsets.all(r.sp(28, desktop: 48)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [
            AppColors.primaryDarker,
            AppColors.primaryDark,
            AppColors.primary,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'دور الفرقان للحفظ والتلاوة',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: r.sp(28, desktop: 36),
                    height: 1.3,
                  ),
                ),
                SizedBox(height: r.sp(12, desktop: 16)),
                Text(
                  'منصة تعليمية لتحفيظ القرآن الكريم وتلاوته في عكار — لبنان. '
                  'تابع الأخبار، تعرّف على فروعنا، وساهم في نشر الخير.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: r.sp(15, desktop: 17),
                    height: 1.7,
                  ),
                ),
                if (onLogin != null) ...[
                  SizedBox(height: r.sp(20, desktop: 24)),
                  FilledButton(
                    onPressed: onLogin,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      padding: EdgeInsets.symmetric(
                        horizontal: r.sp(24, desktop: 28),
                        vertical: r.sp(14, desktop: 16),
                      ),
                    ),
                    child: Text(
                      loginLabel,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!r.isTablet) ...[
            const SizedBox(width: 32),
            Image.asset(
              AppAssets.logo,
              height: r.sp(120, desktop: 160),
              fit: BoxFit.contain,
            ),
          ],
        ],
      ),
    );
  }
}

/// Centers page content with website-appropriate max width and padding.
class WebPageContainer extends StatelessWidget {
  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  const WebPageContainer({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth ?? r.shellMaxWidth),
        child: Padding(
          padding: padding ??
              EdgeInsets.symmetric(
                horizontal: r.horizontalPadding,
                vertical: r.sp(16, desktop: 24),
              ),
          child: child,
        ),
      ),
    );
  }
}

/// Website-style section heading (non-collapsible).
class WebSectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? trailing;

  const WebSectionHeading({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Padding(
      padding: EdgeInsets.only(bottom: r.sp(14, desktop: 18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(r.sp(10, desktop: 12)),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: r.sp(22, desktop: 26)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: r.sp(24, desktop: 28),
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: r.sp(14, desktop: 15),
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Flat card used on web instead of heavy mobile gradients.
class WebContentCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const WebContentCard({
    super.key,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(r.sp(20, desktop: 28)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
