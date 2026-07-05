import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class ModifyPasswordScreen extends StatefulWidget {
  final String username; // Receive the username as input
  final String section; // Receive the username as input

  const ModifyPasswordScreen({super.key, required this.username, required this.section});
  @override
  _ModifyPasswordScreenState createState() => _ModifyPasswordScreenState();
}
class _ModifyPasswordScreenState extends State<ModifyPasswordScreen> {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // tiggle show hide
  bool _isoldPasswordVisible = false;
  bool _isnewPasswordVisible = false;
  bool _isconfirmPasswordVisible = false;
  
  @override
  Widget build(BuildContext context) {
    return  ResponsiveScaffold(
      body: Scaffold(
      appBar: AppBar(
        title: const Text('تعديل كلمة المرور'),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              Navigator.pop(context); // Close the screen
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Old Password Field
              TextFormField(
                controller: _oldPasswordController,
                obscureText: !_isoldPasswordVisible, // Toggle visibility
                decoration: InputDecoration(
                  labelText: 'كلمة المرور القديمة',
                  border: OutlineInputBorder(),
                  suffixIcon: IconButton(
                  icon: Icon(
                    _isoldPasswordVisible ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() {
                      _isoldPasswordVisible = !_isoldPasswordVisible; // Toggle the state
                    });
                  },
                ),
                ),
                
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'يرجى إدخال كلمة المرور القديمة';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // New Password Field
              TextFormField(
                controller: _newPasswordController,
                obscureText: !_isnewPasswordVisible, // Toggle visibility
                decoration: InputDecoration(
                  labelText: 'كلمة المرور الجديدة',
                  border: OutlineInputBorder(),
                  suffixIcon: IconButton(
                  icon: Icon(
                    _isnewPasswordVisible ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() {
                      _isnewPasswordVisible = !_isnewPasswordVisible; // Toggle the state
                    });
                  },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'يرجى إدخال كلمة المرور الجديدة';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Confirm New Password Field
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: !_isconfirmPasswordVisible, // Toggle visibility

                decoration: InputDecoration(
                  labelText: 'تأكيد كلمة المرور الجديدة',
                  border: OutlineInputBorder(),
                  suffixIcon: IconButton(
                  icon: Icon(
                    _isconfirmPasswordVisible ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() {
                      _isconfirmPasswordVisible = !_isconfirmPasswordVisible; // Toggle the state
                    });
                  },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'يرجى تأكيد كلمة المرور الجديدة';
                  }
                  if (value != _newPasswordController.text) {
                    return 'كلمة المرور الجديدة لا تتطابق';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Submit Button
              ElevatedButton(
                  onPressed: () => _submit(globalcurrentuserbranch, widget.section), // Wrap the call in a closure
                  child: const Text('تغيير كلمة المرور'),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  // Function to validate passwords and handle password change logic
  Future<void> _submit(String branch, String section) async {
        // Check for internet connectivity before doing any database operations
    var connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      showToast("لا يوجد اتصال بالإنترنت.");
      return;
    }
    if (_formKey.currentState?.validate() ?? false) {
      // Retrieve user details
      String oldPassword = _oldPasswordController.text;
      String newPassword = _newPasswordController.text;

      if (globalcurrentusertype == "admin") {
          // Access Firestore collection for admins
        final firestore1 = firestore.FirebaseFirestore.instance;
        final adminCollection = firestore1.collection('admin');

        // Query admin by username and password
        final querySnapshot = await adminCollection
            .where('name', isEqualTo: widget.username)
            .where('password', isEqualTo: oldPassword)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          // Admin found, update password
          final docId = querySnapshot.docs.first.id;
          await adminCollection.doc(docId).update({'password': newPassword});

          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('تم بنجاح تغيير كلمة المرور'),
          ));

          // Navigate back
          Navigator.pop(context);
        } else {
          // Admin not found or old password incorrect
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('كلمة السر القديمة غير صحبحة'),
          ));
        }

      } else if (globalcurrentusertype == "teacher" || globalcurrentusertype == "student"){

          final firestoreInstance = firestore.FirebaseFirestore.instance;
          // Access the Firestore collection for branches
          final branchesCollection = firestoreInstance
              .collection('branches/$globalcurrentuserbranch/sections/$section/${globalcurrentusertype}s');

          try {
            // Query Firestore for the student with the specified name
            final querySnapshot = await branchesCollection
                .where('name', isEqualTo: widget.username)
                .limit(1)
                .get();

            // Check if the query returned any results
            if (querySnapshot.docs.isNotEmpty) {
              // Get the first matching document
              final studentDoc = querySnapshot.docs.first;
              final studentData = studentDoc.data();

              // Validate the old password
              if (studentData['password'] == oldPassword) {
                // Update the password in Firestore
                await branchesCollection.doc(studentDoc.id).update({
                  'password': newPassword,
                });

                // Show a success message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم بنجاح تغيير كلمة المرور')),
                );

                // Optional: Navigate back or perform any other action
                Navigator.pop(context);
              } else {
                // If the old password does not match
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('كلمة السر القديمة غير صحبحة')),
                );
              }
            } else {
              // If no user with the specified name is found
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('user not found.')),
              );
            }
          } catch (e) {
            // Handle any errors that occur during the query or update
            showToast('Error: $e');
          }
      } else   // Check if current user type is admin
      if (globalcurrentusertype == "supervisor") {
          // Access Firestore collection for admins
           final firestoreInstance = firestore.FirebaseFirestore.instance;
          // Access the Firestore collection for branches
          final branchesCollection = firestoreInstance
              .collection('branches/$globalcurrentuserbranch/supervisors');

          try {
            // Query Firestore for the supervisor with the specified name
            final querySnapshot = await branchesCollection
                .where('name', isEqualTo: widget.username)
                .limit(1)
                .get();

            // Check if the query returned any results
            if (querySnapshot.docs.isNotEmpty) {
              // Get the first matching document
              final supervisorDoc = querySnapshot.docs.first;
              final supervisorData = supervisorDoc.data();

              // Validate the old password
              if (supervisorData['password'] == oldPassword) {
                // Update the password in Firestore
                await branchesCollection.doc(supervisorDoc.id).update({
                  'password': newPassword,
                });

                // Show a success message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم بنجاح تغيير كلمة المرور')),
                );

                // Optional: Navigate back or perform any other action
                Navigator.pop(context);
              } else {
                // If the old password does not match
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('كلمة السر القديمة غير صحبحة')),
                );
              }
            } else {
              // If no user with the specified name is found
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('user not found.')),
              );
            }
          } catch (e) {
            // Handle any errors that occur during the query or update
            showToast('Error: $e');
          }
      }
       else 
             if (globalcurrentusertype == "director") {
          // Access Firestore collection for admins
        final firestore1 = firestore.FirebaseFirestore.instance;
        final adminCollection = firestore1.collection('director');

        // Query admin by username and password
        final querySnapshot = await adminCollection
            .where('name', isEqualTo: widget.username)
            .where('password', isEqualTo: oldPassword)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          // Admin found, update password
          final docId = querySnapshot.docs.first.id;
          await adminCollection.doc(docId).update({'password': newPassword});

          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('تم بنجاح تغيير كلمة المرور'),
          ));

          // Navigate back
          Navigator.pop(context);
        } else {
          // Admin not found or old password incorrect
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('كلمة السر القديمة غير صحبحة'),
          ));
        }

      }
    }
  }
}

void modifyPassword(BuildContext context, String username, String section) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => ModifyPasswordScreen(username: username, section: section),
    ),
  );
}
