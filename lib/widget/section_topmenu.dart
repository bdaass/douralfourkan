import 'package:flutter/material.dart';

import 'web_layout.dart';

class SectionTopMenu extends StatelessWidget {
  final String usertype;
  final String teacherName;
  final String section;
  final Function(BuildContext, String, String) modifyPassword;
  final Function(String) logout;
  final String teacherID;
  final bool showBackArrow; // Optional parameter to show or hide the back arrow
  final bool showMenu; // Optional parameter to show or hide the menu button

  const SectionTopMenu({
    Key? key,
    required this.usertype,
    required this.teacherName,
    required this.section,
    required this.modifyPassword,
    required this.logout,
    required this.teacherID,
    this.showBackArrow = false, // Default is false, no back arrow
    this.showMenu = true, // Default is true, show the menu button
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (WebLayout.isWebsite(context)) {
      return WebRoleBar(
        roleLabel: usertype,
        subtitle: '$teacherName · $section',
        showBack: showBackArrow,
        onBack: showBackArrow ? () => Navigator.pop(context) : null,
        onLogout: () => logout(teacherID),
        onModifyPassword: () => modifyPassword(context, teacherName, section),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      color: Colors.teal, // Same color scheme as before
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                // Show menu button for teacher actions if showMenu is true
                if (showMenu)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.menu, color: Colors.white, size: 25),
                    onSelected: (value) {
                      if (value == 'modify_password') {
                        modifyPassword(context, teacherName, section);
                      } else if (value == 'logout') {
                        logout(teacherID);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'modify_password',
                        child: ListTile(
                          leading: Icon(Icons.lock),
                          title: Text('تعديل كلمة المرور'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'logout',
                        child: ListTile(
                          leading: Icon(Icons.exit_to_app),
                          title: Text('تسجيل الخروج'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            // Display usertype in the center
            Text(
              usertype,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            // Show back arrow if needed
            if (showBackArrow)
              IconButton(
                icon: const Icon(Icons.arrow_forward, color: Colors.white),
                onPressed: () {
                  Navigator.pop(context); // Navigate back when back button is pressed
                },
              ),
            // Add a placeholder to balance layout when showBackArrow is false
            if (!showBackArrow) const SizedBox(width: 50), // Placeholder to balance layout
          ],
        ),
      ),
    );
  }
}
