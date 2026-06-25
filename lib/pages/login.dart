
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'admin_main.dart';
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

  @override
  void initState() {
    super.initState();
    globalcurrentusertype = "";
    globalcurrentuserbranch = "";
    globalcurrentusername = "";
    selectedUserType = widget.initialUserType;
    fetchBranchesData().then((fetchedBranches) {
      setState(() {
        branchesList = fetchedBranches;
        _isLoading = false;
      });
    }).catchError((error) {
      debugPrint('Error fetching branches: $error');
    });
    _autoLogin();
  }
  
  @override
  Widget build(BuildContext context) {
    return Stack(
    children: [
    
    
    ResponsiveScaffold(

      body: WillPopScope(
      onWillPop: () async {
        FocusScopeNode currentFocus = FocusScope.of(context);

        if (currentFocus.hasFocus) {
          currentFocus.unfocus();
          return false;
        }
        Navigator.of(context).pop();
        return false;
      },
      child: 
      Scaffold(
        appBar: AppBar(
          title: const Text('تسجيل الدخول'),
          backgroundColor: const Color(0xFF009688),
          foregroundColor: Colors.white,
        ),
        resizeToAvoidBottomInset: true, // Ensure the screen resizes when the keyboard appears
        body: SingleChildScrollView( // Make the content scrollable
          child: Container(  // Wrap with a container to apply background color
            color: Colors.white, // Set the background color to white
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Image.asset(
                    'assets/logo.png',
                    height: 80,
                    fit: BoxFit.contain,
                  ),
                ),
                Container(
                  color: Colors.white, // Explicitly set the white background here
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Column(
                    children: [
                      // Dropdowns (Branch + User Type)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Branch Dropdown
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 5.0),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.2),
                                  spreadRadius: 1,
                                  blurRadius: 5,
                                  offset: Offset(0, 2), // Shadow direction
                                ),
                              ],
                            ),
                            child: DropdownButtonFormField<String>(
                              value: selectedBranch,
                              items: branchesList.map((String branch) {
                                return DropdownMenuItem<String>(
                                  value: branch,
                                  child: Text(
                                    branch,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.black,
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                );
                              }).toList(),
                              onChanged: (newValue) {
                                setState(() {
                                  selectedBranch = newValue;
                                });
                              },
                              decoration: InputDecoration(
                                labelText: 'الفرع',
                                labelStyle: TextStyle(
                                  fontSize: 14,
                                  color: const Color.fromARGB(255, 0, 0, 0),
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 12.0),
                              ),
                              dropdownColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        // User Type Dropdown
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 5.0),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color.fromARGB(255, 0, 0, 0).withOpacity(0.2),
                                  spreadRadius: 1,
                                  blurRadius: 5,
                                  offset: Offset(0, 2), // Shadow direction
                                ),
                              ],
                            ),
                            child: DropdownButtonFormField<String>(
                              value: selectedUserType,
                              items: ['طالب', 'أستاذ', 'مشرف', 'مدير', 'مسؤول بيانات']
                                  .map((String value) {
                                return DropdownMenuItem<String>(
                                  value: value,
                                  child: Text(
                                    value,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.black,
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                );
                              }).toList(),
                              onChanged: (newValue) {
                                setState(() {
                                  selectedUserType = newValue;
                                });
                              },
                              decoration: InputDecoration(
                                labelText: 'نوع المستخدم',
                                labelStyle: TextStyle(
                                  fontSize: 14,
                                  color: const Color.fromARGB(255, 0, 0, 0),
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 12.0),
                              ),
                              dropdownColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),


                    const SizedBox(height: 20),

                    // Username TextField
                    TextField(
                      controller: usernameController,
                      decoration: InputDecoration(
                        labelText: 'اسم المستخدم',
                        border: OutlineInputBorder(),
                        filled: true, // Ensure white background
                        fillColor: Colors.white,
                      ),
                      textAlign: TextAlign.right,
                    ),

                    const SizedBox(height: 20),

                    // Password TextField
                    TextField(
                      obscureText: !_isPasswordVisible,
                      controller: passwordController,
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        border: OutlineInputBorder(),
                        filled: true, // Ensure white background
                        fillColor: Colors.white,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _isPasswordVisible = !_isPasswordVisible;
                            });
                          },
                        ),
                      ),
                      textAlign: TextAlign.right,
                    ),

                    const SizedBox(height: 20),

                    // Login Button
                    ElevatedButton(
                      onPressed: validateInputs,
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50),
                        ),
                        backgroundColor: Color(0xFF009688),
                      ),
                      child: const Text(
                        'تسجيل الدخول',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Error Text
                    if (errorText.isNotEmpty)
                      Text(
                        errorText,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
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


     // Loading               
              if (_isLoading)
                      Container(
                        color: Colors.black.withOpacity(0.5), // Semi-transparent background
                        child: Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ),
            
    ],
    );
}

  void validateInputs() async {
    setState(() {
      // guest only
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
        }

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
        .collection('admin')  // Collection name 'admin'
        .where('name', isEqualTo: username)  // Query by 'name' field
        .get();  // Fetch the document(s)

    if (querySnapshot.docs.isNotEmpty) {
      // Get the first document if exists
      final adminDoc = querySnapshot.docs.first;
      String storedPassword = adminDoc['password'];  // Access 'password' field

      if (storedPassword == password) {
        // If passwords match, show success message
        saveAccountCredentials(username, password, "admin", "NaN");
        showToast('تم تسجيل الدخول بنجاح');
        setState(() {
          errorText = ''; // Clear error message if login is successful
          _isLoading = false; // Show loading spinner

          // Navigate to the Admin Page
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AdminPage(username: username), // Pass the username here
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
    // Get all sections within the specified branch
    final sectionsSnapshot = await firestore.FirebaseFirestore.instance
        .collection('branches') // Navigate to branches collection
        .doc(branch)             // Specify the branch document
        .collection('sections')  // Access all sections under this branch
        .get();

    if (!context.mounted) return; // Ensure the context is valid

    bool found = false; // To track if the student is found

    // Iterate through all sections
    for (var sectionDoc in sectionsSnapshot.docs) {
      // Get the students in the current section
      final querySnapshot = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('sections')
          .doc(sectionDoc.id) // Dynamically use the current section ID
          .collection('students') // Access students collection
          .where("name", isEqualTo: username) // Query by name
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        // Fetch the first matching student document
        final studentDoc = querySnapshot.docs.first;
        final studentData = studentDoc.data();

        // Retrieve the student's name and password
        final String? fireName = studentData['name'];
        final String? firePassword = studentData['password'];

        if (fireName == username) {
          if (firePassword == password) {
            // Successful login
            //showToast('تم تسجيل الدخول بنجاح');
            saveAccountCredentials(username, password, "student", branch);

            setState(() {
              errorText = ''; // Clear any previous error messages
                        _isLoading = false; // Show loading spinner

            });

            // Navigate to StudentPage

            if (context.mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => StudentPage(
                    studentName: username,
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
    }

    // If the student wasn't found across all sections
    if (!found) {
      setState(() {
        errorText = 'اسم الطالب غير موجود';
                  _isLoading = false; // Show loading spinner

      });
    }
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
  void checkTeachersCredentials(
  String username,
  String password,
  String branch,
  BuildContext context,
) async {
  try {
    // Get all sections within the specified branch
    final sectionsSnapshot = await firestore.FirebaseFirestore.instance
        .collection('branches') // Navigate to branches collection
        .doc(branch)             // Specify the branch document
        .collection('sections')  // Access all sections under this branch
        .get();

    if (!context.mounted) return; // Ensure the context is valid

    bool found = false; // To track if the teacher is found

    // Iterate through all sections
    for (var sectionDoc in sectionsSnapshot.docs) {
      // Get the students in the current section
      final querySnapshot = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('sections')
          .doc(sectionDoc.id) // Dynamically use the current section ID
          .collection('teachers') // Access students collection
          .where("name", isEqualTo: username) // Query by name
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
            saveAccountCredentials(username, password, "teacher", branch);

            setState(() {
              errorText = '';//Clear any previous error messages
                        _isLoading = false; // Show loading spinner

            });



            // Navigate to TeacherPage

            if (context.mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TeacherPage(
                    teacherName: username,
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
    }

    // If the student wasn't found across all sections
    if (!found) {
      setState(() {
        errorText = 'اسم الأستاذ غير موجود';
                  _isLoading = false; // Show loading spinner

      });
    }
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
  void checkSupervisorsCredentials(
  String username,
  String password,
  String branch,
  BuildContext context,
) async {
  try {
    bool found = false; // To track if the teacher is found

      // Get the students in the current section
      final querySnapshot = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('supervisors')
          .where("name", isEqualTo: username) // Query by name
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
    

    // If the student wasn't found across all sections
    if (!found) {
      setState(() {
        errorText = 'اسم المشرف غير موجود';
                  _isLoading = false; // Show loading spinner

      });
    }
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
            ),
          ),
      );
      }else if(userType == 'admin'){
         showToast('تسجيل الدخول تلقائياً...');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AdminPage(
            username: savedUsername,
          ),
        ),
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
