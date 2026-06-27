import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../responsive_layout.dart';
import '../web.dart';
import '../widget/dashboard_content_editor.dart';
import '../widget/dashboard_page_layout.dart';
import 'login.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<DashboardContent> _contentFuture;
  bool _isContentAdmin = false;

  @override
  void initState() {
    super.initState();
    prefetchBranchesData();
    _contentFuture = DashboardContentService.load();
    _isContentAdmin = globalcurrentusertype == 'admin';
    _loadAdminSession();
  }

  Future<void> _loadAdminSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userType = prefs.getString('userType');
    if (userType == 'admin') {
      globalcurrentusertype = 'admin';
      globalcurrentusername = prefs.getString('username') ?? '';
      if (mounted) setState(() => _isContentAdmin = true);
      return;
    }
    if (globalcurrentusertype != 'admin') {
      globalcurrentusertype = '';
      globalcurrentuserbranch = '';
      globalcurrentusername = '';
    }
  }

  void _reloadContent() {
    setState(() {
      _contentFuture = DashboardContentService.load();
    });
  }

  void _openLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LoginLayout()),
    );
  }

  Future<void> _adminLogout() async {
    await logout('');
  }

  Future<void> _addHuffaz(List<String> branches) async {
    final saved = await DashboardContentEditor.showHuffazDialog(
      context,
      branches: branches,
    );
    if (saved) _reloadContent();
  }

  Future<void> _editHuffaz(HuffazEntry entry, List<String> branches) async {
    if (entry.id == null) return;
    final saved = await DashboardContentEditor.showHuffazDialog(
      context,
      existing: entry,
      branches: branches,
    );
    if (saved) _reloadContent();
  }

  Future<void> _deleteHuffaz(HuffazEntry entry) async {
    if (entry.id == null) return;
    final confirmed = await DashboardContentEditor.confirmDelete(
      context,
      'حذف ${entry.name} من قائمة الحفاظ؟',
    );
    if (!confirmed) return;
    await DashboardContentService.deleteHuffaz(entry.id!);
    _reloadContent();
  }

  Future<void> _addNews() async {
    final saved = await DashboardContentEditor.showNewsDialog(context);
    if (saved) _reloadContent();
  }

  Future<void> _editNews(NewsItem item) async {
    if (item.id == null) return;
    final saved = await DashboardContentEditor.showNewsDialog(
      context,
      existing: item,
    );
    if (saved) _reloadContent();
  }

  Future<void> _deleteNews(NewsItem item) async {
    if (item.id == null) return;
    final confirmed = await DashboardContentEditor.confirmDelete(
      context,
      'حذف الخبر "${item.title}"؟',
    );
    if (!confirmed) return;
    await DashboardContentService.deleteNews(item.id!);
    _reloadContent();
  }

  Future<void> _launchEmail(String email) async {
    final uri = Uri(scheme: 'mailto', path: email);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _launchPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return ResponsiveScaffold(
      constrainWidth: false,
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) SystemNavigator.pop();
        },
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: r.isPhone
                ? const Color(0xFFF5F7FA)
                : const Color(0xFFF0F4F8),
            body: FutureBuilder<DashboardContent>(
              future: _contentFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                final content = snapshot.data ??
                    DashboardContent(
                      huffaz: defaultHuffazList,
                      news: defaultNewsList,
                      branches: const [],
                      about: defaultAboutInfo,
                    );

                return CustomScrollView(
                  slivers: [
                    DashboardSiteHeader(
                      isContentAdmin: _isContentAdmin,
                      adminName: globalcurrentusername,
                      onLogin: _openLogin,
                      onLogout: _adminLogout,
                    ),
                    if (_isContentAdmin)
                      SliverToBoxAdapter(child: _buildAdminBanner(context)),
                    SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: r.shellMaxWidth),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: r.horizontalPadding,
                            ),
                            child: r.isPhone
                                ? _buildMobileContent(context, content)
                                : _buildDesktopContent(context, content),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileContent(BuildContext context, DashboardContent content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardHeroSection(about: content.about),
        SizedBox(height: context.responsive.sp(28, tablet: 32)),
        _buildHuffazSection(context, content.huffaz, content.branches),
        const SizedBox(height: 28),
        _buildNewsSection(context, content.news),
        const SizedBox(height: 28),
        _buildBranchesSection(context, content.branches),
        const SizedBox(height: 28),
        _buildAboutSection(context, content.about),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildDesktopContent(BuildContext context, DashboardContent content) {
    final r = context.responsive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardHeroSection(about: content.about),
        SizedBox(height: r.sp(36, desktop: 48)),
        _buildHuffazSection(context, content.huffaz, content.branches),
        SizedBox(height: r.sp(36, desktop: 48)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: _buildNewsSection(context, content.news),
            ),
            SizedBox(width: r.sp(24, desktop: 32)),
            Expanded(
              child: _buildBranchesSection(context, content.branches),
            ),
          ],
        ),
        SizedBox(height: r.sp(36, desktop: 48)),
        _buildAboutSection(context, content.about),
        SizedBox(height: r.sp(48, desktop: 64)),
      ],
    );
  }

  Widget _buildAdminBanner(BuildContext context) {
    final r = context.responsive;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: r.shellMaxWidth),
        child: Container(
          margin: EdgeInsets.fromLTRB(
            r.horizontalPadding,
            12,
            r.horizontalPadding,
            0,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: r.sp(16, desktop: 20),
            vertical: r.sp(12, desktop: 14),
          ),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.admin_panel_settings,
                color: AppColors.primary,
                size: r.sp(22, desktop: 24),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'وضع الإدارة — يمكنك تعديل الأخبار وقائمة الحفاظ',
                  style: TextStyle(
                    color: Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                    fontSize: r.sp(14, desktop: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHuffazSection(
    BuildContext context,
    List<HuffazEntry> huffaz,
    List<String> branches,
  ) {
    final r = context.responsive;
    final cardHeight = r.sp(150, desktop: 168);
    final cardWidth = r.sp(220, desktop: 240);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionTitle(
          title: 'من أتمّوا الحفظ',
          icon: Icons.workspace_premium,
          trailing: _isContentAdmin
              ? IconButton(
                  tooltip: 'إضافة حافظ',
                  onPressed: () => _addHuffaz(branches),
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primary,
                  ),
                )
              : null,
        ),
        const SizedBox(height: 8),
        Text(
          'قائمة بحفاظ وحافظات الدور الذين أتموا حفظ القرآن الكريم',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: r.sp(14, desktop: 15),
          ),
        ),
        SizedBox(height: r.sp(16, desktop: 20)),
        if (huffaz.isEmpty)
          _emptyCard(context, 'لا توجد بيانات حالياً')
        else if (r.isPhone)
          SizedBox(
            height: cardHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: huffaz.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: cardWidth,
                child: _huffazCard(context, huffaz[index], branches),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: r.gridColumns,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: r.isWide ? 1.45 : 1.35,
            ),
            itemCount: huffaz.length,
            itemBuilder: (context, index) =>
                _huffazCard(context, huffaz[index], branches),
          ),
      ],
    );
  }

  Widget _huffazCard(
    BuildContext context,
    HuffazEntry entry,
    List<String> branches,
  ) {
    final r = context.responsive;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: EdgeInsets.all(r.sp(16, desktop: 18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: r.sp(20, desktop: 22),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  child: Icon(
                    Icons.person,
                    color: AppColors.primary,
                    size: r.sp(22, desktop: 24),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    entry.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: r.sp(16, desktop: 17),
                    ),
                  ),
                ),
                if (_isContentAdmin && entry.id != null) ...[
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _editHuffaz(entry, branches),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: Colors.red,
                    ),
                    onPressed: () => _deleteHuffaz(entry),
                  ),
                ],
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    entry.branch,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: r.sp(13, desktop: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 4),
                Text(
                  'عام ${entry.year}',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: r.sp(13, desktop: 14),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsSection(BuildContext context, List<NewsItem> news) {
    final r = context.responsive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionTitle(
          title: 'الأخبار والنشاطات',
          icon: Icons.campaign_outlined,
          trailing: _isContentAdmin
              ? IconButton(
                  tooltip: 'إضافة خبر',
                  onPressed: _addNews,
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primary,
                  ),
                )
              : null,
        ),
        SizedBox(height: r.sp(16, desktop: 20)),
        if (news.isEmpty)
          _emptyCard(context, 'لا توجد أخبار حالياً')
        else
          ...news.map((item) => _newsCard(context, item)),
      ],
    );
  }

  Widget _newsCard(BuildContext context, NewsItem item) {
    final r = context.responsive;

    return Card(
      elevation: 0,
      margin: EdgeInsets.only(bottom: r.sp(12, desktop: 14)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: EdgeInsets.all(r.sp(16, desktop: 20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: r.sp(16, desktop: 18),
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.date,
                    style: TextStyle(
                      fontSize: r.sp(12, desktop: 13),
                      color: AppColors.primary,
                    ),
                  ),
                ),
                if (_isContentAdmin && item.id != null) ...[
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _editNews(item),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: Colors.red,
                    ),
                    onPressed: () => _deleteNews(item),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.body,
              style: TextStyle(
                color: Colors.grey.shade700,
                height: 1.6,
                fontSize: r.sp(14, desktop: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBranchesSection(BuildContext context, List<String> branches) {
    final r = context.responsive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionTitle(
          title: 'فروع الدور',
          icon: Icons.location_city,
        ),
        SizedBox(height: r.sp(16, desktop: 20)),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Image.asset(
                AppAssets.branchesMap,
                height: r.sp(180, desktop: 220),
                fit: BoxFit.cover,
              ),
              Padding(
                padding: EdgeInsets.all(r.sp(16, desktop: 20)),
                child: branches.isEmpty
                    ? Text(
                        'جاري تحميل الفروع...',
                        style: TextStyle(fontSize: r.sp(14, desktop: 15)),
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: branches
                            .map(
                              (branch) => Chip(
                                label: Text(
                                  branch,
                                  style: TextStyle(
                                    fontSize: r.sp(13, desktop: 14),
                                  ),
                                ),
                                backgroundColor:
                                    AppColors.primary.withValues(alpha: 0.1),
                                side: BorderSide(
                                  color: AppColors.primary.withValues(alpha: 0.3),
                                ),
                              ),
                            )
                            .toList(),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAboutSection(BuildContext context, AboutInfo about) {
    final r = context.responsive;

    final aboutContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          about.description,
          style: TextStyle(
            color: Colors.grey.shade800,
            height: 1.7,
            fontSize: r.sp(15, desktop: 16),
          ),
        ),
        SizedBox(height: r.sp(24, desktop: 28)),
        const Divider(),
        SizedBox(height: r.sp(16, desktop: 20)),
        Row(
          children: [
            Icon(Icons.contact_mail_outlined, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              'تواصل معنا',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: r.sp(18, desktop: 20),
              ),
            ),
          ],
        ),
        SizedBox(height: r.sp(16, desktop: 20)),
        _contactTile(
          context,
          icon: Icons.email_outlined,
          label: about.email,
          onTap: () => _launchEmail(about.email),
        ),
        const SizedBox(height: 8),
        _contactTile(
          context,
          icon: Icons.phone_outlined,
          label: about.phone,
          onTap: () => _launchPhone(about.phone),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionTitle(
          title: 'من نحن',
          icon: Icons.info_outline,
        ),
        SizedBox(height: r.sp(16, desktop: 20)),
        if (r.isPhone)
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: EdgeInsets.all(r.sp(20, desktop: 24)),
              child: aboutContent,
            ),
          )
        else
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: EdgeInsets.all(r.sp(28, desktop: 32)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: aboutContent),
                  SizedBox(width: r.sp(32, desktop: 48)),
                  Expanded(
                    flex: 2,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        AppAssets.logo,
                        fit: BoxFit.contain,
                        height: r.sp(160, desktop: 200),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _contactTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final r = context.responsive;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: r.sp(12, desktop: 16),
          vertical: r.sp(12, desktop: 14),
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: r.sp(22, desktop: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: r.sp(15, desktop: 16)),
              ),
            ),
            const Icon(Icons.arrow_back_ios_new, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(BuildContext context, String message) {
    final r = context.responsive;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: EdgeInsets.all(r.sp(24, desktop: 28)),
        child: Center(
          child: Text(
            message,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: r.sp(14, desktop: 15),
            ),
          ),
        ),
      ),
    );
  }
}
