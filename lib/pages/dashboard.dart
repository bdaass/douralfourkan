import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../static_classes.dart';
import '../web.dart';
import 'login.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static const _roleEntries = [
    _RoleEntry(label: 'طالب', icon: Icons.school, color: Color(0xFF00897B)),
    _RoleEntry(label: 'أستاذ', icon: Icons.menu_book, color: Color(0xFF00796B)),
    _RoleEntry(label: 'مشرف', icon: Icons.groups, color: Color(0xFF00695C)),
    _RoleEntry(label: 'مدير', icon: Icons.apartment, color: Color(0xFF004D40)),
    _RoleEntry(label: 'مسؤول بيانات', icon: Icons.storage, color: Color(0xFF26A69A)),
  ];

  void _openLogin(BuildContext context, {String? userType}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LoginLayout(initialUserType: userType),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    globalcurrentusertype = '';
    globalcurrentuserbranch = '';
    globalcurrentusername = '';

    return ResponsiveScaffold(
      body: WillPopScope(
        onWillPop: () async {
          SystemNavigator.pop();
          return false;
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  Center(
                    child: Image.asset(
                      'assets/logo.png',
                      height: 90,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'دور الفرقان للحفظ والتلاوة',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004D40),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'متابعة الحفظ والواجبات والحضور',
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey.shade700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () => _openLogin(context),
                    icon: const Icon(Icons.login, color: Colors.white),
                    label: const Text(
                      'تسجيل الدخول',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF009688),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'أو اختر نوع الحساب',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: _roleEntries.map((role) {
                      return SizedBox(
                        width: 100,
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          elevation: 1,
                          child: InkWell(
                            onTap: () => _openLogin(context, userType: role.label),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: role.color.withOpacity(0.3),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(role.icon, color: role.color, size: 28),
                                  const SizedBox(height: 8),
                                  Text(
                                    role.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: role.color,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleEntry {
  final String label;
  final IconData icon;
  final Color color;

  const _RoleEntry({
    required this.label,
    required this.icon,
    required this.color,
  });
}
