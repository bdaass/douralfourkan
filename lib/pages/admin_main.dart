import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import 'admin_add.dart';
import 'modify_password.dart';
import 'admin_edit.dart';

final realtimedatabase.DatabaseReference _databaseReference =
      realtimedatabase.FirebaseDatabase.instance.ref();

class AdminPage extends StatefulWidget {
  final String username;

  const AdminPage({
    Key? key, // Accept key as a parameter
    required this.username,
  }) : super(key: key); // Pass the key to the superclass

  @override
  _AdminPageState createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  String selectedUserType = 'مسؤول البيانات'; // default value
  String selectedBranch = 'البيرة'; // default value
  List<String> branchesList = [ 'البيرة'];
  List<Widget> _scrollViewContent = [];
  TextEditingController _searchController = TextEditingController();
  bool _isLoading = true; 
  late ScrollController _scrollController;
  
  
 
  @override
  void initState() {
    super.initState();
    
     globalcurrentusertype = "admin";
     globalcurrentusername = widget.username;
    // Fetch the branches data asynchronously
    fetchBranchesData().then((fetchedBranches) {
      setState(() {
        branchesList = fetchedBranches; // Update the branches list
        // Synchronize selectedBranch with the updated branchesList
        if (!branchesList.contains(selectedBranch)) {
          selectedBranch = branchesList.isNotEmpty ? branchesList[0] : '';
        }
      });
    }).catchError((error) {
      debugPrint('Error fetching branches: $error');
    });

    // Set the default value and trigger the update to ensure the first button is selected and the table is populated
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        selectedUserType = 'الطلاب'; // Set the default selected radio button
      });
       updateTable(selectedUserType, selectedBranch, "all");  
      
    });
   
    // F(firestore)
    
    enableOfflinePersistence();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose(); // Dispose to prevent memory leaks
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        return await showLogoutConfirmation("studentid") ?? false;
      },
      child: Stack(
        children: [
          ResponsiveScaffold(
            body: Scaffold(
              resizeToAvoidBottomInset: false,
              appBar: AppBar(
                title: const Text(
                  'مسؤول البيانات',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                actions: [
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.menu),
                    onSelected: (value) {
                      if (value == 'modify_password') {
                        modifyPassword(context, widget.username, "NA");
                      } else if (value == 'logout') {
                        logout("studenttopic");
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
                ],
              ),
              body: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'عرض المستخدمين',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: _buildRadioTile('الطلاب')),
                              Expanded(child: _buildRadioTile('الأساتذة')),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: _buildRadioTile('المشرفون')),
                              Expanded(child: _buildRadioTile('المدراء')),
                            ],
                          ),
                          _buildRadioTile('مسؤول البيانات'),
                        ],
                      ),
                    ),

                    Visibility(
                      visible: isBranchDropdownVisible(selectedUserType),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 10.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: branchesList.contains(selectedBranch) ? selectedBranch : null,
                                hint: const Text('اختر الفرع', style: TextStyle(fontSize: 16)),
                                onChanged: (String? newValue) {
                                  setState(() => _isLoading = true);
                                  selectedBranch = newValue!;
                                  updateTable(selectedUserType, selectedBranch, "all").then((_) {
                                    setState(() => _isLoading = false);
                                  });
                                },
                                items: branchesList.map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value, style: const TextStyle(fontSize: 16)),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  labelText: 'بحث',
                                  hintText: 'ابحث عن المستخدمين...',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12.0),
                                  ),
                                  prefixIcon: const Icon(Icons.search, size: 24),
                                ),
                                onChanged: (value) {
                                  setState(() => _isLoading = true);
                                  updateTable(selectedUserType, selectedBranch, value).then((_) {
                                    setState(() => _isLoading = false);
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        controller: _scrollController,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          child: Directionality(
                            textDirection: TextDirection.rtl,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: _scrollViewContent,
                            ),
                          ),
                        ),
                      ),
                    ),

                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: FloatingActionButton(
                          backgroundColor: Colors.teal,
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AdminADDLayout(
                                  username: widget.username,
                                  branch: selectedBranch,
                                  userType: selectedUserType,
                                ),
                              ),
                            );
                          },
                          child: const Icon(
                            Icons.add,
                            size: 28,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRadioTile(String label) {
    return RadioListTile(
      title: Text(label),
      value: label,
      groupValue: selectedUserType,
      onChanged: (value) {
        setState(() {
          selectedUserType = value.toString();
          updateTable(selectedUserType, selectedBranch, "all");
        });
      },
    );
  }

Future<void> updateTable(String userType, String branch, String searchValue) async {
  setState(() {
    _isLoading = true;
    _scrollViewContent = [];
  });

  try {
    // Check for internet connectivity before doing any database operations
    var connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      showToast("لا يوجد اتصال بالإنترنت.");
      setState(() => _isLoading = false);
      return;
    }

    // Firestore instance
    firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;

    // User type configuration
    Map<String, dynamic> config = userTypeMapping[userType] ?? {};
    if (config.isEmpty) throw Exception("نوع المستخدم غير معروف: $userType");

    String collectionName = config["collection"];
    List<String> titles = config["titles"];
    List<int> columnWidths = config["columns"];
    bool needsBranch = config["needsBranch"];

    // Add title row
    _scrollViewContent.add(_buildTitleRow(titles, columnWidths));

    int id = 1;
    List<Future<void>> tasks = [];

    if (needsBranch) {
      tasks.add(_addBranchData(userType, firestore1, branch, collectionName, titles, columnWidths, id, searchValue));
    } else {
      tasks.add(_addNonBranchData(userType, firestore1, collectionName, titles, columnWidths, id, searchValue));
    }

    // Run all fetch operations in parallel
    await Future.wait(tasks);

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0); // Reset scroll position
        }
      });
    }
  } catch (e) {
    showToast('حدث خطأ أثناء جلب البيانات: $e');
  }
}
final Map<String, Map<String, dynamic>> userTypeMapping = {
  "الطلاب": {
    "collection": "branches",
    "titles": ["مسح", "تعديل", "الرقم", "الاسم", "الحلقة", "الهاتف", "ذكر/أنثى", "تاريخ الميلاد", "كلمة المرور"],
    "columns": [50, 60, 50, 170, 200, 100, 70, 100, 170],
    "needsBranch": true,
  },
  "الأساتذة": {
    "collection": "branches",
    "titles": ["مسح", "تعديل", "الرقم", "الاسم", "الحقة", "الهاتف", "ذكر/أنثى", "كلمة المرور"],
    "columns": [50, 60, 50, 170, 200, 100, 100, 170],
    "needsBranch": true,
  },
  "المشرفون": {
    "collection": "branches",
    "titles": ["مسح", "الرقم", "الاسم", "الفرع", "الهاتف", "كلمة المرور"],
    "columns": [50, 50, 170, 150, 100, 170],
    "needsBranch": false,
  },
  "المدراء": {
    "collection": "directors",
    "titles": ["مسح", "الرقم", "الاسم", "الهاتف", "كلمة المرور"],
    "columns": [50, 50, 170, 100, 170],
    "needsBranch": false,
  },
  "مسؤول البيانات": {
    "collection": "admin",
    "titles": ["مسح", "الرقم", "الاسم", "الهاتف", "كلمة المرور"],
    "columns": [50, 50, 170, 100, 170],
    "needsBranch": false,
  },
};

  Widget _buildTitleRow(List<String> titles, List<int> columnWidths) {
    return Row(
      children: titles.asMap().entries.map((entry) {
        return Container(
          width: columnWidths[entry.key].toDouble(),
          height: 40,
          padding: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: Colors.teal[700],
            border: Border.all(color: Colors.black),
          ),
          child: Text(
            entry.value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.right,
          ),
        );
      }).toList(),
    );
  }

