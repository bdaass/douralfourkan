import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'dart:async';
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'admin_main.dart';

class EditForm extends StatefulWidget {
  final String userType;
  final String name;
  final String section;
  final String branch;
  final String phone;
  final String birthday;
  final String gender;

  const EditForm({
    super.key,
    required this.userType,
    required this.name,
    required this.section,
    required this.branch,
    required this.phone,
    required this.birthday,
    required this.gender,
  });

  @override
  _EditFormState createState() => _EditFormState();
}

class _EditFormState extends State<EditForm> {
  
  late TextEditingController nameController;
  late TextEditingController sectionController;
  late TextEditingController phoneController;
  late TextEditingController birthdayController;
  late TextEditingController genderController;

  List<String> sectionOptions = []; // To store fetched section data
  bool isLoadingSections = false;  // To track loading state
  

  @override
  void initState() {
    super.initState();
    // Initialize controllers with initial values from the widget
    nameController = TextEditingController(text: widget.name);
    sectionController = TextEditingController(text: widget.section);
    phoneController = TextEditingController(text: widget.phone);
    birthdayController = TextEditingController(text: widget.birthday.replaceAll("/", "-"));
    genderController = TextEditingController(text: widget.gender);
    fetchSections();
  }

  @override
  void dispose() {
    // Dispose controllers to prevent memory leaks
    nameController.dispose();
    sectionController.dispose();
    phoneController.dispose();
    birthdayController.dispose();
    genderController.dispose();
    super.dispose();
  }

