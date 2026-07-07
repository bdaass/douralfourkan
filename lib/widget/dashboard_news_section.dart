import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../pages/news_detail_page.dart';
import '../pages/news_editor_page.dart';
import '../responsive_layout.dart';
import '../static_classes.dart';
import 'app_network_image.dart';
import 'dashboard_content_editor.dart';
import 'dashboard_page_layout.dart';
import 'network_image_gallery.dart';
import 'web_layout.dart';

/// Fixed-size image slider — tap opens detail page with title and description.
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
  static const double _slideAspectRatio = 16 / 9;

  late final PageController _pageController;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(DashboardNewsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_page >= widget.news.length && widget.news.isNotEmpty) {
      final next = widget.news.length - 1;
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
      MaterialPageRoute(builder: (_) => NewsEditorPage(existing: existing)),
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
    final navigator = navigatorKey.currentState ??
        Navigator.of(context, rootNavigator: true);
    navigator.push(
      MaterialPageRoute(builder: (_) => NewsDetailPage(item: item)),
    );
  }

  void _openImage(NewsItem item) {
    final url = item.imageUrl?.trim();
    if (url == null || url.isEmpty) {
      _openDetail(item);
      return;
    }
    NetworkImageGallery.open(context, imageUrls: [url]);
  }

  void _goToPage(int delta) {
    if (widget.news.isEmpty) return;
    final next = (_page + delta).clamp(0, widget.news.length - 1);
    if (next == _page) return;
    setState(() => _page = next);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final items = widget.news;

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
        SizedBox(height: r.sp(12, desktop: 16)),
        if (items.isEmpty)
          AspectRatio(
            aspectRatio: _slideAspectRatio,
            child: _EmptyNewsCard(isAdmin: widget.isAdmin, onAdd: () => _openEditor()),
          )
        else ...[
          AspectRatio(
            aspectRatio: _slideAspectRatio,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: items.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: items.length > 1 ? (r.isPhone ? 4 : 8) : 0,
                      ),
                      child: _NewsImageSlide(
                        item: item,
                        isAdmin: widget.isAdmin,
                        openImageOnTap: r.isWebsite,
                        onImageTap: () => _openImage(item),
                        onDetailTap: () => _openDetail(item),
                        onEdit: () => _openEditor(item),
                        onDelete: () => _delete(item),
                      ),
                    );
                  },
                ),
                if (items.length > 1) ...[
                  Positioned(
                    right: 0,
                    child: _CarouselArrow(
                      icon: Icons.chevron_right_rounded,
                      label: 'السابق',
                      onPressed: _page > 0 ? () => _goToPage(-1) : null,
                      compact: r.isPhone,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    child: _CarouselArrow(
                      icon: Icons.chevron_left_rounded,
                      label: 'التالي',
                      onPressed:
                          _page < items.length - 1 ? () => _goToPage(1) : null,
                      compact: r.isPhone,
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_page + 1} / ${items.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (items.length > 1) ...[
            SizedBox(height: r.sp(10, desktop: 12)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _CarouselArrow(
                  icon: Icons.chevron_right_rounded,
                  label: null,
                  onPressed: _page > 0 ? () => _goToPage(-1) : null,
                  compact: true,
                  outlined: true,
                ),
                const SizedBox(width: 8),
                ...List.generate(items.length.clamp(0, 12), (i) {
                  final active = i == _page;
                  return GestureDetector(
                    onTap: () {
                      if (i == _page) return;
                      setState(() => _page = i);
                      if (_pageController.hasClients) {
                        _pageController.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                  );
                }),
                if (items.length > 12)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      '+${items.length - 12}',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                _CarouselArrow(
                  icon: Icons.chevron_left_rounded,
                  label: null,
                  onPressed:
                      _page < items.length - 1 ? () => _goToPage(1) : null,
                  compact: true,
                  outlined: true,
                ),
              ],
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.campaign_outlined, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            'لا توجد أخبار حالياً',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
          ),
          if (isAdmin) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('إضافة أول خبر'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            ),
          ],
        ],
      ),
    );
  }
}

/// Image-only slide inside the fixed viewport.
class _NewsImageSlide extends StatelessWidget {
  final NewsItem item;
  final bool isAdmin;
  final bool openImageOnTap;
  final VoidCallback onImageTap;
  final VoidCallback onDetailTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NewsImageSlide({
    required this.item,
    required this.isAdmin,
    this.openImageOnTap = false,
    required this.onImageTap,
    required this.onDetailTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = item.imageUrl;
    final onWeb = WebLayout.isWebsite(context);

    return Material(
      elevation: 4,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: MouseRegion(
              cursor: imageUrl != null
                  ? SystemMouseCursors.zoomIn
                  : SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: openImageOnTap ? onImageTap : onDetailTap,
                child: imageUrl != null
                    ? AppNetworkImage(
                        url: imageUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorWidget: _noImage(),
                      )
                    : _noImage(),
              ),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            right: 12,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onDetailTap,
                borderRadius: BorderRadius.circular(10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (onWeb && imageUrl != null) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.open_in_full_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (isAdmin && item.id != null)
            Positioned(
              top: 8,
              left: 8,
              child: Material(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _showAdminMenu(context),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.more_vert, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showAdminMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('تعديل'),
              onTap: () {
                Navigator.pop(ctx);
                onEdit();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('حذف', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                onDelete();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _noImage() {
    return ColoredBox(
      color: AppColors.primary.withValues(alpha: 0.1),
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 56,
          color: AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _CarouselArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final bool compact;
  final bool outlined;
  final String? label;

  const _CarouselArrow({
    required this.icon,
    this.onPressed,
    this.compact = false,
    this.outlined = false,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final size = compact ? 36.0 : 44.0;
    final iconSize = compact ? 22.0 : 28.0;

    Widget button = Material(
      elevation: enabled ? 4 : 0,
      shadowColor: Colors.black26,
      color: outlined
          ? Colors.white
          : Colors.white.withValues(alpha: enabled ? 0.95 : 0.55),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            color: enabled
                ? (outlined ? AppColors.primaryDark : AppColors.primaryDark)
                : Colors.grey.shade400,
            size: iconSize,
          ),
        ),
      ),
    );

    if (!outlined && !compact) {
      button = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: enabled ? 0.2 : 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: button,
      );
    }

    if (label == null) return button;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: 4),
        Text(
          label!,
          style: TextStyle(
            fontSize: 10,
            color: enabled ? AppColors.textMuted : Colors.grey.shade400,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
