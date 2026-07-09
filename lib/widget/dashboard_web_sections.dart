import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../dashboard_contact_service.dart';
import '../dashboard_content_service.dart';
import '../responsive_layout.dart';
import 'dashboard_page_layout.dart';
import 'responsive_form_widgets.dart';
import 'web_layout.dart';

/// Website-style sections below branches and huffaz on the home page.
class DashboardWebSections extends StatelessWidget {
  final AboutInfo about;
  final bool isAdmin;
  final bool showWhoWeAre;
  final Key? whoWeAreSectionKey;
  final Key? contactSectionKey;
  final VoidCallback? onEditWhoWeAre;
  final VoidCallback? onEditContact;

  const DashboardWebSections({
    super.key,
    required this.about,
    this.isAdmin = false,
    this.showWhoWeAre = true,
    this.whoWeAreSectionKey,
    this.contactSectionKey,
    this.onEditWhoWeAre,
    this.onEditContact,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final gap = r.sp(20, desktop: 28);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showWhoWeAre) ...[
          DashboardWhoWeAreSection(
            key: whoWeAreSectionKey,
            about: about,
            isAdmin: isAdmin,
            onEditWhoWeAre: onEditWhoWeAre,
          ),
          SizedBox(height: gap),
        ],
        DashboardFoldableSection(
          title: 'ساهم معنا',
          icon: Icons.volunteer_activism_outlined,
          initiallyExpanded: false,
          child: const _ParticipateBody(),
        ),
        SizedBox(height: gap),
        KeyedSubtree(
          key: contactSectionKey,
          child: DashboardContactFormSection(
            about: about,
            isAdmin: isAdmin,
            onEditContact: onEditContact,
          ),
        ),
        SizedBox(height: gap),
        DashboardFooterSection(about: about),
      ],
    );
  }
}

class DashboardWhoWeAreSection extends StatelessWidget {
  final AboutInfo about;
  final bool isAdmin;
  final VoidCallback? onEditWhoWeAre;

  const DashboardWhoWeAreSection({
    super.key,
    required this.about,
    this.isAdmin = false,
    this.onEditWhoWeAre,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final gap = r.sp(16, desktop: 20);

    return DashboardFoldableSection(
      title: 'من نحن',
      icon: Icons.info_outline,
      initiallyExpanded: true,
      trailing: isAdmin && onEditWhoWeAre != null
          ? IconButton(
              tooltip: 'تعديل من نحن',
              onPressed: onEditWhoWeAre,
              icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InstituteBody(about: about),
          SizedBox(height: gap),
          _MissionBody(about: about),
        ],
      ),
    );
  }
}

class _InstituteBody extends StatelessWidget {
  final AboutInfo about;

