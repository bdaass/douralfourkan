import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';

class BranchDetailPage extends StatefulWidget {
  final String branchName;

  const BranchDetailPage({super.key, required this.branchName});

  @override
  State<BranchDetailPage> createState() => _BranchDetailPageState();
}

class _BranchDetailPageState extends State<BranchDetailPage> {
  late Future<({BranchProfile profile, BranchStats stats})> _dataFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _dataFuture = Future.wait([
      DashboardContentService.fetchBranchProfile(widget.branchName),
      DashboardContentService.fetchBranchStats(widget.branchName),
    ]).then((results) => (
          profile: results[0] as BranchProfile,
          stats: results[1] as BranchStats,
        ));
  }

  Future<void> _launch(Uri uri) async {
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: FutureBuilder<({BranchProfile profile, BranchStats stats})>(
          future: _dataFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            final data = snapshot.data;
            final profile = data?.profile ?? BranchProfile.fallback(widget.branchName);
            final stats = data?.stats ?? const BranchStats();

            return CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: r.sp(220, desktop: 280),
                  pinned: true,
                  backgroundColor: AppColors.primaryDark,
                  foregroundColor: Colors.white,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      profile.name,
                      style: TextStyle(
                        fontSize: r.sp(16, desktop: 18),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          profile.imageAsset,
                          fit: BoxFit.cover,
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.55),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(r.horizontalPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        _statsRow(context, stats),
                        const SizedBox(height: 20),
                        _infoCard(
                          context,
                          icon: Icons.event_outlined,
                          title: 'تاريخ الافتتاح',
                          value: profile.startDate,
                        ),
                        const SizedBox(height: 12),
                        _infoCard(
                          context,
                          icon: Icons.location_on_outlined,
                          title: 'الموقع',
                          value: profile.location,
                        ),
                        if (profile.description != null &&
                            profile.description!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _infoCard(
                            context,
                            icon: Icons.info_outline,
                            title: 'عن الفرع',
                            value: profile.description!,
                          ),
                        ],
                        const SizedBox(height: 20),
                        Text(
                          'التواصل',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: r.sp(18, desktop: 20),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _contactTile(
                          context,
                          icon: Icons.phone_outlined,
                          label: profile.phone,
                          onTap: () => _launch(Uri(scheme: 'tel', path: profile.phone)),
                        ),
                        const SizedBox(height: 8),
                        _contactTile(
                          context,
                          icon: Icons.email_outlined,
                          label: profile.email,
                          onTap: () => _launch(Uri(scheme: 'mailto', path: profile.email)),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statsRow(BuildContext context, BranchStats stats) {
    final r = context.responsive;

    return Row(
      children: [
        Expanded(
          child: _statCard(
            context,
            icon: Icons.school_outlined,
            label: 'طلاب',
            value: '${stats.studentCount}',
            color: AppColors.primary,
          ),
        ),
        SizedBox(width: r.sp(10, desktop: 12)),
        Expanded(
          child: _statCard(
            context,
            icon: Icons.person_outline,
            label: 'معلمون',
            value: '${stats.teacherCount}',
            color: const Color(0xFF29B6F6),
          ),
        ),
        SizedBox(width: r.sp(10, desktop: 12)),
        Expanded(
          child: _statCard(
            context,
            icon: Icons.workspace_premium_outlined,
            label: 'حفاظ',
            value: '${stats.huffazCount}',
            color: const Color(0xFFFFB300),
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final r = context.responsive;

    return Container(
      padding: EdgeInsets.symmetric(
        vertical: r.sp(16, desktop: 20),
        horizontal: r.sp(8, desktop: 12),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: r.sp(26, desktop: 30)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: r.sp(20, desktop: 24),
              color: AppColors.primaryDark,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: r.sp(12, desktop: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final r = context.responsive;

    return Container(
      padding: EdgeInsets.all(r.sp(16, desktop: 20)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: r.sp(15, desktop: 16),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    height: 1.5,
                    fontSize: r.sp(14, desktop: 15),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(label)),
              Icon(Icons.chevron_left, color: Colors.grey.shade400, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