   @override
  Widget build(BuildContext context) {
    return 
    
     ResponsiveScaffold(
      body:    Scaffold(
      appBar: AppBar(
        title: const Text('تعديل'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // UserType in Arabic (non-editable)
            if (isValid(widget.userType))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'نوع المستخدم : ${getUserTypeTranslation(widget.userType)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),

            // Branch (non-editable)
            if (isValid(widget.branch))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'الفرع : ${widget.branch}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),

            // Editable fields
            if (isValid(widget.name))
            buildCardField(
              title: 'الاسم',
              controller: nameController,
              sectionList: [], // Empty list for name
            ),
          
          if (widget.section.isNotEmpty && widget.userType=="الطلاب")
              isLoadingSections
                  ? const Center(
                      child: CircularProgressIndicator(), // Show loading spinner
                    )
                  : buildCardField(
                      title: 'الحلقة',
                      controller: sectionController,
                      sectionList: sectionOptions,
                    ),
          if (isValid(widget.phone))
            buildCardField(
              title: 'رقم الهاتف',
              controller: phoneController,
              sectionList: [], // Empty list for phone
            ),
          if (isValid(widget.birthday )&& widget.userType=="الطلاب")
            buildCardField(
              title: 'تاريخ الميلاد',
              controller: birthdayController,
              sectionList: [], // Empty list for birthday
            ),
          if (isValid(widget.gender))
            buildCardField(
              title: 'الجنس',
              controller: genderController,
              sectionList: [], // Empty list for gender
            ),


            const SizedBox(height: 20),

            // Save Button
            Center(
              child: SizedBox(
                width: 250,
                child: ElevatedButton(
                  onPressed: () {
                    // Gather updated data from the controllers
                    final List<String> oldData = [
                      widget.name,
                      widget.section,
                      widget.phone,
                      widget.birthday.replaceAll("/", "-"),
                      widget.gender,
                    ];

                    final List<String> newData = [
                      nameController.text,
                      sectionController.text,
                      phoneController.text,
                      birthdayController.text,
                      genderController.text,
                    ];
                    bool dataisvalid = true;
                    // Validate inputs based on userType
                    if (widget.userType == "students") {
                      // Ensure birthday is in the format jj-mm-yyyy
                      final RegExp birthdayRegex = RegExp(r'^\d{1,2}-\d{1,2}-\d{4}$');
                      if (!birthdayRegex.hasMatch(newData[3])) {
                        showToast("خطأ: يجب أن يكون تاريخ الميلاد بصيغة يوم-شهر-سنة.");
                        dataisvalid = false;
                      }

                    }
                      // Ensure phone is a number
                     if (!RegExp(r'^[\d٠-٩]+$').hasMatch(newData[2])) {
                        showToast((newData[2]).toString());
                        showToast("خطأ: يجب أن يكون رقم الهاتف رقمًا صالحًا .");
                        dataisvalid = false;
                      }

                      // Ensure gender is either "ذكر" or "انثى"
                      if (newData[4] != "ذكر" && newData[4] != "أنثى") {
                        showToast("خطأ: يجب أن يكون الجنس إما 'ذكر' أو 'أنثى'");
                        dataisvalid = false;
                      }
                      // Check if name, phone, or gender is empty
                      if (newData[0].isEmpty || newData[2].isEmpty || newData[4].isEmpty) {
                          showToast("خطأ: يجب ألا تكون الاسم، الهاتف، والجنس فارغة");
                          dataisvalid = false;
                      }

                    // Call the function to handle user data modification
                    if (dataisvalid) {
                          modifyUser(context, oldData, newData, widget.userType, widget.branch);
                    }
                   
                  },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                    backgroundColor: Colors.blue[700],
                  ),
                  child: const Text(
                    'حفظ',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
     );
  }

   Future<void> fetchSections() async {
    setState(() {
      isLoadingSections = true; // Show loading indicator
    });

    sectionOptions = await fetchSectionsData(widget.branch);

    setState(() {
      isLoadingSections = false; // Hide loading indicator
      
    });
  }

  // Helper function to validate if a field is not empty or NaN
  bool isValid(String value) => value.isNotEmpty && value != 'NaN';

  // Map to translate userType to Arabic
  final Map<String, String> userTypeArabic = {
    'الطلاب': 'طالب',
    'الأساتذة': 'أستاذ',
    'المشرفون': 'مشرف',
  };

  // Helper function to translate userType
  String getUserTypeTranslation(String userType) {
    return userTypeArabic[userType] ?? 'غير معروف'; // Default to 'Unknown' if not found
  }

  Widget buildCardField({
  required String title,
  required TextEditingController controller,
  List<String>? sectionList,
}) {
  // Check if the sectionList is non-empty; if so, show a spinner instead of a text field
  bool showDropdown = sectionList != null && sectionList.isNotEmpty;

  return Card(
    elevation: 4,
    margin: const EdgeInsets.symmetric(vertical: 8),
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: showDropdown
          ? DropdownButtonFormField<String>(
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: title,
              ),
              value: controller.text.isNotEmpty ? controller.text : null,
              items: sectionList.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  controller.text = newValue; // Update the controller with the selected value
                }
              },
            )
          : TextFormField(
              controller: controller,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: title,
              ),
            ),
    ),
  );
}

  Future<void> modifyUser(
  BuildContext context,
  List<String> oldData,
  List<String> newData,
  String userType,
  String branch,
) async {
  if (oldData.length != newData.length) {
    showToast("خطأ: يجب أن تحتوي القوائم القديمة والجديدة على نفس الطول.");
    return;
  }

  final String oldName = oldData[0];
  final String newName = newData[0];
  final String oldSection = oldData[1];
  final String newSection = newData[1];
  final String oldPhone = oldData[2];
  final String newPhone = newData[2];
  final String oldBirthday = oldData[3];
  final String newBirthday = newData[3];
  final String oldGender = oldData[4];
  final String newGender = newData[4];

  try {
    // Update fields
    await _updateField(userType, branch, oldSection, "phone", oldPhone, newPhone, oldName);
    await _updateField(userType, branch, oldSection, "birthday", oldBirthday, newBirthday, oldName);
    await _updateField(userType, branch, oldSection, "gender", oldGender, newGender, oldName);

    // Handle section change
    if (oldSection != newSection) {
        showLoadingDialog(context);  // Show loading
      await _moveUserToSection(userType, branch, oldSection, newSection, oldName);
        hideLoadingDialog(context);  // Hide loading
    }

    // Update name and password
    if (oldName != newName) {
      await _updateField(userType, branch, newSection, "password", oldName, newName, oldName);
      await _updateField(userType, branch, newSection, "name", oldName, newName, oldName);
    }

                   // Navigate back to the AdminPage
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => AdminPage(username: globalcurrentusername),
      ),
    );

  } catch (e) {
    showToast("خطأ في تحديث المستخدم: $e");
  }
}


  Future<void> _updateField(
  String userType,
  String branch,
  String section,
  String field,
  String oldValue,
  String newValue,
  String name,
) async {
  if (oldValue == newValue) return;
  if (userType == "الطلاب") {
    userType = "students";
  } else if (userType == "الأساتذة") {
    userType = "teachers";
  }
try {
    // Get reference to the Firestore collection
    final querySnapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
        .collection(userType)
        .where(userType == "students" ? 'name' : 'name', isEqualTo: name)
        .get();

    // Check if the user exists
    if (querySnapshot.docs.isNotEmpty) {
      for (final doc in querySnapshot.docs) {
        final docRef = doc.reference;

        // Update the specific field
        await docRef.update({
          userType == "students" ? field : field: newValue,
        });

        showToast(
          "${userType == "students" ? "الطالب" : "الأستاذ"} تم تحديث $field من '$oldValue' إلى '$newValue'.",
        );

        return;
      }
    } else {
      showToast(
        "${userType == "students" ? "الطالب" : "الأستاذ"} الذي يحمل الاسم '$name' غير موجود في القسم '$section' من الفرع '$branch'.",
      );

    }
  } catch (e) {
    debugPrint('Error: $e');
    showToast('حدث خطأ: $e');
  }
}