Future<void> _addBranchData(
  String userType,
  firestore.FirebaseFirestore firestore1,
  String branch,
  String collectionName,
  List<String> titles,
  List<int> columnWidths,
  int id,
  String searchValue,
) async {
  try {
    // Fetch all sections first
    firestore.QuerySnapshot branchDoc = await firestore1
        .collection("branches")
        .doc(branch)
        .collection("sections")
        .get();

    List<Future<void>> tasks = [];

    for (var sectionDoc in branchDoc.docs) {
      String sectionName = sectionDoc.id;

      if (userType == "الطلاب") {
        tasks.add(_processUsers(
          firestore1,
          branch,
          sectionName,
          "students",
          userType,
          id,
          columnWidths,
          searchValue,
        ));
      } else if (userType == "الأساتذة") {
        tasks.add(_processUsers(
          firestore1,
          branch,
          sectionName,
          "teachers",
          userType,
          id,
          columnWidths,
          searchValue,
        ));
      }
    }

    // Run all queries in parallel
    await Future.wait(tasks);
  } catch (e) {
    print("Error fetching data: $e");
  } finally {
    setState(() {
      _isLoading = false;
    });
  }
}

/// **Helper Function to Process Users (Students/Teachers)**
Future<void> _processUsers(
  firestore.FirebaseFirestore firestore1,
  String branch,
  String sectionName,
  String collection,
  String userType,
  int id,
  List<int> columnWidths,
  String searchValue,
) async {
  firestore.QuerySnapshot userSnapshot = await firestore1
      .collection("branches")
      .doc(branch)
      .collection("sections")
      .doc(sectionName)
      .collection(collection)
      .get();

  for (var doc in userSnapshot.docs) {
    Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;

    String name = userData['name'] ?? 'Unknown';
    String phone = userData['phone'] ?? 'N/A';
    String gender = userData['gender'] ?? 'N/A';
    String password = userData['password'] ?? 'N/A';
    String birthday = (collection == "students") ? (userData['birthday'] ?? 'N/A') : 'N/A';

    if (_shouldSkipRow(name, phone, sectionName, searchValue)) continue;

    List<dynamic> rowData = _buildRowData(
      userType,
      id,
      name,
      sectionName,
      phone,
      gender,
      birthday,
      password,
      branch,
    );

    addDataRow(userType, rowData, columnWidths, branch);
    id++;
  }
}




