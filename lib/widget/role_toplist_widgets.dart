import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import 'role_statistics_widgets.dart';

/// Gold-themed hero for الأوائل pages.
class RoleToplistHero extends StatelessWidget {
  final String subtitle;
  final String periodLabel;

  const RoleToplistHero({
    super.key,
    required this.subtitle,
    required this.periodLabel,
  });

  static const _goldGradient = LinearGradient(
    colors: [Color(0xFFB8860B), Color(0xFFD4A017), Color(0xFFFFD54F)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        gradient: _goldGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD4A017).withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'الأوائل',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  periodLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact podium for the top three students.
class RoleToplistPodium extends StatelessWidget {
  final List<RoleStatisticsStudentRow> topThree;

  const RoleToplistPodium({super.key, required this.topThree});

  @override
  Widget build(BuildContext context) {
    if (topThree.isEmpty) return const SizedBox.shrink();

    final slots = <RoleStatisticsStudentRow?>[null, null, null];
    for (final row in topThree) {
      if (row.rank >= 1 && row.rank <= 3) {
        slots[row.rank - 1] = row;
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
      decoration: AppDecorations.surfaceCard(accent: const Color(0xFFD4A017)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: _PodiumSlot(row: slots[1], rank: 2, height: 72)),
          const SizedBox(width: 8),
          Expanded(child: _PodiumSlot(row: slots[0], rank: 1, height: 96)),
          const SizedBox(width: 8),
          Expanded(child: _PodiumSlot(row: slots[2], rank: 3, height: 60)),
        ],
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  final RoleStatisticsStudentRow? row;
  final int rank;
  final double height;

  const _PodiumSlot({
    required this.row,
    required this.rank,
    required this.height,
  });

  Color get _accent {
    switch (rank) {
      case 1:
        return const Color(0xFFFFD700);
      case 2:
        return const Color(0xFFB0BEC5);
      case 3:
        return const Color(0xFFCD7F32);
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = row?.name ?? '—';
    final level = row?.level ?? '';

    return Column(
      children: [
        Icon(
          Icons.workspace_premium_rounded,
          color: row == null ? Colors.grey.shade300 : _accent,
          size: rank == 1 ? 28 : 22,
        ),
        const SizedBox(height: 6),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: rank == 1 ? 13 : 12,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDark,
            height: 1.2,
          ),
        ),
        if (level.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            level,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _accent.withValues(alpha: 0.9),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Container(
          height: height,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _accent.withValues(alpha: 0.85),
                _accent.withValues(alpha: 0.55),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Text(
            '$rank',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

/// Ranked student cards with gold / silver / bronze accents for the top 3.
class RoleToplistStudentList extends StatelessWidget {
  final List<RoleStatisticsStudentRow> rows;

  const RoleToplistStudentList({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: AppDecorations.surfaceCard(),
        child: Column(
          children: [
            Icon(Icons.emoji_events_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'لا توجد نتائج مطابقة',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: rows.map((row) => _ToplistCard(row: row)).toList(),
    );
  }
}

class _ToplistCard extends StatelessWidget {
  final RoleStatisticsStudentRow row;

  const _ToplistCard({required this.row});

  Color? get _rankAccent {
    switch (row.rank) {
      case 1:
        return const Color(0xFFFFD700);
      case 2:
        return const Color(0xFF90A4AE);
      case 3:
        return const Color(0xFFCD7F32);
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _rankAccent;
    final isTopThree = accent != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDecorations.cardRadius),
        border: Border.all(
          color: isTopThree
              ? accent.withValues(alpha: 0.55)
              : const Color(0xFFE2E8F0),
          width: isTopThree ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isTopThree ? accent : Colors.black).withValues(
              alpha: isTopThree ? 0.12 : 0.04,
            ),
            blurRadius: isTopThree ? 14 : 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (accent ?? AppColors.primary).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: isTopThree
                    ? Icon(Icons.workspace_premium_rounded, color: accent, size: 20)
                    : Text(
                        '${row.rank}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  row.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  row.level,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFE65100),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ToplistChip(icon: Icons.school_rounded, label: row.teacher),
              _ToplistChip(icon: Icons.menu_book_rounded, label: row.section),
              if (row.branch != null)
                _ToplistChip(icon: Icons.location_city_rounded, label: row.branch!),
              _ToplistChip(icon: Icons.cake_rounded, label: '${row.age} سنة'),
              if (row.phone.isNotEmpty && row.phone != 'N/A')
                _ToplistPhoneChip(phone: row.phone),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToplistChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ToplistChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.primaryDark),
          ),
        ],
      ),
    );
  }
}

class _ToplistPhoneChip extends StatelessWidget {
  final String phone;

  const _ToplistPhoneChip({required this.phone});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.infoBanner,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () {
          final formatted = phone.replaceAll(RegExp(r'[^0-9]'), '');
          if (formatted.isNotEmpty) openWhatsApp('+961$formatted');
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.phone_rounded, size: 14, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                phone,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
