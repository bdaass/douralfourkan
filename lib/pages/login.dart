
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import '../app_theme.dart';
import '../common_functions.dart';
import '../firebase_auth_session.dart';
import '../firebase_lookup.dart';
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

  Future<bool> _establishAuthSession({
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
    return result.success;
  }
  
  // check admin credentials

  Future<void> checkAdminCredentials(String username, String password) async {
  try {
    // Fetch admin data from Firestore
    final querySnapshot = await firestore.FirebaseFirestore.instance
        .collection('admin')
        .where('name', isEqualTo: username)
        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      // Get the first document if exists
      final adminDoc = querySnapshot.docs.first;
      String storedPassword = adminDoc['password'];  // Access 'password' field

      if (storedPassword == password) {
        final authed = await _establishAuthSession(
          role: 'admin',
          username: username,
          password: password,
          branch: 'NaN',
        );
        if (!authed) return;

        saveAccountCredentials(username, password, "admin", "NaN");
        globalcurrentusertype = 'admin';
        globalcurrentusername = username;
        showToast('تم تسجيل الدخول بنجاح');
        setState(() {
          errorText = '';
          _isLoading = false;
        });
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const DashboardPage()),
          (route) => false,
        );
      } else {
        // If password is incorrect
        setState(() {
          errorText = 'كلمة المرور غير صحيحة';
          _isLoading = false; // Show loading spinner

        });
      }
    } else {
      // If no admin found with the given username
      setState(() {
        errorText = 'اسم المستخدم غير موجود';
        _isLoading = false; // Show loading spinner

      });
    }
  } catch (e) {
    showToast('Error fetching admin data: $e');
    setState(() {
      errorText = 'حدث خطأ في الاتصال بالخادم';
      _isLoading = false; // Show loading spinner

    });
  }
}
  Future<void> checkDirectorCredentials(String username, String password) async {
  try {
    // Fetch admin data from Firestore
    final querySnapshot = await firestore.FirebaseFirestore.instance
        .collection('directors')
        .where('name', isEqualTo: username)
        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      // Get the first document if exists
      final adminDoc = querySnapshot.docs.first;
      String storedPassword = adminDoc['password'];  // Access 'password' field

      if (storedPassword == password) {
        final authed = await _establishAuthSession(
          role: 'director',
          username: username,
          password: password,
          branch: 'NaN',
        );
        if (!authed) return;

        saveAccountCredentials(username, password, "director", "NaN");
        globalcurrentusertype = 'director';
        globalcurrentusername = username;
        showToast('تم تسجيل الدخول بنجاح');
        setState(() {
          errorText = ''; // Clear error message if login is successful
          // Navigate to the Director Page
                    _isLoading = false;

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DirectorPage(directorName: username), // Pass the username here
            ),
          );
        });
      } else {
        // If password is incorrect
        setState(() {
          errorText = 'كلمة المرور غير صحيحة';
                    _isLoading = false; // Show loading spinner

        });
      }
    } else {
      // If no admin found with the given username
      setState(() {
        errorText = 'اسم المستخدم غير موجود';
                  _isLoading = false; // Show loading spinner

      });
    }
  } catch (e) {
    showToast('Error fetching director data: $e');
    setState(() {
      errorText = 'حدث خطأ في الاتصال بالخادم';
                _isLoading = false; // Show loading spinner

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
    final result = await verifyStudentLogin(
      branch: branch,
      username: username,
      password: password,
    );

    if (!context.mounted) return;

    if (!result.success) {
      setState(() {
        errorText = result.errorMessage ?? 'حدث خطأ';
        _isLoading = false;
      });
      return;
    }

    await saveAccountCredentials(
      username,
      password,
      'student',
      branch,
      section: result.section,
      docId: result.docId,
    );

    final authed = await _establishAuthSession(
      role: 'student',
      username: username,
      password: password,
      branch: branch,
      section: result.section,
    );
    if (!authed) return;

    setState(() {
      errorText = '';
      _isLoading = false;
    });

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StudentPage(
            studentName: username,
            branch: branch,
            initialSection: result.section,
          ),
        ),
      );
    }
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
    final result = await verifyTeacherLogin(
      branch: branch,
      username: username,
      password: password,
    );

    if (!context.mounted) return;

    if (!result.success) {
      setState(() {
        errorText = result.errorMessage ?? 'حدث خطأ';
        _isLoading = false;
      });
      return;
    }

    await saveAccountCredentials(
      username,
      password,
      'teacher',
      branch,
      section: result.section,
    );

    final authed = await _establishAuthSession(
      role: 'teacher',
      username: username,
      password: password,
      branch: branch,
      section: result.section,
    );
    if (!authed) return;

    setState(() {
      errorText = '';
      _isLoading = false;
    });

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TeacherPage(
            teacherName: username,
            branch: branch,
            initialSection: result.section,
          ),
        ),
      );
    }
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
      final querySnapshot = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('supervisors')
          .where('name', isEqualTo: username)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        // Fetch the first matching student document
        final teacherDoc = querySnapshot.docs.first;
        final teacherData = teacherDoc.data();

        // Retrieve the student's name and password
        final String? fireName = teacherData['name'];
        final String? firePassword = teacherData['password'];

        if (fireName == username) {
          if (firePassword == password) {
            final authed = await _establishAuthSession(
              role: 'supervisor',
              username: username,
              password: password,
              branch: branch,
            );
            if (!authed) return;

            saveAccountCredentials(username, password, "supervisor", branch);

            setState(() {
              errorText = '';//Clear any previous error messages
                        _isLoading = false; // Show loading spinner

            });



            // Navigate to TeacherPage

            if (context.mounted) {              
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SupervisorPage(
                    supervisorName: username,
                    branch: branch,
                  ),
                ),
              );
              
            }
            return; // Exit the function after successful login
          } else {
            setState(() {
              errorText = 'كلمة المرور غير صحيحة';
                        _isLoading = false; // Show loading spinner

            });
            return;
          }
        }
      }

      setState(() {
        errorText = 'اسم المشرف غير موجود';
        _isLoading = false;
      });
  } catch (error) {
    // Handle errors
    if (context.mounted) {
      setState(() {
        errorText = 'حدث خطأ في الاتصال بالخادم';
                  _isLoading = false; // Show loading spinner

      });
    }
  }
}

  Future<void> _autoLogin() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? savedUsername = prefs.getString('username')?.trim();
    final String? savedPassword = prefs.getString('password')?.trim();
    final String? savedBranch = prefs.getString('userBranch');
    final String? userType = prefs.getString('userType');

    final String? savedSection = prefs.getString('userSection');

    if (savedUsername == null ||
        savedPassword == null ||
        savedBranch == null ||
        userType == null) {
      return;
    }

    final result = await FirebaseAuthSession.signIn(
      role: userType,
      username: savedUsername,
      password: savedPassword,
      branch: savedBranch,
      section: savedSection,
    );
    if (!result.success) {
      await removeAccountCredentials();
      return;
    }

    if (!mounted) return;

    if (userType == 'student') {
      showToast('تسجيل الدخول تلقائياً...');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StudentPage(
            studentName: savedUsername,
            branch: savedBranch,
            initialSection: savedSection,
          ),
        ),
      );
    } else if (userType == 'admin') {
      showToast('تسجيل الدخول تلقائياً...');
      globalcurrentusertype = 'admin';
      globalcurrentusername = savedUsername;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const DashboardPage(),
        ),
        (route) => false,
      );
    } else if (userType == 'teacher') {
      showToast('تسجيل الدخول تلقائياً...');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TeacherPage(
            teacherName: savedUsername,
            branch: savedBranch,
            initialSection: savedSection,
          ),
        ),
      );
    } else if (userType == 'supervisor') {
      showToast('تسجيل الدخول تلقائياً...');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SupervisorPage(
            supervisorName: savedUsername,
            branch: savedBranch,
          ),
        ),
      );
    } else if (userType == 'director') {
      showToast('تسجيل الدخول تلقائياً...');
      globalcurrentusertype = 'director';
      globalcurrentusername = savedUsername;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DirectorPage(
            directorName: savedUsername,
          ),
        ),
      );
    }
  }
}
