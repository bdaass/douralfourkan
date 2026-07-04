import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../dashboard_contact_service.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';
import '../widget/network_image_gallery.dart';
import 'dashboard_page_layout.dart';

/// Website-style sections below branches and huffaz on the home page.
class DashboardWebSections extends StatelessWidget {
  final AboutInfo about;
  final bool isAdmin;
  final VoidCallback? onEditAbout;

  const DashboardWebSections({
    super.key,
    required this.about,
    this.isAdmin = false,
    this.onEditAbout,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final gap = r.sp(20, desktop: 28);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardFoldableSection(
          title: 'من نحن',
          icon: Icons.info_outline,
          initiallyExpanded: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _InstituteBody(),
              SizedBox(height: gap),
              const _MissionBody(),
            ],
          ),
        ),
        SizedBox(height: gap),
        DashboardFoldableSection(
          title: 'ساهم معنا',
          icon: Icons.volunteer_activism_outlined,
          initiallyExpanded: false,
          child: const _ParticipateBody(),
        ),
        SizedBox(height: gap),
        DashboardFoldableSection(
          title: 'ألبوم الصور',
          icon: Icons.photo_library_outlined,
          initiallyExpanded: false,
          child: const _GalleryBody(),
        ),
        SizedBox(height: gap),
        DashboardContactFormSection(
          about: about,
          isAdmin: isAdmin,
          onEditAbout: onEditAbout,
        ),
        SizedBox(height: gap),
        DashboardFooterSection(about: about),
      ],
    );
  }
}

class _InstituteBody extends StatelessWidget {
  const _InstituteBody();

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    const instituteText =
        'دور الفرقان للحفظ و التلاوة هي دور تعنى بحفظ و تلاوة القرآن الكريم في منطقة عكار - لبنان. '
        'تتبع دور الفرقان للحفظ و التلاوة لمعهد الفرقان للعلوم الشرعية, الذي يندرج في إطار جمعية شباب العطاء الجزيل. '
        'تأسس هذا المعهد في لبنان في العام 1427هـ \\ 2006مـ، و هو مؤسسة تختص في تقديم العلوم الشرعية للطلاب و الطالبات في المراحل الإعدادية و الثانوية.';

