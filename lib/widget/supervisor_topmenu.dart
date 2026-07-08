import 'package:flutter/material.dart';

import '../widget/web_layout.dart';

class CustomToolbar extends StatelessWidget {
  final String supervisorName;
  final String usertype;
  final Function(String) modifyPassword;
  final Function(String) logout;
  final bool showBackArrow; // Boolean to control the display of the back arrow
  final bool showMenu; // Boolean to control the display of the menu
  final VoidCallback? onBackPressed; // Optional callback for back button

  const CustomToolbar({
    Key? key,
    required this.supervisorName,
    required this.usertype,
    required this.modifyPassword,
    required this.logout,
    this.showBackArrow = false, // Default to false if not provided
    this.showMenu = true, // Default to true if not provided
    this.onBackPressed, // Optional back button action
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final roleLabel = usertype == 'supervisor' ? 'مشرف' : 'مدير';

    if (WebLayout.isWebsite(context)) {
      return WebRoleBar(
        roleLabel: roleLabel,
        subtitle: supervisorName,
        showBack: showBackArrow,
        onBack: onBackPressed,
        onLogout: () => logout(supervisorName),
        onModifyPassword: () => modifyPassword(supervisorName),
      );
    }

    return ColoredBox(
      color: const Color(0xFF00796B),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                if (showBackArrow && onBackPressed != null)
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: onBackPressed,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  )
                else
                  const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    roleLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (showMenu)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.menu, color: Colors.white, size: 25),
                    padding: EdgeInsets.zero,
                    onSelected: (value) {
                      if (value == 'modify_password') {
                        modifyPassword(supervisorName);
                      } else if (value == 'logout') {
                        logout(supervisorName);
                      }
                    },
                    itemBuilder: (BuildContext context) {
                      return [
                        const PopupMenuItem<String>(
                          value: 'modify_password',
                          child: Row(
                            children: [
                              Icon(Icons.lock),
                              SizedBox(width: 8),
                              Text('تعديل كلمة المرور'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'logout',
                          child: Row(
                            children: [
                              Icon(Icons.exit_to_app),
                              SizedBox(width: 8),
                              Text('تسجيل الخروج'),
                            ],
                          ),
                        ),
                      ];
                    },
                  )
                else
                  const SizedBox(width: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
