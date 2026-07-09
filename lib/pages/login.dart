
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../app_session_service.dart';
import '../app_theme.dart';
import '../common_functions.dart';
import '../firebase_auth_session.dart';
import '../responsive_layout.dart';
import '../static_classes.dart';
import '../web.dart';
import '../widget/login_page_layout.dart';
import 'dashboard.dart';
import 'student_main.dart';
import 'teacher_main.dart';
import 'supervisor_main.dart';
import 'director_main.dart';

class LoginLayout extends StatefulWidget {
  final String? initialUserType;

  const LoginLayout({super.key, this.initialUserType});

  @override
  _LoginLayoutState createState() => _LoginLayoutState();
}

class _LoginLayoutState extends State<LoginLayout> {
  List<String> branchesList = [];
  String? selectedBranch;
  String? selectedUserType;
  TextEditingController usernameController = TextEditingController();
  TextEditingController passwordController = TextEditingController();
  String errorText = '';
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  bool _loadingBranches = true;
  StreamSubscription<List<String>>? _branchesSubscription;

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "";
    globalcurrentuserbranch = "";
    globalcurrentusername = "";
    selectedUserType = widget.initialUserType;
    _branchesSubscription = watchBranches().listen(
      (fetchedBranches) {
        if (!mounted) return;
        setState(() {
          branchesList = fetchedBranches;
          _loadingBranches = false;
          if (_needsBranch &&
              selectedBranch != null &&
              !branchesList.contains(selectedBranch)) {
            selectedBranch =
                branchesList.isNotEmpty ? branchesList.first : null;
          }
        });
      },
      onError: (error) {
        debugPrint('Error fetching branches: $error');
        if (mounted) setState(() => _loadingBranches = false);
      },
    );
    _autoLogin();
  }

  @override
  void dispose() {
    _branchesSubscription?.cancel();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }
  
  static const _userTypes = [
    'طالب',
    'أستاذ',
    'مشرف',
    'مدير',
    'مسؤول بيانات',
  ];

  bool get _needsBranch =>
      selectedUserType != null &&
      selectedUserType != 'مسؤول بيانات' &&
      selectedUserType != 'مدير';

  void _goHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DashboardPage()),
      (route) => false,
    );
  }

  IconData _userTypeIcon(String type) {
    switch (type) {
      case 'طالب':
        return Icons.school_outlined;
      case 'أستاذ':
        return Icons.menu_book_outlined;
      case 'مشرف':
        return Icons.supervisor_account_outlined;
      case 'مدير':
        return Icons.business_center_outlined;
      case 'مسؤول بيانات':
        return Icons.admin_panel_settings_outlined;
      default:
        return Icons.person_outline;
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.primary),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _buildFormCard() {
    return LoginFormCard(
      selectedUserType: selectedUserType,
      userTypes: _userTypes,
      userTypeIcon: _userTypeIcon,
      onUserTypeSelected: (type) {
        setState(() {
          selectedUserType = type;
          errorText = '';
        });
      },
      needsBranch: _needsBranch,
      loadingBranches: _loadingBranches,
      branchesList: branchesList,
      selectedBranch: selectedBranch,
      onBranchChanged: (value) {
        setState(() {
          selectedBranch = value;
          errorText = '';
        });
      },
      usernameController: usernameController,
      passwordController: passwordController,
      isPasswordVisible: _isPasswordVisible,
      onTogglePassword: () {
        setState(() => _isPasswordVisible = !_isPasswordVisible);
      },
      errorText: errorText,
      isLoading: _isLoading,
      onSubmit: validateInputs,
      fieldDecoration: _fieldDecoration,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final formCard = _buildFormCard();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _goHome();
        },
        child: Stack(
          children: [
            ResponsiveScaffold(
              constrainWidth: false,
              body: Scaffold(
                resizeToAvoidBottomInset: true,
                body: r.isWebsite
                    ? LoginDesktopLayout(onHome: _goHome, formCard: formCard)
                    : LoginMobileLayout(onHome: _goHome, formCard: formCard),
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.45),
                child: const Center(
                  child: Card(
                    elevation: 8,
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: AppColors.primary),
                          SizedBox(height: 16),
                          Text(
                            'جاري تسجيل الدخول...',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void validateInputs() async {
    final username = usernameController.text.trim();
    final password = passwordController.text.trim();

    setState(() {
    if ((selectedUserType != 'مسؤول بيانات' && selectedUserType != 'مدير') && selectedBranch == null) {
      errorText = 'يرجى اختيار الفرع';
    } else if (selectedUserType == null) {
      errorText = 'يرجى اختيار نوع المستخدم';
    } else if (username.isEmpty || password.isEmpty) {
      errorText = 'يرجى إدخال اسم المستخدم وكلمة المرور';
    } else {
      errorText = '';
          _isLoading = true; // Show loading spinner


      // Perform credential checks based on the selected user type
      if (selectedUserType == 'مسؤول بيانات') {
        checkAdminCredentials(username, password);
      } 
      else  if (selectedUserType == 'مدير') {
        checkDirectorCredentials(username, password);
      } 
      else if (selectedUserType == 'طالب') {
          checkStudentsCredentials(
            username,
            password,
            selectedBranch.toString(),
            context,
          );
        }
      else if (selectedUserType == 'أستاذ') {
        
          checkTeachersCredentials(
            username,
            password,
            selectedBranch.toString(),
            context,
          );
          
        }
      else if (selectedUserType == 'مشرف') {
          checkSupervisorsCredentials(
            username,
            password,
            selectedBranch.toString(),
            context,
          );
        }
        
    }
   });
  }

  Future<FirebaseAuthSessionResult> _establishAuthSession({
    required String role,
    required String username,
    required String password,
    required String branch,
    String? section,
  }) async {
    final result = await FirebaseAuthSession.signIn(
      role: role,
      username: username,
      password: password,
      branch: branch,
      section: section,
    );
    if (!result.success && mounted) {
      showToast(result.errorMessage ?? 'تعذر تأمين جلسة الدخول — تحقق من الاتصال');
      setState(() {
        _isLoading = false;
        errorText = result.errorMessage ?? 'تعذر تأمين جلسة الدخول';
      });
    }
    return result;
  }

  Future<void> _finishLogin({
    required String role,
    required String username,
    required String password,
    required String branch,
    required FirebaseAuthSessionResult auth,
    required Widget home,
    String? section,
  }) async {
    final resolvedBranch = auth.branch?.isNotEmpty == true ? auth.branch! : branch;
    final resolvedSection = auth.section?.isNotEmpty == true
        ? auth.section
        : section;

    await saveAccountCredentials(
      username,
      password,
      role,
      resolvedBranch,
      section: resolvedSection,
      docId: auth.docId,
    );

    globalcurrentusertype = role;
    globalcurrentusername = username;
    globalcurrentuserbranch = resolvedBranch;

    if (!mounted) return;
    setState(() {
      errorText = '';
      _isLoading = false;
    });
    showToast('تم تسجيل الدخول بنجاح');

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => home),
    );
  }

  Future<void> _loginWithRole({
    required String role,
    required String username,
    required String password,
    required String branch,
    required Widget Function(String section) homeBuilder,
  }) async {
    final auth = await _establishAuthSession(
      role: role,
      username: username,
      password: password,
      branch: branch,
    );
    if (!auth.success) return;

    final section = auth.section?.isNotEmpty == true ? auth.section! : '';
    await _finishLogin(
      role: role,
      username: username,
      password: password,
      branch: branch,
      auth: auth,
      section: section.isNotEmpty ? section : null,
      home: homeBuilder(section),
    );
  }
  
  // check admin credentials

  Future<void> checkAdminCredentials(String username, String password) async {
    try {
      final auth = await _establishAuthSession(
        role: 'admin',
        username: username,
        password: password,
        branch: 'NaN',
      );
      if (!auth.success) return;

      if (!mounted) return;
      await saveAccountCredentials(username, password, 'admin', 'NaN');
      globalcurrentusertype = 'admin';
      globalcurrentusername = username;
      showToast('تم تسجيل الدخول بنجاح');
      setState(() {
        errorText = '';
        _isLoading = false;
      });
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const DashboardPage()),
        (route) => false,
      );
    } catch (e) {
      showToast('Error fetching admin data: $e');
      setState(() {
        errorText = 'حدث خطأ في الاتصال بالخادم';
        _isLoading = false;
      });
    }
  }

  Future<void> checkDirectorCredentials(String username, String password) async {
    try {
      final auth = await _establishAuthSession(
        role: 'director',
        username: username,
        password: password,
        branch: 'NaN',
      );
      if (!auth.success) return;

      await _finishLogin(
        role: 'director',
        username: username,
        password: password,
        branch: 'NaN',
        auth: auth,
        home: DirectorPage(directorName: username),
      );
    } catch (e) {
      showToast('Error fetching director data: $e');
      setState(() {
        errorText = 'حدث خطأ في الاتصال بالخادم';
        _isLoading = false;
      });
    }
  }

  void checkStudentsCredentials(
    String username,
    String password,
    String branch,
    BuildContext context,
  ) async {
    try {
      await _loginWithRole(
        role: 'student',
        username: username,
        password: password,
        branch: branch,
        homeBuilder: (section) => StudentPage(
          studentName: username,
          branch: branch,
          initialSection: section.isNotEmpty ? section : null,
        ),
      );
    } catch (error) {
      if (context.mounted) {
        setState(() {
          errorText = 'حدث خطأ في الاتصال بالخادم';
          _isLoading = false;
        });
      }
    }
  }

  void checkTeachersCredentials(
    String username,
    String password,
    String branch,
    BuildContext context,
  ) async {
    try {
      await _loginWithRole(
        role: 'teacher',
        username: username,
        password: password,
        branch: branch,
        homeBuilder: (section) => TeacherPage(
          teacherName: username,
          branch: branch,
          initialSection: section.isNotEmpty ? section : null,
        ),
      );
    } catch (error) {
      if (context.mounted) {
        setState(() {
          errorText = 'حدث خطأ في الاتصال بالخادم';
          _isLoading = false;
        });
      }
    }
  }

  void checkSupervisorsCredentials(
    String username,
    String password,
    String branch,
    BuildContext context,
  ) async {
    try {
      final auth = await _establishAuthSession(
        role: 'supervisor',
        username: username,
        password: password,
        branch: branch,
      );
      if (!auth.success) return;

      await _finishLogin(
        role: 'supervisor',
        username: username,
        password: password,
        branch: branch,
        auth: auth,
        home: SupervisorPage(
          supervisorName: username,
          branch: branch,
        ),
      );
    } catch (error) {
      if (context.mounted) {
        setState(() {
          errorText = 'حدث خطأ في الاتصال بالخادم';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _autoLogin() async {
    final restored = await AppSessionService.restoreSession();
    if (!restored || !mounted) return;

    final session = AppSessionService.activeSession;
    if (session == null) return;

    showToast('تسجيل الدخول تلقائياً...');

    if (session.isAdmin) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const DashboardPage()),
        (route) => false,
      );
      return;
    }

    await AppSessionService.openRoleHome(context, replace: true);
  }
}