    final textStyle = TextStyle(
      color: Colors.grey.shade800,
      height: 1.75,
      fontSize: r.sp(15, desktop: 16),
    );

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: EdgeInsets.all(r.sp(18, desktop: 24)),
        child: r.isPhone
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'معهد الفرقان للعلوم الشرعية',
                    style: textStyle.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                      fontSize: r.sp(17, desktop: 19),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('ضمن جمعية شباب العطاء الجزيل - لبنان',
                      style: textStyle.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Text(instituteText, style: textStyle, textAlign: TextAlign.justify),
                  SizedBox(height: r.sp(16, desktop: 20)),
                  _logosRow(r),
                  SizedBox(height: r.sp(16, desktop: 20)),
                  _servicePhotos(r),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'معهد الفرقان للعلوم الشرعية',
                          style: textStyle.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                            fontSize: r.sp(17, desktop: 19),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text('ضمن جمعية شباب العطاء الجزيل - لبنان',
                            style: textStyle.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 12),
                        Text(instituteText, style: textStyle, textAlign: TextAlign.justify),
                        SizedBox(height: r.sp(16, desktop: 20)),
                        _logosRow(r),
                      ],
                    ),
                  ),
                  SizedBox(width: r.sp(20, desktop: 28)),
                  Expanded(flex: 3, child: _servicePhotos(r)),
                ],
              ),
      ),
    );
  }

  Widget _logosRow(AppResponsive r) {
    return Row(
      children: [
        Expanded(child: Image.asset(AppAssets.logo, height: r.sp(72, desktop: 90))),
        const SizedBox(width: 12),
        Expanded(child: Image.asset(AppAssets.instituteLogo, height: r.sp(72, desktop: 90))),
      ],
    );
  }

  Widget _servicePhotos(AppResponsive r) {
    const images = [AppAssets.service1, AppAssets.service2, AppAssets.service3];
    return Row(
      children: [
        for (var i = 0; i < images.length; i++) ...[
          if (i > 0) SizedBox(width: r.sp(6, desktop: 8)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 1,
                child: Image.asset(images[i], fit: BoxFit.cover),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MissionBody extends StatelessWidget {
  const _MissionBody();

  static const _points = [
    'العناية بإتقان التلاوة و الحفظ',
    'منح إجازة بالسند المتصل الى حضرة النبي ﷺ',
    'القيام بأنشطة ترفيهية و تربوية للطلاب',
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: EdgeInsets.all(r.sp(18, desktop: 24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'دورنا في تحفيظ القرآن وتعليمه',
              style: TextStyle(
                fontSize: r.sp(17, desktop: 19),
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'مساهماتنا في بناء الأجيال',
              style: TextStyle(
                fontSize: r.sp(15, desktop: 16),
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            SizedBox(height: r.sp(12, desktop: 14)),
            Text(
              'تعمل دور الفرقان للحفظ و التلاوة على تقديم تجربة تعليمية شاملة ومتميزة للطلاب في مجال تحفيظ القرآن الكريم وتعليمه. '
              'نحن نؤمن بأن التعليم الجيد لا يقتصر فقط على الحفظ والتلاوة، بل يمتد ليشمل تطوير مهارات الطالب وتنميته تربويًا وروحيًا.',
              style: TextStyle(
                color: Colors.grey.shade800,
                height: 1.75,
                fontSize: r.sp(15, desktop: 16),
              ),
              textAlign: TextAlign.justify,
            ),
            SizedBox(height: r.sp(12, desktop: 14)),
            for (final point in _points)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, color: AppColors.primary, size: r.sp(18, desktop: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        point,
                        style: TextStyle(
                          color: Colors.grey.shade800,
                          fontSize: r.sp(14, desktop: 15),
                          height: 1.55,
                        ),
                      ),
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

class _ParticipateItem {
  final String image;
  final String title;
  final String description;

  const _ParticipateItem({
    required this.image,
    required this.title,
    required this.description,
  });
}

class _ParticipateBody extends StatelessWidget {
  const _ParticipateBody();

  static const _items = [
    _ParticipateItem(
      image: AppAssets.donate1,
      title: 'إنشاء فرع جديد',
      description:
          'إنشاء فرع جديد لدار الفرقان في منطقة جديدة، ليتسنى لنا نشر الخير وتعميم بركة حفظ وتلاوة القرآن في مناطق أوسع',
    ),
    _ParticipateItem(
      image: AppAssets.donate2,
      title: 'دعم المعلمين و المعلمات',
      description:
          'بدعمك للمعلمين والمعلمات، تساهم في نشر نور القرآن وتربية جيل قرآني ينير المستقبل',
    ),
    _ParticipateItem(
      image: AppAssets.donate3,
      title: 'دعم الطلاب المتميزين',
      description:
          'ساهم في دعم الطلاب من خلال الجوائز التحفيزية في المسابقات ومكافأة المتميزين',
    ),
    _ParticipateItem(
      image: AppAssets.donate4,
      title: 'شراء المصاحف و الوسائل المادية',
      description:
          'ساهم في شراء مصاحف وأجزاء من المصحف والوسائل المادية لتعزيز تعلم القرآن الكريم',
    ),
    _ParticipateItem(
      image: AppAssets.donate5,
      title: 'مساهمة شهرية',
      description:
          'اجعل لك مساهمة شهرية في دعم تعليم وتحفيظ القرآن، ليكون لك أجرٌ مستمرٌ بإذن الله',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final columns = r.isPhone ? 1 : (r.isTablet ? 2 : 3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'خيركم من تعلم القرآن وعلمه — ساهم بصدقة جارية وكن شريكًا في الخير',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: r.sp(14, desktop: 15),
            height: 1.6,
          ),
        ),
        SizedBox(height: r.sp(14, desktop: 18)),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _items
                  .map((item) => SizedBox(
                        width: columns == 1 ? double.infinity : itemWidth,
                        child: _ParticipateCard(item: item),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ParticipateCard extends StatelessWidget {
  final _ParticipateItem item;

  const _ParticipateCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Image.asset(item.image, fit: BoxFit.cover),
          ),
          Padding(
            padding: EdgeInsets.all(r.sp(14, desktop: 16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: r.sp(15, desktop: 16),
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.description,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: r.sp(13, desktop: 14),
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryBody extends StatelessWidget {
  const _GalleryBody();

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final columns = r.isPhone ? 2 : 4;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: 1,
      ),
      itemCount: AppAssets.galleryImages.length,
      itemBuilder: (context, index) {
        final path = AppAssets.galleryImages[index];
        return InkWell(
          onTap: () => NetworkImageGallery.openAssets(
            context,
            assetPaths: AppAssets.galleryImages,
            initialIndex: index,
          ),
          child: Image.asset(path, fit: BoxFit.cover),
        );
      },
    );
  }
}

class DashboardContactFormSection extends StatefulWidget {
  final AboutInfo about;
  final bool isAdmin;
  final VoidCallback? onEditAbout;

  const DashboardContactFormSection({
    super.key,
    required this.about,
    this.isAdmin = false,
    this.onEditAbout,
  });

  @override
  State<DashboardContactFormSection> createState() =>
      _DashboardContactFormSectionState();
}

class _DashboardContactFormSectionState extends State<DashboardContactFormSection> {
  final _nameCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subjectCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final error = await DashboardContactService.submit(
      name: _nameCtrl.text,
      subject: _subjectCtrl.text,
      message: _messageCtrl.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    _nameCtrl.clear();
    _subjectCtrl.clear();
    _messageCtrl.clear();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تم الإرسال'),
        content: const Text('تم إرسال الرسالة. شكراً لتواصلكم!'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionTitle(
          title: 'تواصل معنا',
          icon: Icons.contact_mail_outlined,
          trailing: widget.isAdmin && widget.onEditAbout != null
              ? IconButton(
                  tooltip: 'تعديل بيانات التواصل',
                  onPressed: widget.onEditAbout,
                  icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                )
              : null,
        ),
        SizedBox(height: r.sp(12, desktop: 16)),
        Card(
          elevation: 0,
          color: const Color(0xFFF4F4F4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: EdgeInsets.all(r.sp(18, desktop: 24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'الاسم',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                SizedBox(height: r.sp(10, desktop: 12)),
                TextField(
                  controller: _subjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'البريد الالكتروني أو رقم الهاتف',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                SizedBox(height: r.sp(10, desktop: 12)),
                TextField(
                  controller: _messageCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'الرسالة',
                    filled: true,
                    fillColor: Colors.white,
                    alignLabelWithHint: true,
                  ),
                ),
                SizedBox(height: r.sp(14, desktop: 16)),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDarker,
                    padding: EdgeInsets.symmetric(vertical: r.sp(13, desktop: 15)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('إرسال'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class DashboardFooterSection extends StatelessWidget {
  final AboutInfo about;

  const DashboardFooterSection({super.key, required this.about});

  static const _facebook = 'https://www.facebook.com/maahadelfourkan';
  static const _instagram = 'https://www.instagram.com/maahad.alfurqan/';

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Container(
      padding: EdgeInsets.all(r.sp(20, desktop: 28)),
      decoration: BoxDecoration(
        color: const Color(0xFF1D8554),
        borderRadius: BorderRadius.circular(14),
      ),
      child: r.isPhone
          ? _footerColumn(r)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _footerColumn(r)),
                const SizedBox(width: 32),
                Expanded(child: _hoursColumn(r)),
              ],
            ),
    );
  }

  Widget _footerColumn(AppResponsive r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'مركزنا الأساسي',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: r.sp(18, desktop: 22),
          ),
        ),
        SizedBox(height: r.sp(10, desktop: 12)),
        _footerLine(Icons.location_on_outlined,
            'جمعية شباب العطاء الجزيل, البيرة - عكار, لبنان'),
        _footerLine(Icons.phone_outlined, about.phone),
        _footerLine(Icons.email_outlined, about.email),
        SizedBox(height: r.sp(8, desktop: 10)),
        Row(
          children: [
            _socialButton(Icons.facebook, () => _openUrl(_facebook)),
            const SizedBox(width: 8),
            _socialButton(Icons.camera_alt_outlined, () => _openUrl(_instagram)),
          ],
        ),
        if (r.isPhone) ...[
          SizedBox(height: r.sp(16, desktop: 20)),
          _hoursColumn(r),
        ],
        SizedBox(height: r.sp(16, desktop: 20)),
        Divider(color: Colors.white.withValues(alpha: 0.25)),
        const SizedBox(height: 10),
        Text(
          '© Dour-alfourkan, All Right Reserved.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: r.sp(12, desktop: 13),
          ),
        ),
      ],
    );
  }

  Widget _hoursColumn(AppResponsive r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ساعات العمل',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: r.sp(18, desktop: 20),
          ),
        ),
        SizedBox(height: r.sp(8, desktop: 10)),
        _hoursBlock('الاثنين - الجمعة', '09:00 صباحًا - 07:00 مساءً'),
        _hoursBlock('السبت', '09:00 صباحًا - 12:00 مساءً'),
        _hoursBlock('الأحد', '09:00 صباحًا - 07:00 مساءً'),
      ],
    );
  }

  Widget _footerLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white, height: 1.45, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hoursBlock(String day, String hours) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(day, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
          Text(
            hours,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _socialButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}