  const _InstituteBody({required this.about});

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              about.instituteTitle,
              style: textStyle.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
                fontSize: r.sp(17, desktop: 19),
              ),
            ),
            if (about.instituteSubtitle.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                about.instituteSubtitle,
                style: textStyle.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 12),
            Text(about.instituteBody, style: textStyle, textAlign: TextAlign.justify),
            SizedBox(height: r.sp(24, desktop: 32)),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: r.sp(20, desktop: 32),
              runSpacing: 16,
              children: [
                Image.asset(
                  AppAssets.logo,
                  height: r.sp(110, desktop: 140),
                  fit: BoxFit.contain,
                ),
                Image.asset(
                  AppAssets.instituteLogo,
                  height: r.sp(110, desktop: 140),
                  fit: BoxFit.contain,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionBody extends StatelessWidget {
  final AboutInfo about;

  const _MissionBody({required this.about});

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
              about.missionTitle,
              style: TextStyle(
                fontSize: r.sp(17, desktop: 19),
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
              ),
            ),
            if (about.missionSubtitle.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                about.missionSubtitle,
                style: TextStyle(
                  fontSize: r.sp(15, desktop: 16),
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
            SizedBox(height: r.sp(12, desktop: 14)),
            Text(
              about.missionBody,
              style: TextStyle(
                color: Colors.grey.shade800,
                height: 1.75,
                fontSize: r.sp(15, desktop: 16),
              ),
              textAlign: TextAlign.justify,
            ),
            SizedBox(height: r.sp(12, desktop: 14)),
            for (final point in about.missionPoints)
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
  final IconData icon;

  const _ParticipateItem({
    required this.image,
    required this.title,
    required this.description,
    required this.icon,
  });
}

class _ParticipateBody extends StatelessWidget {
  const _ParticipateBody();

  static const _items = [
    _ParticipateItem(
      image: AppAssets.donate1,
      icon: Icons.add_location_alt_outlined,
      title: 'إنشاء فرع جديد',
      description:
          'إنشاء فرع جديد لدار الفرقان في منطقة جديدة، ليتسنى لنا نشر الخير وتعميم بركة حفظ وتلاوة القرآن في مناطق أوسع',
    ),
    _ParticipateItem(
      image: AppAssets.donate2,
      icon: Icons.school_outlined,
      title: 'دعم المعلمين و المعلمات',
      description:
          'بدعمك للمعلمين والمعلمات، تساهم في نشر نور القرآن وتربية جيل قرآني ينير المستقبل',
    ),
    _ParticipateItem(
      image: AppAssets.donate3,
      icon: Icons.emoji_events_outlined,
      title: 'دعم الطلاب المتميزين',
      description:
          'ساهم في دعم الطلاب من خلال الجوائز التحفيزية في المسابقات ومكافأة المتميزين',
    ),
    _ParticipateItem(
      image: AppAssets.donate4,
      icon: Icons.menu_book_outlined,
      title: 'شراء المصاحف و الوسائل المادية',
      description:
          'ساهم في شراء مصاحف وأجزاء من المصحف والوسائل المادية لتعزيز تعلم القرآن الكريم',
    ),
    _ParticipateItem(
      image: AppAssets.donate5,
      icon: Icons.favorite_outline,
      title: 'مساهمة شهرية',
      description:
          'اجعل لك مساهمة شهرية في دعم تعليم وتحفيظ القرآن، ليكون لك أجرٌ مستمرٌ بإذن الله',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    final intro = Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.sp(16, desktop: 20),
        vertical: r.sp(14, desktop: 16),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.12),
            AppColors.primary.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Text(
        'خيركم من تعلم القرآن وعلمه — ساهم بصدقة جارية وكن شريكًا في الخير',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.primaryDarker,
          fontSize: r.sp(15, desktop: 16),
          fontWeight: FontWeight.w600,
          height: 1.6,
        ),
      ),
    );

    if (WebLayout.isWebsite(context)) {
      final columns = r.isDesktop ? 3 : 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          intro,
          SizedBox(height: r.sp(16, desktop: 20)),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              mainAxisExtent: r.isDesktop ? 124 : 132,
            ),
            itemCount: _items.length,
            itemBuilder: (context, index) =>
                _ParticipateCard(item: _items[index]),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        intro,
        SizedBox(height: r.sp(16, desktop: 20)),
        ..._items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ParticipateCard(item: item),
            )),
      ],
    );
  }
}

class _ParticipateCard extends StatelessWidget {
  final _ParticipateItem item;

  const _ParticipateCard({required this.item});