Future<void> _moveUserToSection(
  String userType,
  String branch,
  String oldSection,
  String newSection,
  String name,
) async {
  // Map Arabic user type to English
  if (userType == "الطلاب") {
    userType = "students";
  }

  final firestoreInstance = firestore.FirebaseFirestore.instance;
  final oldUserRef = firestoreInstance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(oldSection)
      .collection(userType);

  final newUserRef = firestoreInstance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(newSection)
      .collection(userType);

  // Find user in old section
  final querySnapshot = await oldUserRef.where('name', isEqualTo: name).get();

  if (querySnapshot.docs.isEmpty) {
    showToast("$userType '$name' غير موجود في الحلقة '$oldSection'.");
    return;
  }

  final userDoc = querySnapshot.docs.first;
  final userId = userDoc.id;

  // Extract specific fields
  final userData = userDoc.data();
  final Map<String, dynamic> newUserData = {
    "name": userData["name"],
    "birthday": userData["birthday"],
    "gender": userData["gender"],
    "password": userData["password"],
    "phone": userData["phone"],
  };

  // Copy user document to the new section
  await newUserRef.doc(userId).set(newUserData);

  // Copy collections
  await _copyCollection(oldUserRef.doc(userId), newUserRef.doc(userId), "recap");
  await _copyCollection(oldUserRef.doc(userId), newUserRef.doc(userId), "attendance");
  await _copyPartsCollection(oldUserRef.doc(userId), newUserRef.doc(userId));

  // Delete user from old section
  await oldUserRef.doc(userId).delete();

  showToast("$userType '$name' تم نقله من '$oldSection' إلى '$newSection' مع جميع بياناته.");
}

Future<void> _copyCollection(
  firestore.DocumentReference oldDocRef,
  firestore.DocumentReference newDocRef,
  String collectionName,
) async {
  final collectionSnapshot = await oldDocRef.collection(collectionName).get();

  for (var doc in collectionSnapshot.docs) {
    await newDocRef.collection(collectionName).doc(doc.id).set(doc.data());
  }
}

Future<void> _copyPartsCollection(
  firestore.DocumentReference oldDocRef,
  firestore.DocumentReference newDocRef,
) async {
  final partsSnapshot = await oldDocRef.collection("parts").get();

  for (var partDoc in partsSnapshot.docs) {
    final newPartRef = newDocRef.collection("parts").doc(partDoc.id);
    await newPartRef.set(partDoc.data());

    // Copy "pages" collection inside each "part"
    final pagesSnapshot = await partDoc.reference.collection("pages").get();
    for (var pageDoc in pagesSnapshot.docs) {
      await newPartRef.collection("pages").doc(pageDoc.id).set(pageDoc.data());
    }
  }
}

void showLoadingDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Center(
      child: CircularProgressIndicator(),
    ),
  );
}
void hideLoadingDialog(BuildContext context) {
  Navigator.of(context).pop();
}
}
