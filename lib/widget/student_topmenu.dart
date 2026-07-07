import 'package:flutter/material.dart';
import 'package:flutterdour/static_classes.dart';
import '../app_theme.dart';
import '../pages/messages_page.dart';
import '../widget/web_layout.dart';

class TopMenu extends StatelessWidget {
  final String usertype;
  final String studentName;
  final String teacherName;
  final String branch;
  final String section;
  final Function(BuildContext, String, String) modifyPassword;
  final Function(String) logout;
  final String studentID;
  final bool showBackArrow;
  final bool showMenu;
  final VoidCallback? onBack;

  const TopMenu({
    Key? key,
    required this.usertype,
    required this.studentName,
    required this.teacherName,
    required this.branch,
    required this.section,
    required this.modifyPassword,
    required this.logout,
    required this.studentID,
    this.showBackArrow = false,
    this.showMenu = true,
    this.onBack,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isStudent = usertype == "طالب";
    final displayName = isStudent ? studentName : teacherName;

    if (WebLayout.isWebsite(context)) {
      return WebRoleBar(
        roleLabel: usertype,
        subtitle: displayName.isNotEmpty ? displayName : section,
        showBack: showBackArrow,
        onBack: onBack ?? (showBackArrow ? () => Navigator.pop(context) : null),
        onLogout: () => logout(studentID),
        onModifyPassword: () => modifyPassword(
          context,
          isStudent ? studentName : teacherName,
          section,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 2),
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
                 if (globalcurrentusertype == "teacher")
                                const SizedBox(width: 10),
              // Left side - Menu button
              if (showMenu) _buildMenuButton(context, theme, isStudent),

              // Center - User type
              Text(
                usertype,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),

              // Right side - Back button or spacer
              if (showBackArrow)
                _buildBackButton(context, theme, isStudent)
              else
                const SizedBox(width: 50),
           

            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context, ThemeData theme, bool isStudent) {
    return IconButton(
      icon: Icon(Icons.menu_rounded, color: Colors.white, size: 28),
      onPressed: () => _showMenuDialog(context, theme, isStudent),
    );
  }

  Widget _buildBackButton(BuildContext context, ThemeData theme, bool isStudent) {
    return IconButton(
      icon: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 28),
      onPressed: () {
        if (onBack != null) {
          onBack!();
        } else {
          _handleBackNavigation(context, isStudent);
        }
      },
    );
  }

  void _handleBackNavigation(BuildContext context, bool isStudent) {
    Navigator.pop(context);
  }

  void _showMenuDialog(BuildContext context, ThemeData theme, bool isStudent) {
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
          child: _buildMenuContent(context, theme, isStudent),
        );
      },
    );
  }

  Widget _buildMenuContent(BuildContext context, ThemeData theme, bool isStudent) {
    return Align(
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
              _buildUserProfile(theme, isStudent),
              const SizedBox(height: 24),
              _buildMenuItems(context, theme, isStudent),
              const Spacer(),
              _buildFooter(theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserProfile(ThemeData theme, bool isStudent) {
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
          isStudent ? studentName : teacherName,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        _buildInfoRow('الحلقة:', section, theme),
        if (isStudent) _buildInfoRow('الأستاذ:', teacherName, theme),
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

  Widget _buildMenuItems(BuildContext context, ThemeData theme, bool isStudent) {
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
              userRole: isStudent ? 'student' : 'teacher',
              userName: isStudent ? studentName : teacherName,
              branch: branch,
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
            modifyPassword(context, studentName, section);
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
            logout(studentID);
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
    return Material(
      color: AppColors.primary.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        title: Text(
          label,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Icon(Icons.chevron_left, color: Colors.grey.shade400),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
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