  Widget _iconBadge(AppResponsive r, {required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Icon(
        item.icon,
        color: AppColors.primary,
        size: size * 0.52,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final onWeb = WebLayout.isWebsite(context);
    final iconSize = r.sp(52, desktop: 56);

    if (onWeb) {
      return WebContentCard(
        padding: EdgeInsets.all(r.sp(12, desktop: 14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _iconBadge(r, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: r.sp(13, desktop: 14),
                      color: AppColors.primaryDark,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: r.sp(11, desktop: 12),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 5,
                color: AppColors.primary,
              ),
              Padding(
                padding: EdgeInsets.all(r.sp(14, desktop: 16)),
                child: _iconBadge(r, size: iconSize),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    0,
                    r.sp(14, desktop: 16),
                    r.sp(14, desktop: 16),
                    r.sp(14, desktop: 16),
                  ),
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
                      const SizedBox(height: 8),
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DashboardContactFormSection extends StatefulWidget {
  final AboutInfo about;
  final bool isAdmin;
  final VoidCallback? onEditContact;

  const DashboardContactFormSection({
    super.key,
    required this.about,
    this.isAdmin = false,
    this.onEditContact,
  });

  @override
  State<DashboardContactFormSection> createState() =>
      _DashboardContactFormSectionState();
}

class _DashboardContactFormSectionState extends State<DashboardContactFormSection> {
  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final error = await DashboardContactService.submit(
      name: _nameCtrl.text,
      contact: _contactCtrl.text,
      message: _messageCtrl.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    _nameCtrl.clear();
    _contactCtrl.clear();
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
    final onWeb = WebLayout.isWebsite(context);

    Widget formCard = Card(
      elevation: 0,
      color: onWeb ? Colors.white : const Color(0xFFF4F4F4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(onWeb ? 12 : 14),
        side: onWeb
            ? BorderSide(color: Colors.grey.shade200)
            : BorderSide.none,
      ),
      child: Padding(
        padding: EdgeInsets.all(r.sp(18, desktop: onWeb ? 20 : 24)),
        child: WebLayout.formScope(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'أرسل لنا رسالة',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: r.sp(15, desktop: 16),
                  color: AppColors.primaryDark,
                ),
              ),
              SizedBox(height: r.sp(12, desktop: 14)),
              ResponsiveTextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'الاسم',
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              SizedBox(height: r.sp(10, desktop: 12)),
              ResponsiveTextField(
                controller: _contactCtrl,
                decoration: const InputDecoration(
                  labelText: 'البريد الالكتروني أو رقم الهاتف',
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              SizedBox(height: r.sp(10, desktop: 12)),
              ResponsiveTextField(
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
              WebLayout.formAction(
                context,
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDarker,
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('إرسال'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final contactInfo = widget.about.address.isNotEmpty ||
            widget.about.phone.isNotEmpty ||
            widget.about.email.isNotEmpty
        ? Container(
            padding: EdgeInsets.all(r.sp(14, desktop: 16)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.about.address.isNotEmpty)
                  _contactInfoRow(
                    Icons.location_on_outlined,
                    widget.about.address,
                  ),
                if (widget.about.phone.isNotEmpty)
                  _contactInfoRow(
                    Icons.phone_outlined,
                    widget.about.phone,
                  ),
                if (widget.about.email.isNotEmpty)
                  _contactInfoRow(
                    Icons.email_outlined,
                    widget.about.email,
                  ),
              ],
            ),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardFoldableSection(
          title: 'تواصل معنا',
          icon: Icons.contact_mail_outlined,
          initiallyExpanded: false,
          trailing: widget.isAdmin && widget.onEditContact != null
              ? IconButton(
                  tooltip: 'تعديل بيانات التواصل',
                  onPressed: widget.onEditContact,
                  icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                )
              : null,
          child: onWeb && contactInfo != null && r.isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: contactInfo),
                    const SizedBox(width: 24),
                    Expanded(child: formCard),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (contactInfo != null) ...[
                      contactInfo,
                      SizedBox(height: r.sp(12, desktop: 16)),
                    ],
                    if (onWeb)
                      Align(
                        alignment: Alignment.centerRight,
                        child: formCard,
                      )
                    else
                      formCard,
                  ],
                ),
        ),
      ],
    );
  }

  Widget _contactInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.grey.shade800, height: 1.45),
            ),
          ),
        ],
      ),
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
      child: _footerColumn(r),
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
        _footerLine(Icons.location_on_outlined, about.address),
        _footerLine(Icons.phone_outlined, about.phone),
        _footerLine(Icons.email_outlined, about.email),
        SizedBox(height: r.sp(8, desktop: 10)),
        Row(
          children: [
            _socialButton(const Icon(Icons.facebook, color: Colors.white, size: 18),
                () => _openUrl(_facebook)),
            const SizedBox(width: 8),
            _socialButton(const _InstagramIcon(color: Colors.white, size: 18),
                () => _openUrl(_instagram)),
          ],
        ),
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

  Widget _socialButton(Widget icon, VoidCallback onTap) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: icon,
        ),
      ),
    );
  }
}

/// Instagram brand-style outline icon.
class _InstagramIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _InstagramIcon({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _InstagramIconPainter(color),
    );
  }
}

class _InstagramIconPainter extends CustomPainter {
  final Color color;

  _InstagramIconPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * 0.09;

    final cornerRadius = side * 0.22;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          stroke.strokeWidth / 2,
          stroke.strokeWidth / 2,
          side - stroke.strokeWidth,
          side - stroke.strokeWidth,
        ),
        Radius.circular(cornerRadius),
      ),
      stroke,
    );

    canvas.drawCircle(Offset(side / 2, side / 2), side * 0.22, stroke);

    final dot = Paint()..color = color;
    canvas.drawCircle(
      Offset(side * 0.73, side * 0.27),
      side * 0.055,
      dot,
    );
  }

  @override
  bool shouldRepaint(covariant _InstagramIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
