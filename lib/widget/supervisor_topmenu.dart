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

    return Container(
      height: 90,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF00796B), // Teal color

      ),
      child: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Show the back button only if showBackArrow is true
                if (showBackArrow && onBackPressed != null)
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: onBackPressed,
                  ),
                // Show the menu only if showMenu is true
                if (showMenu)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.menu, color: Colors.white, size: 25),
                    onSelected: (value) {
                      if (value == 'modify_password') {
                        modifyPassword(supervisorName);
                      } else if (value == 'logout') {
                        logout(supervisorName);
                      }
                    },
                    itemBuilder: (BuildContext context) {
                      return [
                        PopupMenuItem<String>(
                          value: 'modify_password',
                          child: Row(
                            children: const [
                              Icon(Icons.lock),
                              SizedBox(width: 8),
                              Text('تعديل كلمة المرور'),
                            ],
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'logout',
                          child: Row(
                            children: const [
                              Icon(Icons.exit_to_app),
                              SizedBox(width: 8),
                              Text('تسجيل الخروج'),
                            ],
                          ),
                        ),
                      ];
                    },
                  ),
                Text(
                    (usertype == "supervisor") ? "مشرف" : "مدير", // Corrected "director" to "مدير"
                     style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 50), // Horizontal spacing for balance
              ],
            ),
          ],
        ),
      ),
    );
  }
}
