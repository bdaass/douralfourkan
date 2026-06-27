import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import '../widget/dashboard_content_editor.dart';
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
    final isWide = ResponsiveLayout.isWideScreen(context);

    return ResponsiveScaffold(
      body: WillPopScope(
        onWillPop: () async {
          SystemNavigator.pop();
          return false;
        },
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: const Color(0xFFF5F7FA),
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
                    _buildAppBar(context),
                    if (_isContentAdmin)
                      SliverToBoxAdapter(child: _buildAdminBanner()),
                    SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1200),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildHero(context, content.about),
                                const SizedBox(height: 32),
                                _buildHuffazSection(
                                  context,
                                  content.huffaz,
                                  content.branches,
                                  isWide,
                                ),
                                const SizedBox(height: 32),
                                if (isWide)
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _buildNewsSection(content.news),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(child: _buildBranchesSection(content.branches)),
                                    ],
                                  )
                                else ...[
                                  _buildNewsSection(content.news),
                                  const SizedBox(height: 32),
                                  _buildBranchesSection(content.branches),
                                ],
                                const SizedBox(height: 32),
                                _buildAboutSection(content.about),
                                const SizedBox(height: 40),
                              ],
                            ),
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

  Widget _buildAdminBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.admin_panel_settings, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'وضع الإدارة — يمكنك تعديل الأخبار وقائمة الحفاظ',
              style: TextStyle(color: Colors.grey.shade800, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      backgroundColor: AppColors.primaryDark,
      foregroundColor: Colors.white,
      title: Row(
        children: [
          Image.asset(AppAssets.logo, height: 36),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'دور الفرقان',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ],
      ),
      actions: [
        if (_isContentAdmin)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Center(
              child: Text(
                globalcurrentusername,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: FilledButton.icon(
            onPressed: _isContentAdmin ? _adminLogout : _openLogin,
            icon: Icon(_isContentAdmin ? Icons.logout : Icons.login, size: 20),
            label: Text(_isContentAdmin ? 'تسجيل الخروج' : 'تسجيل الدخول'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHero(BuildContext context, AboutInfo about) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDarker, AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            about.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'حفظ وتلاوة القرآن الكريم في عكار - لبنان',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _heroStat('15+', 'فرعًا'),
              _heroStat('1500+', 'طالب وطالبة'),
              _heroStat('25', 'حافظًا سنويًا'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    String title,
    IconData icon, {
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildHuffazSection(
    BuildContext context,
    List<HuffazEntry> huffaz,
    List<String> branches,
    bool isWide,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle(
          'من أتمّوا الحفظ',
          Icons.workspace_premium,
          trailing: _isContentAdmin
              ? IconButton(
                  tooltip: 'إضافة حافظ',
                  onPressed: () => _addHuffaz(branches),
                  icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                )
              : null,
        ),
        const SizedBox(height: 8),
        Text(
          'قائمة بحفاظ وحافظات الدور الذين أتموا حفظ القرآن الكريم',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
        ),
        const SizedBox(height: 16),
        if (huffaz.isEmpty)
          _emptyCard('لا توجد بيانات حالياً')
        else if (isWide)
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: huffaz
                .map(
                  (e) => SizedBox(
                    width: 220,
                    height: _isContentAdmin && e.id != null ? 170 : 150,
                    child: _huffazCard(e, branches),
                  ),
                )
                .toList(),
          )
        else
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: huffaz.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: 220,
                child: _huffazCard(huffaz[index], branches),
              ),
            ),
          ),
      ],
    );
  }

  Widget _huffazCard(HuffazEntry entry, List<String> branches) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary.withOpacity(0.15),
                  child: const Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    entry.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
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
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    onPressed: () => _deleteHuffaz(entry),
                  ),
                ],
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    entry.branch,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  'عام ${entry.year}',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsSection(List<NewsItem> news) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle(
          'الأخبار والنشاطات',
          Icons.campaign_outlined,
          trailing: _isContentAdmin
              ? IconButton(
                  tooltip: 'إضافة خبر',
                  onPressed: _addNews,
                  icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                )
              : null,
        ),
        const SizedBox(height: 16),
        if (news.isEmpty)
          _emptyCard('لا توجد أخبار حالياً')
        else
          ...news.map(_newsCard),
      ],
    );
  }

  Widget _newsCard(NewsItem item) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.date,
                    style: const TextStyle(fontSize: 12, color: AppColors.primary),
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
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    onPressed: () => _deleteNews(item),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.body,
              style: TextStyle(color: Colors.grey.shade700, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBranchesSection(List<String> branches) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle('فروع الدور', Icons.location_city),
        const SizedBox(height: 16),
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
                height: 180,
                fit: BoxFit.cover,
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: branches.isEmpty
                    ? const Text('جاري تحميل الفروع...')
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: branches
                            .map(
                              (branch) => Chip(
                                label: Text(branch),
                                backgroundColor: AppColors.primary.withOpacity(0.1),
                                side: BorderSide(color: AppColors.primary.withOpacity(0.3)),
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

  Widget _buildAboutSection(AboutInfo about) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle('من نحن', Icons.info_outline),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  about.description,
                  style: TextStyle(color: Colors.grey.shade800, height: 1.7, fontSize: 15),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.contact_mail_outlined, color: AppColors.primary),
                    const SizedBox(width: 8),
                    const Text(
                      'تواصل معنا',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _contactTile(
                  icon: Icons.email_outlined,
                  label: about.email,
                  onTap: () => _launchEmail(about.email),
                ),
                const SizedBox(height: 8),
                _contactTile(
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

  Widget _contactTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
            const Icon(Icons.arrow_back_ios_new, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(String message) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(message, style: TextStyle(color: Colors.grey.shade600)),
        ),
      ),
    );
  }
}
