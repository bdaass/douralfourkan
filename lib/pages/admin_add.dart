import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'admin_main.dart';
//import 'modify_password.dart';

class AdminADDLayout extends StatefulWidget {
  final String username;
  final String branch;  // Add branch parameter
  final String userType;

  const AdminADDLayout({super.key, required this.username, required this.branch, required this.userType});

  @override
  AdminADDLayoutState createState() => AdminADDLayoutState();
}

class AdminADDLayoutState extends State<AdminADDLayout> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController sectionController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController birthdayController = TextEditingController();

  String? selectedUserType;
  String? selectedBranch;
  String? selectedSection;
  String selectedGender = 'ذكر';

  List<String> branchesList = [""];
  List<String> sectionsList = [""];

  @override
  void initState() {
    super.initState();
    // Fetch the branches data asynchronously

    fetchBranchesData().then((fetchedBranches) {

         // Fetch les sections pour la nouvelle branche sélectionnée
          branchesList = fetchedBranches; // Update the branches list with fetched data

          Map<String, String> userTypeMapping = {
          'الطلاب': 'طالب',
          'الأساتذة': 'أستاذ',
          'المشرفون': 'مشرف',
          'المدراء': 'مدير',
          'مسؤول البيانات': 'مسؤول بيانات',
        };

        selectedUserType =  userTypeMapping[widget.userType] ?? 'طالب'; 
        selectedBranch = widget.branch;

        fetchSectionsData(selectedBranch??"").then((fetchedSections) {
            setState(() {
                sectionsList = fetchedSections; // Met à jour la liste des sections
                });
            }).catchError((error) {
            debugPrint('Error fetching sections: $error');
        });



    }).catchError((error) {
      debugPrint('Error  ،،،  fetching branches: $error');
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async {
           Navigator.push(
        context,
        MaterialPageRoute(
              builder: (context) => AdminPage(username: widget.username,),
              ),
             );
          return true; // Return true to allow the back action to happen
        },
        child:  
         ResponsiveScaffold(
      body: Scaffold(
            appBar: AppBar(
              title: const Text(
                'مسؤول البيانات',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
              )
          
            ),

            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // title
                  Padding(
                    padding: const EdgeInsets.only(top: 20.0),
                    child: const Text(
                      'إضافة مستخدم جديد',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),

                  // User Type Dropdown
                  Padding(
                    padding: const EdgeInsets.only(top: 20.0),
                    child: _buildDropdown(
                      label: 'نوع المستخدم',
                      value: selectedUserType,
                      items: userTypesList,
                      onChanged: (value) {
                        setState(() {
                          selectedUserType = value;
                        });
                      },
                    ),
                  ),


                  // Branch Dropdown (only for admin, professor, or supervisor)
                  (selectedUserType == 'طالب' || selectedUserType == 'أستاذ' || selectedUserType == 'مشرف')
                      ? Padding(
                          padding: const EdgeInsets.only(top: 20.0),
                          child: _buildDropdown(
                            label: 'الفرع',
                            value: selectedBranch,
                            items: branchesList,
                            onChanged: (value) {
                              setState(() {
                                selectedBranch = value; // Met à jour la branche sélectionnée
                                sectionsList = []; // Réinitialise la liste des sections pendant le chargement
                                selectedSection = null; // Reset selected section
                              });

                              // Fetch les sections pour la nouvelle branche sélectionnée
                              fetchSectionsData(value!).then((fetchedSections) {
                                setState(() {
                                  sectionsList = fetchedSections; // Met à jour la liste des sections
                                });
                              }).catchError((error) {
                                debugPrint('Error fetching sections: $error');
                              });
                            },
                          ),
                        )
                      : Container(), // Empty container if the condition is false


                  // Section Dropdown (only for students)
                  (selectedUserType == 'طالب')
                      ? Padding(
                          padding: const EdgeInsets.only(top: 20.0),
                          child: _buildDropdown(
                            label: 'الحلقة',
                            value: selectedSection,
                            items: sectionsList.isNotEmpty ? sectionsList : ['NaN'],
                            onChanged: (value) {
                              setState(() {
                                selectedSection = value;
                              });
                            },
                          ),
                        )
                      : Container(), // Empty container if the condition is false

                  // Username TextField 
                  Padding(
                      padding: const EdgeInsets.only(top: 20.0),
                      child: _buildTextField(
                        controller: usernameController,
                        label: 'الاسم',
                        isReadOnly: false,
                      ),
                    ),

                  // Birthday TextField (only for students)
                  (selectedUserType == 'طالب')
                  ? Padding(
                      padding: const EdgeInsets.only(top: 20.0),
                      child: _buildTextField(
                        controller: birthdayController,
                        label: 'تاريخ الميلاد',
                        isReadOnly: true,
                        onTap: () => _selectBirthday(context),
                      ),
                    )
                  : Container(), // Empty container if the condition is false

                  // Section TextField (only for teachers)
                  (selectedUserType == 'أستاذ')
                      ? Padding(
                          padding: const EdgeInsets.only(top: 20.0),
                          child: _buildTextField(
                            controller: sectionController,
                            label: 'الحلقة',
                            isReadOnly: false,
                          ),
                        )
                      : Container(), // Empty container if the condition is false

                  // Phone TextField (always visible)
                  Padding(
                    padding: const EdgeInsets.only(top: 20.0),
                    child: _buildTextField(
                      controller: phoneController,
                      label: 'رقم الهاتف',
                      isReadOnly: false,
                    ),
                  ),

                  // Gender Switch (only for students or professors)
                  (selectedUserType == 'طالب' || selectedUserType == 'أستاذ')
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10.0),
                          child: Center(
                            child: SizedBox(
                              width: 200,
                              child: SwitchListTile(
                                title: Text(selectedGender == 'ذكر' ? 'ذكر' : 'أنثى'),
                                value: selectedGender == 'ذكر',
                                onChanged: (bool value) {
                                  setState(() {
                                    selectedGender = value ? 'ذكر' : 'أنثى';
                                  });
                                },
                              ),
                            ),
                          ),
                        )
                      : Container(), // Empty container if the condition is false

                  // Submit Button
                  Padding(
                    padding: const EdgeInsets.only(top: 10.0),
                    child: Center(
                      child: ElevatedButton(
                        onPressed: () {
                          _addUser(
                            userType: selectedUserType ?? "", // Default to an empty string if not selected
                            name: usernameController.text.trim().isNotEmpty ? usernameController.text.trim() : "",
                            birthday: birthdayController.text.trim().isNotEmpty ? birthdayController.text.trim() : "",
                            branch: selectedBranch ?? "", // Default to an empty string if not selected
                            section: selectedSection ?? "", // Default to an empty string if not selected
                            newsection: sectionController.text.trim().isNotEmpty ? sectionController.text.trim() : "", // Default to an empty string if not selected
                            phone: phoneController.text.trim().isNotEmpty ? phoneController.text.trim() : "",
                            gender: selectedGender.isNotEmpty ? selectedGender : "", // Default gender if for some reason it's empty
                          );
                          },
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(250, 50),
                          padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                          backgroundColor: const Color.fromARGB(255, 0, 161, 143),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'إضافة',
                          style: TextStyle(fontSize: 20),
                        ),
                      ),
                    ),
                  ),

                ],
              ),
            ),
          ),
          ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    bool isReadOnly = false,
    VoidCallback? onTap,
  }) {
    return TextField(
      controller: controller,
      readOnly: isReadOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      textAlign: TextAlign.right,
    );
  }

  Widget _buildDropdown({
  required String label,
  String? value,
  required List<String> items,
  required ValueChanged<String?> onChanged,
}) {
  return Center(  // Use Center widget to center the dropdown
    child: SizedBox(
      child: DropdownButtonFormField<String>(
        decoration: InputDecoration(
          
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        value: value,
        items: items.map((String item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(
              item,
              textAlign: TextAlign.right,
            ),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    ),
  );
}
  
  Future<void> _selectBirthday(BuildContext context) async {
    DateTime initialDate = DateTime.now();
    DateTime firstDate = DateTime(1900);
    DateTime lastDate = DateTime.now();
    try {         
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
        locale: const Locale("ar"),
      );
    

      if (picked != null) {
        setState(() {
          birthdayController.text = "${picked.toLocal()}".split(' ')[0];
        });
      }
      
    } catch (e) {
      debugPrint("Error selecting date: $e");
      setState(() {
        birthdayController.text = ""; // Reset birthday if an error occurs
      });
    }
    
  }


  void _addUser({
    required String userType,
    required String name,
    required String birthday,
    required String branch,
    required String section,
    required String newsection,
    required String phone,
    required String gender,
  }) async {
    if (userType.isEmpty) {
      showToast("مطلوب نوع المستخدم");
      return;
    }

    // Validate fields based on user type
    final validationErrors = _validateUserFields(userType, name, birthday, branch, section, newsection, phone);
    if (validationErrors.isNotEmpty) {
      showToast(validationErrors);
      return;
    }

    firestore.DocumentReference userDocRef;

    try {
      // Check if the user with the same name already exists
      bool userExists = false;

      switch (userType) {
        case 'طالب': // Student
          // Query the 'students' collection to check if the student with the same name exists
          var studentSnapshot = await firestore.FirebaseFirestore.instance
              .collection('branches')
              .doc(branch)
              .collection('sections')
              .doc(section)
              .collection('students')
              .where('name', isEqualTo: name)
              .get();

          if (studentSnapshot.docs.isNotEmpty) {
            userExists = true;
            showToast('الطالب باسم $name موجود بالفعل.');
          }

          if (!userExists) {
            // If the student doesn't exist, create a new document
            userDocRef = firestore.FirebaseFirestore.instance
                .collection('branches')
                .doc(branch)
                .collection('sections')
                .doc(section)
                .collection('students')
                .doc();

            userDocRef.set({
             
                'name': name,
                'phone': phone,
                'gender': gender,
                'password': name, // Using name as password, adjust as needed
                'birthday': birthday,
              
            }).then((_) {
            showToast('تمت إضافة الطالب بنجاح: $name');
            }).catchError((error) {
            showToast('فشل في إضافة الطالب: $error');
            });
          }
          break;

case 'أستاذ': // Teacher
  try {
    // Step 1: Check if the branch exists
    var branchDocRef = firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch);
    
    var branchSnapshot = await branchDocRef.get();

    if (!branchSnapshot.exists) {
      // If the branch does not exist, create it
      await branchDocRef.set({
      });
      showToast('تم إنشاء الفرع "$branch".');
    }

    // Step 2: Check if the section exists within the branch
    var sectionDocRef = branchDocRef.collection('sections').doc(newsection);

    var sectionSnapshot = await sectionDocRef.get();

    if (!sectionSnapshot.exists) {
      // If the section does not exist, create it
      await sectionDocRef.set({
      });
      showToast('تم إنشاء الحلقة "$newsection" في الفرع "$branch".');
    }

    // Step 3: Check if the teacher already exists in the section
    var teacherSnapshot = await sectionDocRef.collection('teachers')
        .where('name', isEqualTo: name)
        .get();

    if (teacherSnapshot.docs.isNotEmpty) {
      showToast('الأستاذ باسم $name موجود بالفعل.');
    } else {
      // If the teacher doesn't exist, create a new document for the teacher
      var teacherRef = sectionDocRef.collection('teachers').doc();

      teacherRef.set({
        'name': name,
        'phone': phone,
        'gender': gender,
        'password': name, // Using name as password, adjust as needed
      }).then((_) {
        showToast('تمت إضافة الأستاذ بنجاح: $name');
      }).catchError((error) {
      showToast('فشل في إضافة الأستاذ: $error');
      });
    }
  } catch (e) {
      showToast('حدث خطأ: $e');
  }
  break;

case 'مشرف': // Supervisor
  try {
    // Step 1: Check if the branch exists
    var branchDocRef = firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch);
    
    var branchSnapshot = await branchDocRef.get();

    if (!branchSnapshot.exists) {
      // If the branch does not exist, create it
      await branchDocRef.set({
      });
      showToast('تم إنشاء الفرع "$branch".');
    }

    // Step 2: Check if the supervisor already exists in the branch
    var supervisorSnapshot = await branchDocRef.collection('supervisors')
        .where('name', isEqualTo: name)
        .get();

    if (supervisorSnapshot.docs.isNotEmpty) {
      showToast('المشرف باسم $name موجود بالفعل.');
    } else {
      // If the supervisor doesn't exist, create a new document for the supervisor
      var supervisorRef = branchDocRef.collection('supervisors').doc();

      supervisorRef.set({
        'name': name,
        'phone': phone,
        'password': name, // Using name as password, adjust as needed
      }).then((_) {
        showToast('تمت إضافة المشرف بنجاح: $name');
        }).catchError((error) {
        showToast('فشل في إضافة المشرف: $error');
      });
    }
  } catch (e) {
      showToast('حدث خطأ: $e');
  }
  break;

        case 'مدير': // Director
          var directorSnapshot = await firestore.FirebaseFirestore.instance
              .collection('directors')
              .where('name', isEqualTo: name)
              .get();

          if (directorSnapshot.docs.isNotEmpty) {
            userExists = true;
            showToast('المدير باسم $name موجود بالفعل.');
          }

          if (!userExists) {
            userDocRef = firestore.FirebaseFirestore.instance
                .collection('directors')
                .doc();

            userDocRef.set({
              'name': name,
              'phone': phone,
              'password': name, // Using name as password, adjust as needed
            }).then((_) {
              showToast('تمت إضافة المدير بنجاح: $name');
            }).catchError((error) {
            showToast('فشل في إضافة المدير: $error');
            });
          }
          break;

        case 'مسؤول بيانات': // Admin
          var adminSnapshot = await firestore.FirebaseFirestore.instance
              .collection('admin')
              .where('name', isEqualTo: name)
              .get();

          if (adminSnapshot.docs.isNotEmpty) {
            userExists = true;
            showToast('المسؤول باسم $name موجود بالفعل.');
          }

          if (!userExists) {
            userDocRef = firestore.FirebaseFirestore.instance
                .collection('admin')
                .doc();

            userDocRef.set({
              'name': name,
              'phone': phone,
              'password': name, // Using name as password, adjust as needed
            }).then((_) {
              showToast('تمت إضافة المسؤول بنجاح: $name');
            }).catchError((error) {
              showToast('فشل في إضافة المسؤول: $error');
            });
          }
          break;

        default:
          showToast("نوع المستخدم غير صالح");
          return;
      }
    } catch (e) {
      debugPrint('Error: $e');
      showToast('حدث خطأ: $e');
    }

    

  }

  // Function to validate user fields based on user type
String _validateUserFields(String userType, String name, String birthday, String branch, String section, String newsection, String phone) {
  switch (userType) {
    case 'طالب': // Student
      if (name.isEmpty) return "الاسم مطلوب للطالب";
      if (birthday.isEmpty) return "تاريخ الميلاد مطلوب للطالب";
      if (branch.isEmpty) return "القسم مطلوب للطالب";
      if (section.isEmpty) return "الفصل مطلوب للطالب";
      if (phone.isEmpty) return "رقم الهاتف مطلوب للطالب";
      break;
    case 'أستاذ': // Teacher
      if (name.isEmpty) return "الاسم مطلوب للأستاذ";
      if (branch.isEmpty) return "القسم مطلوب للأستاذ";
      if (newsection.isEmpty) return "الفصل مطلوب للأستاذ";
      if (phone.isEmpty) return "رقم الهاتف مطلوب للأستاذ";
      break;
    case 'مشرف': // Supervisor
      if (name.isEmpty) return "الاسم مطلوب للمشرف";
      if (branch.isEmpty) return "القسم مطلوب للمشرف";
      if (phone.isEmpty) return "رقم الهاتف مطلوب للمشرف";
      break;
    case 'مدير': // Director
    case 'مسؤول بيانات': // Admin
      if (name.isEmpty) return "الاسم مطلوب للمدير أو المسؤول";
      if (phone.isEmpty) return "رقم الهاتف مطلوب للمدير أو المسؤول";
      break;
    default:
      return "نوع المستخدم غير صالح";
  }
  return '';
}


}