///
  Future<void> _addNonBranchData(String userType, firestore.FirebaseFirestore firestore1, String collectionName, List<String> titles, 
                                List<int> columnWidths, int id, String searchValue) async {

    if (userType != "المشرفون") {
        firestore.QuerySnapshot snapshot = await firestore1
          .collection(collectionName)
          .get();
        for (var doc in snapshot.docs) {
          var userData = doc.data() as Map<String, dynamic>;
          String userName = userData['name'] ?? 'Unknown';
          String userPhone = userData['phone'] ?? 'N/A';
          String userPassword = userData['password'] ?? 'N/A';
          // Filter by search value
          if (_shouldSkipRow(userName, userPhone, '', searchValue)) continue;
          // Prepare row data and add to table
          List<dynamic> rowData = _buildRowData(userType, id, userName, 'N/A', userPhone, 'N/A', 'N/A', userPassword, "N/A");
          
          addDataRow(userType, rowData, columnWidths, "N/A");
          id++;
        }
        
        
        
        }
        else{  // Supervisors
          firestore.QuerySnapshot branchesSnapshot = await firestore1
            .collection("branches")
            .get();

        for (var branchDoc in branchesSnapshot.docs) {
  String branchId = branchDoc.id;

  // Access the 'supervisors' collection directly under each branch
  firestore.QuerySnapshot supervisorsSnapshot = await firestore1
      .collection("branches")
      .doc(branchId)
      .collection("supervisors")
      .get();

  // Iterate through each supervisor in the supervisors collection
  for (var supervisorDoc in supervisorsSnapshot.docs) {
    Map<String, dynamic> supervisorData = supervisorDoc.data() as Map<String, dynamic>;

    String supervisorName = supervisorData['name'] ?? 'Unknown';
    String supervisorPhone = supervisorData['phone'] ?? 'N/A';
    String supervisorPassword = supervisorData['password'] ?? 'N/A';

    // Build and add the row data
    List<dynamic> rowData = _buildRowData(
      userType,
      id,
      supervisorName,
      'N/A', // Branch ID (you can add more specific details if needed)
      supervisorPhone,
      'N/A', // Gender
      'N/A', // Birthday
      supervisorPassword,
      branchId
    );

    addDataRow(userType, rowData, columnWidths, branchId);
    id++;
  }
}


        }


  }

  bool _shouldSkipRow(String userName, String userPhone, String sectionName, String searchValue) {
    return searchValue != "all" && searchValue.isNotEmpty &&
          !userName.contains(searchValue) &&
          !userPhone.contains(searchValue) &&
          !sectionName.contains(searchValue);
  }

  List<dynamic> _buildRowData(String userType, int id, String userName, String sectionName, String userPhone, String userGender, 
                              String userBirthday, String userPassword, String branchName) {
  switch (userType) {
      case "المشرفون":
        return [
          const Icon(Icons.close, color: Colors.red), // Red "X" icon
          id.toString(), // ID
          userName, // Supervisor name
          branchName, // Branch name
          userPhone, // Phone
          userPassword, // Password
        ];

      case "مسؤول البيانات":
      case "المدراء":
        return [
          const Icon(Icons.close, color: Colors.red), // Red "X" icon
          id.toString(), // ID
          userName, // Admin/Director name
          userPhone, // Phone
          userPassword, // Password
        ];

      case "الأساتذة":
        return [
          const Icon(Icons.close, color: Colors.red), // Red "X" icon
          const Icon(Icons.edit, color: Colors.blue), // Edit icon
          id.toString(), 
          userName, 
          sectionName, 
          userPhone, 
          userGender, 
          userPassword,
        ];

      case "الطلاب":
        return [
          const Icon(Icons.close, color: Colors.red), // Red "X" icon
          const Icon(Icons.edit, color: Colors.blue), // Edit icon
          id.toString(), // ID
          userName, // Student name
          sectionName, // Section name
          userPhone, // Phone
          userGender, // Gender
          userBirthday, // Birthday
          userPassword, // Password
        ];

      default:
        throw Exception("Invalid userType: $userType");
    }
  }

  void addDataRow(String userType, List<dynamic> rowData, List<int> columnWidths, String branch) {

    if (rowData.length != columnWidths.length) {
      throw Exception("rowData and columnWidths lengths do not match! rowData: ${rowData.length}, columnWidths: ${columnWidths.length}");
    }
    List<Widget> dataRow = rowData.asMap().entries.map((entry) {
          switch (userType) {
            case "الطلاب":
            case "الأساتذة":
              return _buildDataCell(entry, columnWidths[entry.key], branch, rowData[4], userType, rowData[3], rowData[5], rowData[6], rowData[7]);
            case "المشرفون":
              return _buildDataCell(entry, columnWidths[entry.key], branch, "N/A", userType, rowData[2],rowData[4], "N/A", "N/A");

            default:
              return _buildDataCell(entry, columnWidths[entry.key], branch,"N/A", userType, rowData[2], rowData[3], "N/A", "N/A");
          }

    }).toList();



    setState(() {
      _scrollViewContent.add(Row(children: dataRow));

      // Optionally, add underline after each row
      _scrollViewContent.add(Container(
        height: 1,
        color: Colors.black,
      ));
    });
  }

  Widget _buildDataCell(MapEntry<int, dynamic> entry, int columnWidth, String branch, String section, String userType, String name, 
                        String phone, String gender, String birthday) {
    if (entry.value is Widget) {
      return _buildWidgetCell(entry, columnWidth, branch, section, userType, name, phone, gender, birthday);
    } else {
      return _buildTextCell(entry.value, columnWidth);
    }
  }

  Widget _buildWidgetCell(MapEntry<int, dynamic> entry, int columnWidth, 
                String branch, String section, String userType, String name,
                String phone, String gender, String birthday) {

    return GestureDetector(
      onTap: () {
        if (entry.value is Icon) {
          final Icon icon = entry.value as Icon; // Cast entry.value to Icon
          if (icon.icon == Icons.close) {
            // Action for the "X" icon
            _showConfirmationDialog(
              branch: branch,
              section: section,
              userType: userType,
              name: name,
            );
          } else if (icon.icon == Icons.edit) {
      // Action for the "edit" icon
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EditForm(
                  userType: userType,
                  name: name,
                  section: section,
                  branch: branch,
                  phone: phone,
                  birthday: birthday,
                  gender: gender,
                ),
              ),
            );
          
          }
        }
      },
      child: Container(
        width: columnWidth.toDouble(),
        height: 40,
        padding: const EdgeInsets.all(8.0),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black),
        ),
        child: Center(child: entry.value),
      ),
    );




    
  }

  Widget _buildTextCell(dynamic value, int columnWidth) {
    return Container(
      width: columnWidth.toDouble(),
      height: 40,
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black),
      ),
      child: Text(
        value?.toString() ?? "",
        textAlign: TextAlign.right,
      ),
    );
  }

  /// EDIT & Delete
  void _showConfirmationDialog({
    required String branch,
    required String section,
    required String userType,
    required String name,
  }) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("تأكيد الحذف"),
          content: Text("هل أنت متأكد من أنك تريد حذف $name؟"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Fermer la boîte de dialogue
              },
              child: const Text("لا"),
            ),
            TextButton(
              onPressed: () async {
                // Appeler la fonction de suppression
                await deletePerson(
                  branch: branch,
                  section: section,
                  userType: userType,
                  name: name,
                );
              if (context.mounted) {
                  Navigator.of(context).pop(); // Fermer la boîte de dialogue
                }              },
              child: const Text("نعم"),
            ),
          ],
        );
      },
    );
  }

  Future<void> deletePerson({
    required String branch,
    required String section,
    required String userType,
    required String name,
  }) async {
    final firestore1 = firestore.FirebaseFirestore.instance;

    try {
      switch (userType) {


        case 'المشرفون': // Supervisors
          try {
            // Query the 'supervisors' subcollection under the specific branch
            final supervisorsSnapshot = await firestore.FirebaseFirestore.instance
              .collection('branches')
              .doc(branch)  // Use the specific branch document
              .collection('supervisors')  // Access the 'supervisors' subcollection
              .where('name', isEqualTo: name)  // Find the supervisor by name
              .get();

            if (supervisorsSnapshot.docs.isNotEmpty) {
              // Get the supervisor document to delete
              final supervisorDoc = supervisorsSnapshot.docs.first;
              final supervisorData = supervisorDoc.data();

              // Backup the supervisor data to Realtime Database under branches/branch/supervisors
              await _databaseReference.child('branches')
                .child(branch)  // Branch node in Realtime DB
                .child('supervisors')  // Supervisors node
                .child(name)  // Use supervisor's name as the unique key
                .set({
                  'name': supervisorData['name'],
                  'phone': supervisorData['phone'],
                  'gender': supervisorData['gender'],
                  'password': supervisorData['password'],  // If needed
                  'branch': branch,  // Add branch name for context
                });

              // Delete the supervisor document from Firestore
              await supervisorDoc.reference.delete();

              showToast('تم حفظ المشرف "$name" وحذفه من الفرع "$branch".');
              updateTable(userType, branch, "all");
            } else {
              showToast('لم يتم العثور على المشرف "$name" في الفرع "$branch".');
              }
          } catch (e) {
            debugPrint('Error: $e');
            showToast('حدث خطأ: $e');
          }
          break;

        case 'الأساتذة': // Teachers
              try {
                // Step 1: Query Firestore for the teacher document
                final teacherSnapshot = await firestore.FirebaseFirestore.instance
                    .collection('branches')
                    .doc(branch)
                    .collection('sections')
                    .doc(section)
                    .collection('teachers')
                    .where('name', isEqualTo: name)
                    .get();

                // Step 2: Check if teacher exists
                if (teacherSnapshot.docs.isNotEmpty) {
                  for (var teacherDoc in teacherSnapshot.docs) {
                    final teacherData = teacherDoc.data();

                    // Step 3: Copy teacher data to Realtime Database
                    await _databaseReference
                        .child('branches')
                        .child(branch) // Branch node
                        .child('sections')
                        .child(section) // Section node
                        .child('teachers')
                        .child(teacherDoc.id) // Teacher document ID as key
                        .set({
                      'name': teacherData['name'],
                      'phone': teacherData['phone'],
                      'gender': teacherData['gender'],
                      'password': teacherData['password'], // Add other fields as needed
                    });

                    // Step 4: Remove teacher from Firestore
                    await firestore.FirebaseFirestore.instance
                        .collection('branches')
                        .doc(branch)
                        .collection('sections')
                        .doc(section)
                        .collection('teachers')
                        .doc(teacherDoc.id) // Delete specific document
                        .delete();
                    await firestore.FirebaseFirestore.instance
                        .collection('branches')
                        .doc(branch)
                        .collection('sections')
                        .doc(section)
                        .delete();

                     // Success message
                    showToast('تم نسخ الأستاذ "$name" احتياطيًا إلى قاعدة البيانات');
                    updateTable('teacher', branch, section);
                    return; // Exit after handling the first matching teacher
                  }
                } else {
                    showToast('لم يتم العثور على الأستاذ "$name" في الحلقة "$section" من الفرع "$branch".');
                }
              } catch (e) {
                showToast('حدث خطأ: $e');
              }
            break;      

              
       case 'الطلاب': // Students
  try {
    // Step 1: Query Firestore for the student document
    final studentSnapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
        .collection('students')
        .where('name', isEqualTo: name)
        .get();

    // Step 2: Check if student exists
    if (studentSnapshot.docs.isNotEmpty) {
      for (var studentDoc in studentSnapshot.docs) {
        final studentData = studentDoc.data(); // Retrieve student data

        // Step 3: Copy student data to Realtime Database
        await _databaseReference
            .child('branches')
            .child(branch) // Branch node
            .child('sections')
            .child(section) // Section node
            .child('students')
            .child(studentDoc.id) // Use Firestore document ID as key
            .set({
          'name': studentData['name'],
          'phone': studentData['phone'],
          'gender': studentData['gender'],
          'password': studentData['password'],
          'birthday': studentData['birthday'], // Include birthday field
        });

        // Step 4: Remove student from Firestore
        await firestore.FirebaseFirestore.instance
            .collection('branches')
            .doc(branch)
            .collection('sections')
            .doc(section)
            .collection('students')
            .doc(studentDoc.id) // Delete specific document
            .delete();

        // Success message
        showToast('تم نسخ الطالب "$name" احتياطيًا إلى قاعدة البيانات اللحظية وحذفه.');
        updateTable('student', branch, section);
        return; // Exit after handling the first matching student
      }
    } else {
      // If no matching student is found
      showToast('لم يتم العثور على الطالب "$name" في القسم "$section" من الفرع "$branch".');
    }
  } catch (e) {
    showToast('حدث خطأ: $e');

  }
  break;

        case 'المدراء': // Directors
          final directorsSnapshot = await firestore1.collection('directors').get();
          for (var directorDoc in directorsSnapshot.docs) {
            final directorData = directorDoc.data();

            if (directorData['name'] == name) {
              await directorDoc.reference.delete();
              showToast('تم حذف المدير "$name".');
              updateTable(userType, branch, "all");
              return;
            }
          }
            showToast('لم يتم العثور على المدير "$name".');
          break;

        case 'مسؤول البيانات': // Admin
          final adminSnapshot = await firestore1.collection('admin').get();
          for (var adminDoc in adminSnapshot.docs) {
            final adminData = adminDoc.data();

            if (adminData['name'] == name) {
              await adminDoc.reference.delete();
              showToast('تم حذف المسؤول "$name".');
              updateTable(userType, branch, "all");
              return;
            }
          }
          showToast('المسؤول "$name" غير موجود.');
          break;

        default:
          showToast('نوع المستخدم غير معروف.');
          break;
      }
    } catch (e) {
      showToast('حدث خطأ أثناء حذف $userType $name: $e');
    }
  }

}
