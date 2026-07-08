import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import '../responsive_layout.dart';
import 'web_layout.dart';

/// Updates "last sync" text without rebuilding the whole home page.
class LastUpdateController extends ChangeNotifier {
  DateTime? lastUpdateTime;
  String lastUpdateText = '...';
  Timer? _timer;

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final lastUpdateStr = prefs.getString('lastUpdate');
    lastUpdateTime =
        lastUpdateStr != null ? DateTime.tryParse(lastUpdateStr) : DateTime.now();
    lastUpdateText =
        lastUpdateTime != null ? getTimeDifference(lastUpdateTime!) : '...';
    notifyListeners();
    _startTimer();
  }

  Future<void> markSynced() async {
    final prefs = await SharedPreferences.getInstance();
    lastUpdateTime = DateTime.now();
    await prefs.setString('lastUpdate', lastUpdateTime!.toIso8601String());
    lastUpdateText = 'الآن';
    notifyListeners();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (lastUpdateTime == null) return;
      final next = getTimeDifference(lastUpdateTime!);
      if (next != lastUpdateText) {
        lastUpdateText = next;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class RoleHomeHeader extends StatelessWidget {
  final String name;
  final String roleLabel;
  final String subtitle;
  final List<RoleStatChip> stats;
  final Widget? trailing;

  const RoleHomeHeader({
    super.key,
    required this.name,
    required this.roleLabel,
    required this.subtitle,
    this.stats = const [],
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    if (WebLayout.isWebsite(context)) {
      return WebPageContainer(
        padding: EdgeInsets.fromLTRB(
          r.horizontalPadding,
          r.sp(20, desktop: 28),
          r.horizontalPadding,
          0,
        ),
        child: WebContentCard(
          child: _buildBody(context, r, onWeb: true),
        ),
      );
    }

    return Container(
      margin: EdgeInsets.fromLTRB(r.horizontalPadding, 10, r.horizontalPadding, 0),
      decoration: AppDecorations.heroCard(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              left: -36,
              top: -36,
              child: _decorCircle(130, 0.07),
            ),
            Positioned(
              right: -24,
              bottom: -48,
              child: _decorCircle(110, 0.06),
            ),
            Padding(
              padding: EdgeInsets.all(r.sp(20, desktop: 24)),
              child: _buildBody(context, r, onWeb: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _decorCircle(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppResponsive r, {required bool onWeb}) {
    final titleColor = onWeb ? AppColors.primaryDark : Colors.white;
    final subtitleColor =
        onWeb ? AppColors.textMuted : Colors.white.withValues(alpha: 0.88);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: onWeb
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.account_circle_rounded,
                color: onWeb ? AppColors.primary : Colors.white,
                size: r.sp(34, desktop: 38),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: r.sp(24, desktop: 28),
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: onWeb
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      roleLabel,
                      style: TextStyle(
                        fontSize: r.sp(13, desktop: 14),
                        fontWeight: FontWeight.w700,
                        color: subtitleColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: TextStyle(
              color: subtitleColor,
              fontSize: r.sp(13, desktop: 14),
              height: 1.35,
            ),
          ),
        ],
        if (stats.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: stats),
        ],
      ],
    );
  }
}

class RoleStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const RoleStatChip({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final onWeb = WebLayout.isWebsite(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: onWeb
            ? AppColors.primary.withValues(alpha: 0.07)
            : Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: onWeb
              ? AppColors.primary.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: onWeb ? AppColors.primary : Colors.white,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              color: onWeb ? AppColors.primaryDark : Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: onWeb ? AppColors.textMuted : Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class RoleSyncBar extends StatelessWidget {
  final bool isLoading;
  final bool isRecapSyncing;
  final String lastUpdateText;
  final LastUpdateController? lastUpdateController;

  const RoleSyncBar({
    super.key,
    required this.isLoading,
    required this.isRecapSyncing,
    required this.lastUpdateText,
    this.lastUpdateController,
  });

  @override
  Widget build(BuildContext context) {
    if (lastUpdateController != null) {
      return ListenableBuilder(
        listenable: lastUpdateController!,
        builder: (context, _) => _buildBar(
          context,
          lastUpdateController!.lastUpdateText,
        ),
      );
    }
    return _buildBar(context, lastUpdateText);
  }

  Widget _buildBar(BuildContext context, String updateText) {
    final r = context.responsive;
    final busy = isLoading || isRecapSyncing;
    final statusText = isRecapSyncing
        ? 'جاري تجهيز بيانات الختم والإحصائيات...'
        : isLoading
            ? 'جاري التحديث...'
            : 'آخر تحديث: $updateText';

    return Container(
      margin: EdgeInsets.fromLTRB(r.horizontalPadding, 14, r.horizontalPadding, 0),
      padding: EdgeInsets.symmetric(
        horizontal: r.sp(14, desktop: 16),
        vertical: r.sp(12, desktop: 14),
      ),
      decoration: AppDecorations.surfaceCard(accent: AppColors.primary),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: AppDecorations.iconTile(
              busy ? Colors.orange : AppColors.primary,
              radius: 12,
            ),
            child: busy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: busy ? Colors.orange.shade700 : AppColors.primary,
                    ),
                  )
                : Icon(
                    Icons.cloud_done_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                    fontSize: r.sp(13, desktop: 14),
                  ),
                ),
                if (!busy) ...[
                  const SizedBox(height: 2),
                  Text(
                    'اسحب للأسفل للتحديث',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: r.sp(11, desktop: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(
            Icons.swipe_down_alt_rounded,
            color: AppColors.primary.withValues(alpha: 0.5),
            size: 22,
          ),
        ],
      ),
    );
  }
}

class RoleSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;

  const RoleSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.apps_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.horizontalPadding,
        22,
        r.horizontalPadding,
        12,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: AppDecorations.iconTile(AppColors.primary, radius: 12),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: r.sp(18, desktop: 20),
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: r.sp(12, desktop: 13),
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RoleActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final int? badgeCount;
  final bool enabled;
  final bool showBusy;

  const RoleActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.badgeCount,
    this.enabled = true,
    this.showBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final onWeb = WebLayout.isWebsite(context);
    final isInteractive = enabled && onTap != null;
    final tileColor = isInteractive ? color : Colors.grey.shade400;

    return Opacity(
      opacity: isInteractive ? 1 : 0.55,
      child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isInteractive ? onTap : null,
        borderRadius: BorderRadius.circular(AppDecorations.tileRadius),
        child: Ink(
          decoration: onWeb
              ? AppDecorations.surfaceCard(accent: tileColor)
              : BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppDecorations.tileRadius),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: tileColor.withValues(alpha: isInteractive ? 0.12 : 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: tileColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppDecorations.tileRadius),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      onWeb ? 14 : 16,
                      onWeb ? 14 : 18,
                      onWeb ? 14 : 16,
                      onWeb ? 14 : 16,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.all(onWeb ? 10 : 14),
                          decoration: AppDecorations.iconTile(tileColor),
                          child: showBusy
                              ? SizedBox(
                                  width: onWeb ? 26 : r.sp(30, desktop: 34),
                                  height: onWeb ? 26 : r.sp(30, desktop: 34),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: tileColor,
                                  ),
                                )
                              : Icon(
                                  icon,
                                  color: tileColor,
                                  size: onWeb ? 26 : r.sp(30, desktop: 34),
                                ),
                        ),
                        SizedBox(height: onWeb ? 10 : 14),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: r.sp(14, desktop: 15),
                            color: AppColors.primaryDark,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (badgeCount != null && badgeCount! > 0)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      badgeCount! > 9 ? '9+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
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

/// Inline hint shown while recap data is syncing for stats/toplist pages.
class RoleRecapLoadingNote extends StatelessWidget {
  const RoleRecapLoadingNote({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    return Container(
      margin: EdgeInsets.fromLTRB(r.horizontalPadding, 0, r.horizontalPadding, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.08),
            const Color(0xFFFFB300).withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'جاري تجهيز بيانات الختم والإحصائيات...',
              style: TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RoleLoadingOverlay extends StatelessWidget {
  final String message;

  const RoleLoadingOverlay({
    super.key,
    this.message = 'جاري تحميل البيانات...',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.4),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 26),
          decoration: AppDecorations.surfaceCard(accent: AppColors.primary),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
