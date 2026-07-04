import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';
import '../widget/network_image_gallery.dart';

/// Full-screen preview: image, title, date, and description.
class NewsDetailPage extends StatelessWidget {
  final NewsItem item;

  const NewsDetailPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final imageUrl = item.imageUrl;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: r.sp(340, desktop: 420),
              pinned: true,
              stretch: true,
              backgroundColor: AppColors.primaryDark,
              foregroundColor: Colors.white,
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [
                  StretchMode.zoomBackground,
                  StretchMode.blurBackground,
                ],
                background: imageUrl != null
                    ? GestureDetector(
                        onTap: () => NetworkImageGallery.open(
                          context,
                          imageUrls: [imageUrl],
                        ),
                        child: Hero(
                          tag: 'news_image_${item.id ?? item.title}',
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _imagePlaceholder(),
                              ),
                              Positioned(
                                left: 16,
                                bottom: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.zoom_in_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'اضغط لتكبير الصورة',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _imagePlaceholder(),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                transform: Matrix4.translationValues(0, -24, 0),
                padding: EdgeInsets.fromLTRB(
                  r.sp(24, desktop: 32),
                  r.sp(28, desktop: 36),
                  r.sp(24, desktop: 32),
                  r.sp(40, desktop: 48),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: AppColors.primaryDark,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            item.date,
                            style: TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                              fontSize: r.sp(13, desktop: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: r.sp(16, desktop: 20)),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: r.sp(24, desktop: 28),
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarker,
                        height: 1.35,
                      ),
                    ),
                    SizedBox(height: r.sp(20, desktop: 24)),
                    Text(
                      item.body,
                      style: TextStyle(
                        fontSize: r.sp(16, desktop: 18),
                        color: Colors.grey.shade800,
                        height: 1.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return ColoredBox(
      color: AppColors.primary.withValues(alpha: 0.15),
      child: Center(
        child: Icon(
          Icons.campaign_outlined,
          size: 72,
          color: AppColors.primary.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}
