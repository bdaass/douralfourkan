import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../responsive_layout.dart';
import '../web.dart';
import '../widget/dashboard_admin_panel.dart';
import '../widget/dashboard_content_editor.dart';
import '../widget/dashboard_page_layout.dart';
import '../widget/dashboard_news_section.dart';
import '../widget/dashboard_web_sections.dart';
import '../widget/web_layout.dart';
import 'branch_detail_page.dart';
import 'login.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<DashboardContent> _contentFuture;
  DashboardContent? _cachedContent;
  bool _isContentAdmin = false;
  StreamSubscription<DashboardContent>? _cacheSubscription;
  final _scrollController = ScrollController();
  final _newsSectionKey = GlobalKey();
  final _branchesSectionKey = GlobalKey();
  final _whoWeAreSectionKey = GlobalKey();
  final _contactSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    prefetchBranchesData();
    _contentFuture = DashboardContentService.load().then((content) {
      _cachedContent = content;
      return content;
    });
    _cacheSubscription = DashboardContentService.onCacheUpdated.listen((_) {
      _applyCachedContent();
    });
    _isContentAdmin = globalcurrentusertype == 'admin';
    _loadAdminSession();
  }

  @override
  void dispose() {
    _cacheSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToNavSection(String label) {
    final GlobalKey targetKey;
    switch (label) {
      case 'الأخبار':
        targetKey = _newsSectionKey;
      case 'الفروع':
        targetKey = _branchesSectionKey;
      case 'من نحن':
        targetKey = _whoWeAreSectionKey;
      case 'تواصل معنا':
        targetKey = _contactSectionKey;
      default:
        return;
    }

    final targetContext = targetKey.currentContext;
    if (targetContext == null) return;

    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
      alignment: 0.06,
    );
  }

  Future<void> _reloadContent({bool forceRefresh = false}) async {
    final future = DashboardContentService.load(forceRefresh: forceRefresh)
        .then((content) {
      _cachedContent = content;
      return content;
    });
    setState(() => _contentFuture = future);
    await future;
  }

  void _applyCachedContent() {
    final cached = DashboardContentService.peekCache();
    if (cached == null || !mounted) return;
    setState(() {
      _cachedContent = cached;
      _contentFuture = Future.value(cached);
    });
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

  Future<void> _editWhoWeAre(AboutInfo about) async {
    final saved = await DashboardContentEditor.showWhoWeAreDialog(
      context,
      existing: about,
    );
    if (saved) _applyCachedContent();
  }

  Future<void> _editContact(AboutInfo about) async {
    final saved = await DashboardContentEditor.showContactDialog(
      context,
      existing: about,
    );
    if (saved) _applyCachedContent();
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
            backgroundColor: WebLayout.pageBackground(context),
            body: FutureBuilder<DashboardContent>(
              future: _contentFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    _cachedContent == null) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                if (snapshot.hasError && _cachedContent == null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'تعذر تحميل الصفحة.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final content = snapshot.data ??
                    _cachedContent ??
                    const DashboardContent(
                      huffaz: [],
                      news: [],
                      branches: [],
                      branchProfiles: {},
                      about: defaultAboutInfo,
                      stats: DashboardStats(),
                    );

                return CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    DashboardSiteHeader(
                      isContentAdmin: _isContentAdmin,
                      adminName: globalcurrentusername,
                      onLogin: _openLogin,
                      onLogout: _adminLogout,
                      onNavTap: r.isWebsite ? _scrollToNavSection : null,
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
                            child: _buildHomeContent(context, content),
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

  Widget _buildHomeContent(BuildContext context, DashboardContent content) {
    final r = context.responsive;
    final gap = r.sp(20, desktop: 32);
    final bottomGap = r.sp(32, desktop: 56);

    if (r.isWebsite) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: r.sp(16, desktop: 24)),
          WebHeroBanner(
            onLogin: _isContentAdmin ? null : _openLogin,
          ),
          if (r.isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _buildNewsSection(context, content.news),
                ),
                SizedBox(width: gap),
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      DashboardStatsStrip(stats: content.stats),
                      SizedBox(height: gap),
                      _buildHuffazSection(context, content.huffaz, content.branches),
                    ],
                  ),
                ),
              ],
            )
          else ...[
            _buildNewsSection(context, content.news),
            SizedBox(height: gap),
            DashboardStatsStrip(stats: content.stats),
          ],
          SizedBox(height: gap),
          _buildBranchesSection(context, content.branches, content.branchProfiles),
          if (!r.isDesktop) ...[
            SizedBox(height: gap),
            _buildHuffazSection(context, content.huffaz, content.branches),
          ],
          SizedBox(height: gap),
          DashboardWebSections(
            about: content.about,
            isAdmin: _isContentAdmin,
            whoWeAreSectionKey: _whoWeAreSectionKey,
            contactSectionKey: _contactSectionKey,
            onEditWhoWeAre: () => _editWhoWeAre(content.about),
            onEditContact: () => _editContact(content.about),
          ),
          SizedBox(height: bottomGap),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: r.sp(12, desktop: 16)),
        _buildNewsSection(context, content.news),
        SizedBox(height: gap),
        DashboardStatsStrip(stats: content.stats),
        SizedBox(height: gap),
        _buildBranchesSection(context, content.branches, content.branchProfiles),
        SizedBox(height: gap),
        _buildHuffazSection(context, content.huffaz, content.branches),
        SizedBox(height: gap),
        DashboardWebSections(
          about: content.about,
          isAdmin: _isContentAdmin,
          whoWeAreSectionKey: _whoWeAreSectionKey,
          contactSectionKey: _contactSectionKey,
          onEditWhoWeAre: () => _editWhoWeAre(content.about),
          onEditContact: () => _editContact(content.about),
        ),
        SizedBox(height: bottomGap),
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
                  'وضع الإدارة — يمكنك تعديل الأخبار والحفاظ والفروع واعتماد التسجيلات وإرسال طلبات الفروع للمدير',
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
    return KeyedSubtree(
      key: _newsSectionKey,
      child: DashboardNewsSection(
        news: news,
        isAdmin: _isContentAdmin,
        onChanged: _reloadContent,
      ),
    );
  }

  Widget _buildBranchesSection(
    BuildContext context,
    List<String> branches,
    Map<String, BranchProfile> profiles,
  ) {
    final r = context.responsive;

    return KeyedSubtree(
      key: _branchesSectionKey,
      child: DashboardFoldableSection(
        title: 'فروع الدور',
        icon: Icons.location_city,
        initiallyExpanded: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (branches.isEmpty)
              Text(
                'جاري تحميل الفروع...',
                style: TextStyle(fontSize: r.sp(14, desktop: 15)),
              )
            else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: r.isWebsite ? (r.isDesktop ? 4 : 3) : 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: r.isWebsite ? 2.4 : (r.isPhone ? 2.8 : 3.2),
              ),
              itemCount: branches.length,
              itemBuilder: (context, index) => _branchTile(
                context,
                branches[index],
                profiles[branches[index]],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _branchTile(
    BuildContext context,
    String branch,
    BranchProfile? profile,
  ) {
    final r = context.responsive;

    return Material(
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
            horizontal: r.sp(10, desktop: 12),
            vertical: r.sp(10, desktop: 12),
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
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.location_city,
                  color: AppColors.primary,
                  size: r.sp(18, desktop: 20),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  branch,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: r.sp(13, desktop: 14),
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              if (_isContentAdmin)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'تعديل الفرع',
                  onPressed: () => _editBranch(branch),
                  icon: Icon(
                    Icons.edit_outlined,
                    color: Colors.grey.shade600,
                    size: 18,
                  ),
                ),
              Icon(
                Icons.arrow_back_ios_new,
                size: 14,
                color: Colors.grey.shade500,
              ),
            ],
          ),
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
