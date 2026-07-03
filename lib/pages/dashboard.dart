import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../news_image_service.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../responsive_layout.dart';
import '../web.dart';
import '../widget/dashboard_admin_panel.dart';
import '../widget/dashboard_content_editor.dart';
import '../widget/dashboard_page_layout.dart';
import 'branch_detail_page.dart';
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

  Future<void> _editAbout(AboutInfo about) async {
    final saved = await DashboardContentEditor.showAboutDialog(
      context,
      existing: about,
    );
    if (saved) _reloadContent();
  }

  Future<void> _editBranch(String branch) async {
    final profile = await DashboardContentService.fetchBranchProfile(branch);
    if (!mounted) return;
    final saved = await DashboardContentEditor.showBranchDialog(
      context,
      branchName: branch,
      existing: profile,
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
    if (item.imageStoragePaths.isNotEmpty) {
      await NewsImageService.deleteNewsImages(item.imageStoragePaths);
    } else {
      await NewsImageService.deleteNewsFolder(item.id!);
    }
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
                    const DashboardContent(
                      huffaz: [],
                      news: [],
                      branches: [],
                      branchProfiles: {},
                      about: defaultAboutInfo,
                      stats: DashboardStats(),
                    );

                return CustomScrollView(
                  slivers: [
                    DashboardSiteHeader(
                      isContentAdmin: _isContentAdmin,
                      adminName: globalcurrentusername,
                      onLogin: _openLogin,
                      onLogout: _adminLogout,
                    ),
                    if (_isContentAdmin) ...[
                      SliverToBoxAdapter(child: _buildAdminBanner(context)),
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints:
                                BoxConstraints(maxWidth: r.shellMaxWidth),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: r.horizontalPadding,
                              ),
                              child: DashboardAdminPanel(
                                branches: content.branches,
                                onChanged: _reloadContent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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
        DashboardHeroSection(about: content.about, stats: content.stats),
        SizedBox(height: context.responsive.sp(28, tablet: 32)),
        _buildNewsSection(context, content.news),
        const SizedBox(height: 28),
        _buildBranchesSection(context, content.branches, content.branchProfiles),
        const SizedBox(height: 28),
        _buildHuffazSection(context, content.huffaz, content.branches),
        const SizedBox(height: 28),
        _buildAboutSection(context, content.about),
        const SizedBox(height: 28),
        _buildContactsSection(context, content.about),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildDesktopContent(BuildContext context, DashboardContent content) {
    final r = context.responsive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardHeroSection(about: content.about, stats: content.stats),
        SizedBox(height: r.sp(36, desktop: 48)),
        _buildNewsSection(context, content.news),
        SizedBox(height: r.sp(36, desktop: 48)),
        _buildBranchesSection(context, content.branches, content.branchProfiles),
        SizedBox(height: r.sp(36, desktop: 48)),
        _buildHuffazSection(context, content.huffaz, content.branches),
        SizedBox(height: r.sp(36, desktop: 48)),
        _buildAboutSection(context, content.about),
        SizedBox(height: r.sp(36, desktop: 48)),
        _buildContactsSection(context, content.about),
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
                  'وضع الإدارة — يمكنك تعديل الأخبار والحفاظ والفروع واعتماد التسجيلات',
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

    return DashboardFoldableSection(
      title: 'من أتمّوا الحفظ',
      icon: Icons.workspace_premium,
      initiallyExpanded: false,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'قائمة بحفاظ وحافظات الدور الذين أتموا حفظ القرآن الكريم',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: r.sp(14, desktop: 15),
            ),
          ),
          SizedBox(height: r.sp(16, desktop: 20)),
          if (huffaz.isEmpty)
            _emptyCard(context, 'لا توجد بيانات في القائمة')
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: huffaz.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _huffazCard(context, huffaz[index], branches),
            ),
        ],
      ),
    );
  }

  Widget _huffazCard(
    BuildContext context,
    HuffazEntry entry,
    List<String> branches,
  ) {
    final r = context.responsive;
    final year = entry.year;

    Widget card = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.08),
            Colors.white,
          ],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(r.sp(14, desktop: 18)),
        child: Row(
          children: [
            Container(
              width: r.sp(52, desktop: 58),
              height: r.sp(52, desktop: 58),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                Icons.workspace_premium,
                color: Colors.white,
                size: r.sp(26, desktop: 28),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: r.sp(16, desktop: 18),
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _chipLabel(Icons.location_on_outlined, entry.branch),
                      _chipLabel(Icons.calendar_today_outlined, 'عام $year'),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFFB300).withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                year,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade800,
                  fontSize: r.sp(13, desktop: 14),
                ),
              ),
            ),
            if (_isContentAdmin && entry.id != null) ...[
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
                onSelected: (value) {
                  if (value == 'edit') {
                    _editHuffaz(entry, branches);
                  } else if (value == 'delete') {
                    _deleteHuffaz(entry);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('تعديل')),
                  PopupMenuItem(value: 'delete', child: Text('حذف')),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    if (_isContentAdmin && entry.id != null) {
      return Dismissible(
        key: ValueKey(entry.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 20),
          decoration: BoxDecoration(
            color: Colors.red.shade400,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        confirmDismiss: (_) => DashboardContentEditor.confirmDelete(
          context,
          'حذف ${entry.name} من قائمة الحفاظ؟',
        ),
        onDismissed: (_) => _deleteHuffaz(entry),
        child: card,
      );
    }

    return card;
  }

  Widget _chipLabel(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
        ),
      ],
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
          _emptyCard(context, 'لا توجد بيانات في القائمة')
        else
          ...news.map((item) => _newsCard(context, item)),
      ],
    );
  }

  Widget _newsCard(BuildContext context, NewsItem item) {
    final r = context.responsive;

    Widget card = Container(
      margin: EdgeInsets.only(bottom: r.sp(12, desktop: 14)),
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
      child: Padding(
        padding: EdgeInsets.all(r.sp(16, desktop: 20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.campaign_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: r.sp(16, desktop: 18),
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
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
                    ],
                  ),
                ),
                if (_isContentAdmin && item.id != null)
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editNews(item);
                      } else if (value == 'delete') {
                        _deleteNews(item);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('تعديل')),
                      PopupMenuItem(value: 'delete', child: Text('حذف')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (item.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: r.sp(140, desktop: 160),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: item.imageUrls.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      item.imageUrls[i],
                      width: r.sp(180, desktop: 220),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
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

    if (_isContentAdmin && item.id != null) {
      return Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 20),
          decoration: BoxDecoration(
            color: Colors.red.shade400,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        confirmDismiss: (_) => DashboardContentEditor.confirmDelete(
          context,
          'حذف الخبر «${item.title}»؟',
        ),
        onDismissed: (_) => _deleteNews(item),
        child: card,
      );
    }

    return card;
  }

  Widget _buildBranchesSection(
    BuildContext context,
    List<String> branches,
    Map<String, BranchProfile> profiles,
  ) {
    final r = context.responsive;

    return DashboardFoldableSection(
      title: 'فروع الدور',
      icon: Icons.location_city,
      initiallyExpanded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              AppAssets.branchesMap,
              height: r.sp(160, desktop: 200),
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(height: r.sp(14, desktop: 16)),
          if (branches.isEmpty)
            Text(
              'جاري تحميل الفروع...',
              style: TextStyle(fontSize: r.sp(14, desktop: 15)),
            )
          else
            ...branches.map(
              (branch) => _branchTile(
                context,
                branch,
                profiles[branch],
              ),
            ),
        ],
      ),
    );
  }

  Widget _branchTile(
    BuildContext context,
    String branch,
    BranchProfile? profile,
  ) {
    final r = context.responsive;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BranchDetailPage(
                  branchName: branch,
                  initialProfile: profile,
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.sp(14, desktop: 16),
              vertical: r.sp(14, desktop: 16),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.06),
                  Colors.white,
                ],
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.location_city,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    branch,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: r.sp(15, desktop: 16),
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                if (_isContentAdmin)
                  IconButton(
                    tooltip: 'تعديل الفرع',
                    onPressed: () => _editBranch(branch),
                    icon: Icon(Icons.edit_outlined, color: Colors.grey.shade600),
                  ),
                Icon(
                  Icons.arrow_back_ios_new,
                  size: 16,
                  color: Colors.grey.shade500,
                ),
              ],
            ),
          ),
        ),
      ),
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
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionTitle(
          title: 'من نحن',
          icon: Icons.info_outline,
          trailing: _isContentAdmin
              ? IconButton(
                  tooltip: 'تعديل',
                  onPressed: () => _editAbout(about),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                  ),
                )
              : null,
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

  Widget _buildContactsSection(BuildContext context, AboutInfo about) {
    final r = context.responsive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardSectionTitle(
          title: 'تواصل معنا',
          icon: Icons.contact_mail_outlined,
        ),
        SizedBox(height: r.sp(16, desktop: 20)),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: EdgeInsets.all(r.sp(16, desktop: 20)),
            child: Column(
              children: [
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
