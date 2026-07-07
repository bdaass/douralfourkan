import 'package:flutter/material.dart';

import '../app_theme.dart';
import 'role_home_widgets.dart';

class StudentHomeHeader extends StatelessWidget {
  final String studentName;
  final String ageText;
  final String section;
  final String teacherName;
  final String branch;
  final String genderIcon;
  final int partsCount;

  const StudentHomeHeader({
    super.key,
    required this.studentName,
    required this.ageText,
    required this.section,
    required this.teacherName,
    required this.branch,
    required this.genderIcon,
    this.partsCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      decoration: AppDecorations.heroCard(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              left: -30,
              top: -30,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              studentName.isNotEmpty ? studentName : '...',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (ageText.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                ageText,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.45),
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 34,
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          backgroundImage: AssetImage(genderIcon),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (section.isNotEmpty)
                        _InfoChip(
                          icon: Icons.groups_rounded,
                          label: 'الحلقة',
                          value: section,
                        ),
                      if (teacherName.isNotEmpty)
                        _InfoChip(
                          icon: Icons.person_rounded,
                          label: 'الأستاذ',
                          value: teacherName,
                        ),
                      if (branch.isNotEmpty)
                        _InfoChip(
                          icon: Icons.location_on_rounded,
                          label: 'الفرع',
                          value: branch,
                        ),
                      if (partsCount > 0)
                        _InfoChip(
                          icon: Icons.menu_book_rounded,
                          label: 'أجزاء',
                          value: '$partsCount',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 12,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// @deprecated Use [RoleSectionTitle] from role_home_widgets.dart
class StudentSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const StudentSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return RoleSectionTitle(title: title, subtitle: subtitle);
  }
}
