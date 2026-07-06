import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../responsive_layout.dart';
import 'responsive_form_widgets.dart';
import 'web_layout.dart';

/// Mobile login — stacked card on gradient background.
class LoginMobileLayout extends StatelessWidget {
  final VoidCallback onHome;
  final Widget formCard;

  const LoginMobileLayout({
    super.key,
    required this.onHome,
    required this.formCard,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryDarker,
            AppColors.primaryDark,
            AppColors.primary,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: r.horizontalPadding,
              vertical: 20,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: r.cardMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: _HomeButton(onPressed: onHome, compact: true),
                  ),
                  const SizedBox(height: 12),
                  _LoginBrandHeader(compact: true),
                  const SizedBox(height: 24),
                  formCard,
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Desktop / tablet login — split branding panel + form column.
class LoginDesktopLayout extends StatelessWidget {
  final VoidCallback onHome;
  final Widget formCard;

  const LoginDesktopLayout({
    super.key,
    required this.onHome,
    required this.formCard,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final isTablet = r.isTablet;

    return Row(
      children: [
        Expanded(
          flex: isTablet ? 5 : 6,
          child: _LoginBrandPanel(onHome: onHome),
        ),
        Expanded(
          flex: isTablet ? 5 : 4,
          child: Container(
            color: const Color(0xFFF0F4F8),
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: r.sp(32, desktop: 48),
                  vertical: 40,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: r.sp(440, desktop: 480),
                  ),
                  child: formCard,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginBrandPanel extends StatelessWidget {
  final VoidCallback onHome;

  const _LoginBrandPanel({required this.onHome});

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryDarker,
            AppColors.primaryDark,
            AppColors.primary,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.sp(32, desktop: 56),
            vertical: 32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: _HomeButton(onPressed: onHome, compact: false),
              ),
              const Spacer(),
              _LoginBrandHeader(compact: false),
              const SizedBox(height: 40),
              _FeatureRow(
                icon: Icons.menu_book_rounded,
                title: 'متابعة الحفظ',
                subtitle: 'تتبّع أجزاء الطلاب ومراحل الحفظ',
                r: r,
              ),
              const SizedBox(height: 16),
              _FeatureRow(
                icon: Icons.event_available_rounded,
                title: 'الحضور والواجبات',
                subtitle: 'إدارة يومية سهلة للمعلمين والطلاب',
                r: r,
              ),
              const SizedBox(height: 16),
              _FeatureRow(
                icon: Icons.mail_rounded,
                title: 'التواصل',
                subtitle: 'رسائل بين الإدارة والمعلمين والطلاب',
                r: r,
              ),
              const Spacer(flex: 2),
              Text(
                'دور الفرقان — عكار، لبنان',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: r.sp(13, desktop: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginBrandHeader extends StatelessWidget {
  final bool compact;

  const _LoginBrandHeader({required this.compact});

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(compact ? 14 : 20),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: compact ? 24 : 32,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Image.asset(
            AppAssets.logo,
            height: compact ? 72 : r.sp(96, desktop: 110),
            width: compact ? 72 : r.sp(96, desktop: 110),
            fit: BoxFit.contain,
          ),
        ),
        SizedBox(height: compact ? 20 : 28),
        Text(
          'مرحبًا بك في دور الفرقان',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: compact ? Colors.white : Colors.white,
            fontSize: compact ? 28 : r.sp(32, desktop: 38),
            fontWeight: FontWeight.bold,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'منصة متابعة حفظ وتلاوة القرآن الكريم',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: compact ? 15 : r.sp(16, desktop: 18),
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final AppResponsive r;

  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.r,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: r.sp(24, desktop: 28)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: r.sp(16, desktop: 18),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: r.sp(13, desktop: 14),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HomeButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool compact;

  const _HomeButton({required this.onPressed, required this.compact});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(
        Icons.home_rounded,
        color: compact ? Colors.white : Colors.white,
        size: compact ? 22 : 20,
      ),
      label: Text(
        'الصفحة الرئيسية',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: compact ? 15 : 14,
        ),
      ),
      style: TextButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: compact ? 0.15 : 0.12),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 16 : 18,
          vertical: compact ? 10 : 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Colors.white24),
        ),
      ),
    );
  }
}

/// Shared login form card used on mobile and desktop.
class LoginFormCard extends StatelessWidget {
  final String? selectedUserType;
  final List<String> userTypes;
  final IconData Function(String) userTypeIcon;
  final ValueChanged<String> onUserTypeSelected;
  final bool needsBranch;
  final bool loadingBranches;
  final List<String> branchesList;
  final String? selectedBranch;
  final ValueChanged<String?> onBranchChanged;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool isPasswordVisible;
  final VoidCallback onTogglePassword;
  final String errorText;
  final bool isLoading;
  final VoidCallback onSubmit;
  final InputDecoration Function({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) fieldDecoration;

  const LoginFormCard({
    super.key,
    required this.selectedUserType,
    required this.userTypes,
    required this.userTypeIcon,
    required this.onUserTypeSelected,
    required this.needsBranch,
    required this.loadingBranches,
    required this.branchesList,
    required this.selectedBranch,
    required this.onBranchChanged,
    required this.usernameController,
    required this.passwordController,
    required this.isPasswordVisible,
    required this.onTogglePassword,
    required this.errorText,
    required this.isLoading,
    required this.onSubmit,
    required this.fieldDecoration,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.sp(24, desktop: 32),
        r.sp(28, desktop: 36),
        r.sp(24, desktop: 32),
        r.sp(24, desktop: 32),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r.sp(24, desktop: 20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: r.sp(32, desktop: 40),
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'تسجيل الدخول',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: r.sp(20, desktop: 24),
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'اختر نوع المستخدم وأدخل بياناتك',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: r.sp(14, desktop: 15),
            ),
          ),
          SizedBox(height: r.sp(20, desktop: 24)),
          Text(
            'نوع المستخدم',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: r.sp(15, desktop: 16),
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 12),
          if (!r.isPhone)
            _DesktopUserTypeGrid(
              userTypes: userTypes,
              selected: selectedUserType,
              iconFor: userTypeIcon,
              onSelected: onUserTypeSelected,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: userTypes.map((type) {
                final selected = selectedUserType == type;
                return FilterChip(
                  label: Text(type),
                  avatar: Icon(
                    userTypeIcon(type),
                    size: 18,
                    color: selected ? Colors.white : AppColors.primary,
                  ),
                  selected: selected,
                  onSelected: (_) => onUserTypeSelected(type),
                  selectedColor: AppColors.primary,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: selected ? AppColors.primary : Colors.grey.shade300,
                  ),
                );
              }).toList(),
            ),
          if (needsBranch) ...[
            SizedBox(height: r.sp(20, desktop: 24)),
            loadingBranches
                ? InputDecorator(
                    decoration: fieldDecoration(
                      label: 'الفرع',
                      icon: Icons.location_city_outlined,
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('جاري تحميل الفروع...'),
                      ],
                    ),
                  )
                : ResponsiveDropdownField<String>(
                    value: selectedBranch,
                    alignEnd: false,
                    decoration: responsiveFieldDecoration(
                      context,
                      label: 'الفرع',
                      icon: Icons.location_city_outlined,
                    ),
                    items: branchesList
                        .map(
                          (branch) => DropdownMenuItem(
                            value: branch,
                            child: Text(branch),
                          ),
                        )
                        .toList(),
                    onChanged: onBranchChanged,
                  ),
          ],
          SizedBox(height: r.sp(20, desktop: 24)),
          ResponsiveTextField(
            controller: usernameController,
            textInputAction: TextInputAction.next,
            decoration: fieldDecoration(
              label: 'اسم المستخدم',
              icon: Icons.person_outline,
            ),
          ),
          SizedBox(height: r.sp(16, desktop: 18)),
          ResponsiveTextField(
            controller: passwordController,
            obscureText: !isPasswordVisible,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
            decoration: fieldDecoration(
              label: 'كلمة المرور',
              icon: Icons.lock_outline,
              suffix: IconButton(
                icon: Icon(
                  isPasswordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.primary,
                ),
                onPressed: onTogglePassword,
              ),
            ),
          ),
          if (errorText.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      errorText,
                      style: TextStyle(
                        color: Colors.red.shade800,
                        fontWeight: FontWeight.w500,
                        fontSize: r.sp(14, desktop: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: r.sp(24, desktop: 28)),
          WebLayout.formAction(
            context,
            alignment: Alignment.center,
            child: SizedBox(
              width: r.isWebsite ? null : double.infinity,
              height: r.isWebsite ? 42 : r.sp(52, desktop: 54),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(r.isWebsite ? 8 : 16),
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryDark, AppColors.primary],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: r.isWebsite ? 8 : 16,
                      offset: Offset(0, r.isWebsite ? 3 : 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: isLoading ? null : onSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.isWebsite ? 8 : 16),
                    ),
                  ),
                  child: Text(
                    'تسجيل الدخول',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: r.isWebsite ? 15 : r.sp(17, desktop: 18),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopUserTypeGrid extends StatelessWidget {
  final List<String> userTypes;
  final String? selected;
  final IconData Function(String) iconFor;
  final ValueChanged<String> onSelected;

  const _DesktopUserTypeGrid({
    required this.userTypes,
    required this.selected,
    required this.iconFor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: context.responsive.isWebsite ? 3.2 : 2.6,
      children: userTypes.map((type) {
        final isSelected = selected == type;
        return Material(
          color: isSelected
              ? AppColors.primary
              : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => onSelected(type),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppColors.primary : Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    iconFor(type),
                    color: isSelected ? Colors.white : AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      type,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: isSelected ? Colors.white : AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
