import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../branch_image_service.dart';
import '../dashboard_content_service.dart';
import '../dashboard_registration_service.dart';
import '../responsive_layout.dart';
import '../static_classes.dart';
import '../widget/dashboard_content_editor.dart';

class BranchDetailPage extends StatefulWidget {
  final String branchName;

  const BranchDetailPage({super.key, required this.branchName});

  @override
  State<BranchDetailPage> createState() => _BranchDetailPageState();
}

class _BranchDetailPageState extends State<BranchDetailPage> {
  late Future<({BranchProfile profile, BranchStats stats})> _dataFuture;
  bool _isAdmin = false;
  bool _uploadingImage = false;
  List<String> _sections = [];
  String? _selectedSection;
  String _gender = 'ذكر';
  bool _submitting = false;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _birthdayCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _isAdmin = globalcurrentusertype == 'admin';
    _loadAdminSession();
    _load();
    _loadSections();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _birthdayCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAdminSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('userType') == 'admin' && mounted) {
      setState(() => _isAdmin = true);
    }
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

  Future<void> _reload() async {
    setState(_load);
    await _loadSections();
  }

  Future<void> _loadSections() async {
    final sections =
        await DashboardContentService.fetchSectionsForBranch(widget.branchName);
    if (!mounted) return;
    setState(() {
      _sections = sections;
      _selectedSection = sections.isNotEmpty ? sections.first : null;
    });
  }

  Future<void> _launch(Uri uri) async {
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _editBranch(BranchProfile profile) async {
    final saved = await DashboardContentEditor.showBranchDialog(
      context,
      branchName: widget.branchName,
      existing: profile,
    );
    if (saved) _reload();
  }

  Future<void> _changeImage() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رفع الصور متاح على الهاتف فقط')),
      );
      return;
    }

    final source = await BranchImageService.askImageSource(context);
    if (source == null) return;

    setState(() => _uploadingImage = true);
    try {
      final url = await BranchImageService.pickAndUploadBranchImage(
        branchName: widget.branchName,
        source: source,
      );
      if (url == null) return;

      final profile =
          await DashboardContentService.fetchBranchProfile(widget.branchName);
      final storageKey =
          DashboardContentService.branchStorageKey(widget.branchName);
      await DashboardContentService.saveBranchProfile(
        widget.branchName,
        location: profile.location,
        phone: profile.phone,
        email: profile.email,
        startDate: profile.startDate,
        description: profile.description,
        storageKey: storageKey,
        imageUrl: url,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث صورة الفرع')),
        );
        _reload();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSection == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد حلقات في هذا الفرع')),
      );
      return;
    }

    setState(() => _submitting = true);
    final error = await DashboardRegistrationService.submitPublicRegistration(
      branch: widget.branchName,
      section: _selectedSection!,
      studentName: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      birthday: _birthdayCtrl.text.trim(),
      gender: _gender,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    _nameCtrl.clear();
    _phoneCtrl.clear();
    _birthdayCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم إرسال طلب التسجيل — سيتم مراجعته من الإدارة'),
      ),
    );
  }

  Widget _heroImage(BranchProfile profile) {
    if (profile.imageUrl != null && profile.imageUrl!.isNotEmpty) {
      return Image.network(
        profile.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          profile.imageAsset,
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(profile.imageAsset, fit: BoxFit.cover);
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
            final profile =
                data?.profile ?? BranchProfile.fallback(widget.branchName);
            final stats = data?.stats ?? const BranchStats();

            return CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: r.sp(220, desktop: 280),
                  pinned: true,
                  backgroundColor: AppColors.primaryDark,
                  foregroundColor: Colors.white,
                  actions: [
                    if (_isAdmin)
                      IconButton(
                        tooltip: 'تعديل البيانات',
                        onPressed: () => _editBranch(profile),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    if (_isAdmin && !kIsWeb)
                      IconButton(
                        tooltip: 'تغيير الصورة',
                        onPressed: _uploadingImage ? null : _changeImage,
                        icon: _uploadingImage
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.photo_camera_outlined),
                      ),
                  ],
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
                        _heroImage(profile),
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
                          title: 'العنوان',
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
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _contactTile(
                          context,
                          icon: Icons.phone_outlined,
                          label: profile.phone,
                          onTap: () =>
                              _launch(Uri(scheme: 'tel', path: profile.phone)),
                        ),
                        const SizedBox(height: 8),
                        _contactTile(
                          context,
                          icon: Icons.email_outlined,
                          label: profile.email,
                          onTap: () => _launch(
                            Uri(scheme: 'mailto', path: profile.email),
                          ),
                        ),
                        const SizedBox(height: 28),
                        _registrationForm(context),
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

  Widget _registrationForm(BuildContext context) {
    final r = context.responsive;

    return Container(
      padding: EdgeInsets.all(r.sp(18, desktop: 22)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.person_add_alt_1, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'تسجيل طالب جديد',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: r.sp(18, desktop: 20),
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم الطالب'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'الاسم مطلوب' : null,
            ),
            const SizedBox(height: 12),
            if (_sections.isEmpty)
              Text(
                'لا توجد حلقات متاحة حالياً في هذا الفرع',
                style: TextStyle(color: Colors.grey.shade600),
              )
            else
              DropdownButtonFormField<String>(
                value: _selectedSection,
                decoration: const InputDecoration(labelText: 'الحلقة'),
                items: _sections
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedSection = v),
                validator: (v) => v == null ? 'اختر الحلقة' : null,
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(labelText: 'رقم الهاتف'),
              keyboardType: TextInputType.phone,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'رقم الهاتف مطلوب' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _birthdayCtrl,
              decoration: const InputDecoration(
                labelText: 'تاريخ الميلاد (YYYY-MM-DD)',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'تاريخ الميلاد مطلوب' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _gender,
              decoration: const InputDecoration(labelText: 'الجنس'),
              items: const [
                DropdownMenuItem(value: 'ذكر', child: Text('ذكر')),
                DropdownMenuItem(value: 'أنثى', child: Text('أنثى')),
              ],
              onChanged: (v) => setState(() => _gender = v ?? 'ذكر'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submitting ? null : _submitRegistration,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _submitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('إرسال طلب التسجيل'),
            ),
          ],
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
                    color: AppColors.primaryDark,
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
