
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import '../app_theme.dart';
import '../common_functions.dart';
import '../firebase_lookup.dart';
import '../static_classes.dart';
import '../web.dart';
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

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "";
    globalcurrentuserbranch = "";
    globalcurrentusername = "";
    selectedUserType = widget.initialUserType;
    fetchBranchesData().then((fetchedBranches) {
      if (!mounted) return;
      setState(() {
        branchesList = fetchedBranches;
        _loadingBranches = false;
      });
    }).catchError((error) {
      debugPrint('Error fetching branches: $error');
      if (mounted) setState(() => _loadingBranches = false);
    });
    _autoLogin();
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

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width > 600;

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
              body: Scaffold(
                resizeToAvoidBottomInset: true,
                body: Container(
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
                          horizontal: isWide ? 32 : 20,
                          vertical: 16,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: _goHome,
                                  icon: const Icon(
                                    Icons.home_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                  label: const Text(
                                    'الصفحة الرئيسية',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  style: TextButton.styleFrom(
                                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                      side: const BorderSide(color: Colors.white24),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.15),
                                        blurRadius: 24,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Image.asset(
                                    AppAssets.logo,
                                    height: 72,
                                    width: 72,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'مرحبًا بك',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'سجّل دخولك لمتابعة الحفظ والتلاوة',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 15,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 28),
                              Container(
                                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.12),
                                      blurRadius: 32,
                                      offset: const Offset(0, 12),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'نوع المستخدم',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: _userTypes.map((type) {
                                        final selected = selectedUserType == type;
                                        return FilterChip(
                                          label: Text(type),
                                          avatar: Icon(
                                            _userTypeIcon(type),
                                            size: 18,
                                            color: selected
                                                ? Colors.white
                                                : AppColors.primary,
                                          ),
                                          selected: selected,
                                          onSelected: (_) {
                                            setState(() {
                                              selectedUserType = type;
                                              errorText = '';
                                            });
                                          },
                                          selectedColor: AppColors.primary,
                                          checkmarkColor: Colors.white,
                                          labelStyle: TextStyle(
                                            color: selected
                                                ? Colors.white
                                                : AppColors.primaryDark,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          side: BorderSide(
                                            color: selected
                                                ? AppColors.primary
                                                : Colors.grey.shade300,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 2,
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    if (_needsBranch) ...[
                                      const SizedBox(height: 20),
                                      _loadingBranches
                                          ? InputDecorator(
                                              decoration: _fieldDecoration(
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
                                          : DropdownButtonFormField<String>(
                                              value: selectedBranch,
                                              decoration: _fieldDecoration(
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
                                              onChanged: (value) {
                                                setState(() {
                                                  selectedBranch = value;
                                                  errorText = '';
                                                });
                                              },
                                            ),
                                    ],
                                    const SizedBox(height: 20),
                                    TextField(
                                      controller: usernameController,
                                      textAlign: TextAlign.right,
                                      textInputAction: TextInputAction.next,
                                      decoration: _fieldDecoration(
                                        label: 'اسم المستخدم',
                                        icon: Icons.person_outline,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    TextField(
                                      controller: passwordController,
                                      obscureText: !_isPasswordVisible,
                                      textAlign: TextAlign.right,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => validateInputs(),
                                      decoration: _fieldDecoration(
                                        label: 'كلمة المرور',
                                        icon: Icons.lock_outline,
                                        suffix: IconButton(
                                          icon: Icon(
                                            _isPasswordVisible
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            color: AppColors.primary,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _isPasswordVisible =
                                                  !_isPasswordVisible;
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                    if (errorText.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade50,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: Colors.red.shade200,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.error_outline,
                                              color: Colors.red.shade700,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                errorText,
                                                style: TextStyle(
                                                  color: Colors.red.shade800,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 24),
                                    SizedBox(
                                      height: 52,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(16),
                                          gradient: const LinearGradient(
                                            colors: [
                                              AppColors.primaryDark,
                                              AppColors.primary,
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: ElevatedButton(
                                          onPressed:
                                              _isLoading ? null : validateInputs,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                          ),
                                          child: const Text(
                                            'تسجيل الدخول',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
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
    if ((usernameController.text == "guest") && (passwordController.text == "guest")) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StudentPage(
            studentName: "guest",
            branch: "البيرة",
          ),
        ),
      );
      return;
    }

    setState(() {
    if ((selectedUserType != 'مسؤول بيانات' && selectedUserType != 'مدير') && selectedBranch == null) {
      errorText = 'يرجى اختيار الفرع';
    } else if (selectedUserType == null) {
      errorText = 'يرجى اختيار نوع المستخدم';
    } else if (usernameController.text.isEmpty || passwordController.text.isEmpty) {
      errorText = 'يرجى إدخال اسم المستخدم وكلمة المرور';
    } else {
      errorText = '';
          _isLoading = true; // Show loading spinner


      // Perform credential checks based on the selected user type
      if (selectedUserType == 'مسؤول بيانات') {
        checkAdminCredentials(usernameController.text, passwordController.text);
      } 
      else  if (selectedUserType == 'مدير') {
        checkDirectorCredentials(usernameController.text, passwordController.text);
      } 
      else if (selectedUserType == 'طالب') {
          checkStudentsCredentials(
            usernameController.text,
            passwordController.text,
            selectedBranch.toString(),
            context,
          );
        }
      else if (selectedUserType == 'أستاذ') {
        
          checkTeachersCredentials(
            usernameController.text,
            passwordController.text,
            selectedBranch.toString(),
            context,
          );
          
        }
      else if (selectedUserType == 'مشرف') {
          checkSupervisorsCredentials(
            usernameController.text,
            passwordController.text,
            selectedBranch.toString(),
            context,
          );
        }
        
    }
   });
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
        // If passwords match, show success message
        saveAccountCredentials(username, password, "director", "NaN");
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
            // Successful login
            //showToast('تم تسجيل الدخول بنجاح');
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

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _autoLogin() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? savedUsername = prefs.getString('username');
    final String? savedPassword = prefs.getString('password');
    final String? savedBranch = prefs.getString('userBranch');
    final String? userType = prefs.getString('userType');

    final String? savedSection = prefs.getString('userSection');

    // Check if credentials are saved for a student
    if (savedUsername != null && savedPassword != null && savedBranch != null) {

      if (userType == 'student'){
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
      }else if(userType == 'admin'){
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
      }
      else if(userType == 'teacher'){
         showToast('تسجيل الدخول تلقائياً...');
              Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TeacherPage(
            teacherName: savedUsername,
            branch : savedBranch,
            initialSection: savedSection,
          ),
        ),
      );
      }
      else if(userType == 'supervisor'){
      showToast('تسجيل الدخول تلقائياً...');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SupervisorPage(
            supervisorName: savedUsername,
            branch : savedBranch,
          ),
        ),
      );
      }
      else if(userType == 'director'){
      showToast('تسجيل الدخول تلقائياً...');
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
}
