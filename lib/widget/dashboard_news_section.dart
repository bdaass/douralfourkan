import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../pages/news_detail_page.dart';
import '../pages/news_editor_page.dart';
import '../responsive_layout.dart';
import 'dashboard_content_editor.dart';
import 'dashboard_page_layout.dart';

/// الأخبار والنشاطات — horizontal cards, tap for detail, admin CRUD.
class DashboardNewsSection extends StatefulWidget {
  final List<NewsItem> news;
  final bool isAdmin;
  final VoidCallback onChanged;

  const DashboardNewsSection({
    super.key,
    required this.news,
    required this.isAdmin,
    required this.onChanged,
  });

  @override
  State<DashboardNewsSection> createState() => _DashboardNewsSectionState();
}

class _DashboardNewsSectionState extends State<DashboardNewsSection> {
  late final PageController _pageController;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.9);
  }

  @override
  void didUpdateWidget(DashboardNewsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.news.length != oldWidget.news.length && _page >= widget.news.length) {
      final next = (widget.news.length - 1).clamp(0, 999);
      _page = next;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients) {
          _pageController.jumpToPage(next);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _openEditor([NewsItem? existing]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewsEditorPage(existing: existing),
      ),
    );
    if (!mounted) return;
    if (saved == true) widget.onChanged();
  }

  Future<void> _delete(NewsItem item) async {
    if (item.id == null) return;
    final confirmed = await DashboardContentEditor.confirmDelete(
      context,
      'حذف الخبر «${item.title}»؟',
    );
    if (!confirmed || !mounted) return;
    await DashboardContentService.deleteNews(item.id!);
    if (!mounted) return;
    widget.onChanged();
  }

  void _openDetail(NewsItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => NewsDetailPage(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final items = widget.news;
    final carouselHeight = r.sp(380, desktop: 420);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionTitle(
          title: 'الأخبار والنشاطات',
          icon: Icons.newspaper_rounded,
          trailing: widget.isAdmin
              ? FilledButton.tonalIcon(
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('إضافة'),
                  style: FilledButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                  ),
                )
              : null,
        ),
        SizedBox(height: r.sp(16, desktop: 20)),
        if (items.isEmpty)
          _EmptyNewsCard(isAdmin: widget.isAdmin, onAdd: () => _openEditor())
        else ...[
          if (items.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.swipe_rounded,
                    size: 18,
                    color: AppColors.primary.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'اسحب للتنقل بين الأخبار',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: r.sp(13, desktop: 14),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            height: carouselHeight,
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) => n.metrics.axis == Axis.horizontal,
              child: PageView.builder(
                controller: _pageController,
                itemCount: items.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _NewsCard(
                      item: item,
                      isAdmin: widget.isAdmin,
                      onTap: () => _openDetail(item),
                      onEdit: () => _openEditor(item),
                      onDelete: () => _delete(item),
                    ),
                  );
                },
              ),
            ),
          ),
          if (items.length > 1) ...[
            SizedBox(height: r.sp(16, desktop: 20)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(items.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primary
                        : AppColors.primary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
          ],
        ],
      ],
    );
  }
}

class _EmptyNewsCard extends StatelessWidget {
  final bool isAdmin;
  final VoidCallback onAdd;

  const _EmptyNewsCard({required this.isAdmin, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(
            Icons.campaign_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'لا توجد أخبار حالياً',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 16,
            ),
          ),
          if (isAdmin) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('إضافة أول خبر'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NewsCard extends StatelessWidget {
  final NewsItem item;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NewsCard({
    required this.item,
    required this.isAdmin,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final imageUrl = item.imageUrl;

    return Material(
      elevation: 8,
      shadowColor: AppColors.primary.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl != null)
              Hero(
                tag: 'news_image_${item.id ?? item.title}',
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _noImage(),
                ),
              )
            else
              _noImage(),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.1),
                    Colors.black.withValues(alpha: 0.82),
                  ],
                  stops: const [0.4, 1],
                ),
              ),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.date,
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: r.sp(12, desktop: 13),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (isAdmin && item.id != null)
              Positioned(
                top: 8,
                left: 8,
                child: PopupMenuButton<String>(
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                  ),
                  color: Colors.white,
                  onSelected: (v) {
                    if (v == 'edit') onEdit();
                    if (v == 'delete') onDelete();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('تعديل')),
                    PopupMenuItem(value: 'delete', child: Text('حذف')),
                  ],
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: r.sp(20, desktop: 24),
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.touch_app_outlined,
                        size: 16,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'اضغط لقراءة التفاصيل',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: r.sp(13, desktop: 14),
                        ),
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

  Widget _noImage() {
    return ColoredBox(
      color: AppColors.primary.withValues(alpha: 0.12),
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 64,
          color: AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}
