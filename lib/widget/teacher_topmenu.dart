import 'package:flutter/material.dart';
import 'package:flutterdour/static_classes.dart';
import '../pages/messages_page.dart';
import '../widget/web_layout.dart';

class TopMenuTeacher extends StatelessWidget {
  final String usertype;
  final String teacherName;
  final String section;
  final Function(BuildContext, String, String) modifyPassword;
  final Function(String) logout;
  final String teacherID;
  final bool showBackArrow;
  final bool showMenu;

  const TopMenuTeacher({
    Key? key,
    required this.usertype,
    required this.teacherName,
    required this.section,
    required this.modifyPassword,
    required this.logout,
    required this.teacherID,
    this.showBackArrow = false,
    this.showMenu = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (WebLayout.isWebsite(context)) {
      return WebRoleBar(
        roleLabel: usertype,
        subtitle: section.isNotEmpty ? '$teacherName · $section' : teacherName,
        showBack: showBackArrow,
        onBack: showBackArrow ? () => Navigator.pop(context) : null,
        onLogout: () => logout(teacherID),
        onModifyPassword: () => modifyPassword(context, teacherName, section),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: kToolbarHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                   // Left side - Menu button (appears on right in RTL)
                if (showMenu) _buildMenuButton(context, theme),
                // Right side - Back button or spacer (appears on left in RTL)
                if (showBackArrow)
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back,
                      color: theme.colorScheme.onPrimary,
                      size: 28,
                    ),
                    onPressed: () => Navigator.pop(context),
                  )
                else if (!showMenu)
                  const SizedBox(width: 48),

                // Center - User type
                Text(
                  usertype,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 50),


             
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context, ThemeData theme) {
    return IconButton(
      icon: Icon(
        Icons.menu,
        color: theme.colorScheme.onPrimary,
        size: 28,
      ),
      onPressed: () => _showMenuDialog(context, theme),
    );
  }

  void _showMenuDialog(BuildContext context, ThemeData theme) {
    showGeneralDialog(
      context: context,
      barrierLabel: "Menu",
      barrierDismissible: true,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (context, animation, _, __) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutQuart,
          )),
          child: _buildMenuContent(context, theme),
        );
      },
    );
  }

  Widget _buildMenuContent(BuildContext context, ThemeData theme) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Align(
        alignment: Alignment.centerRight,
        child: Material(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            bottomLeft: Radius.circular(20),
          ),
          elevation: 8,
          color: theme.colorScheme.surface,
          child: Container(
            width: MediaQuery.of(context).size.width * 0.85,
            height: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildUserProfile(theme),
                const SizedBox(height: 24),
                _buildMenuItems(context, theme),
                const Spacer(),
                _buildFooter(theme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserProfile(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: theme.colorScheme.primary.withOpacity(0.2),
          child: Icon(
            Icons.person,
            size: 40,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          teacherName,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        _buildInfoRow('نوع المستخدم:', "أستاذ", theme),
        _buildInfoRow('الحلقة:', section, theme),
        _buildInfoRow('الفرع:', globalcurrentuserbranch, theme),
        const SizedBox(height: 16),
        Divider(color: theme.dividerColor.withOpacity(0.2)),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItems(BuildContext context, ThemeData theme) {
    return Column(
      children: [
        _buildMenuItem(
          context,
          icon: Icons.mail_outline,
          label: 'الرسائل',
          onTap: () {
            Navigator.pop(context);
            openMessagesPage(
              context,
              userRole: 'teacher',
              userName: teacherName,
              branch: globalcurrentuserbranch,
              section: section,
            );
          },
          theme: theme,
        ),
        const SizedBox(height: 12),
        _buildMenuItem(
          context,
          icon: Icons.lock,
          label: 'تعديل كلمة المرور',
          onTap: () {
            Navigator.pop(context);
            modifyPassword(context, teacherName, section);
          },
          theme: theme,
        ),
        const SizedBox(height: 12),
        _buildMenuItem(
          context,
          icon: Icons.exit_to_app,
          label: 'تسجيل الخروج',
          onTap: () {
            Navigator.pop(context);
            logout(teacherID);
          },
          theme: theme,
        ),
      ],
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        icon,
        color: theme.colorScheme.primary,
      ),
      title: Text(
        label,
        textDirection: TextDirection.rtl,
        style: theme.textTheme.bodyLarge,
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      tileColor: theme.colorScheme.primary.withOpacity(0.05),
    );
  }
Widget _buildFooter(ThemeData theme) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/logointaige.png', // Replace with your logo's asset path
          width: 90, // Adjust size as needed
          height: 90,
        ),
        SizedBox(height: 8), // Spacing between logo and text
        Text(
          "Intaige Academy 2025 © ",
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
      ],
    ),
  );
}

}