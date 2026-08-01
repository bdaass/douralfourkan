import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../static_classes.dart';
import '../common_functions.dart';
import '../password_reset_service.dart';
import '../section_management_service.dart';
import '../supervisor_session_cache.dart';
import 'supervisor_add_section.dart';
import 'supervisor_detailedsection.dart';
import 'modify_password.dart';
import '../widget/supervisor_topmenu.dart';

class SupSectionsPage extends StatefulWidget {
  final String supervisorName;
  final Supervisor supervisor;
  final String branch;

  const SupSectionsPage({
    super.key,
    required this.supervisorName,
    required this.supervisor,
    required this.branch,
  });

  @override
  _SupSectionsPageState createState() => _SupSectionsPageState();
}

class _SupSectionsPageState extends State<SupSectionsPage> {
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
  String selectedGender = 'all';
  late List<Teacher> _teachers;
  List<Teacher> filteredTeachers = [];
  final ScrollController _scrollController = ScrollController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _teachers = List<Teacher>.from(widget.supervisor.teachersList);
    filteredTeachers = List<Teacher>.from(_teachers);
  }

  Future<void> _initTeacherPassword(Teacher teacher) async {
    final sectionName =
        teacher.teacherInfo['sectionName']?.toString().trim() ?? '';
    final teacherName =
        teacher.teacherInfo['teacherName']?.toString().trim() ?? '';
    if (sectionName.isEmpty || teacherName.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تهيئة كلمة المرور'),
        content: Text(
          'هل تريد تهيئة كلمة مرور المعلم "$teacherName" لتكون نفس اسم المستخدم؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تهيئة'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت لتهيئة كلمة المرور');
      return;
    }

    setState(() => _busy = true);
    try {
      final error = await PasswordResetService.resetTeacherPasswordToUsername(
        branch: widget.branch,
        section: sectionName,
        teacherName: teacherName,
        teacherDocId: teacher.teacherInfo['teacherID']?.toString(),
      );
      if (error != null) {
        showToast(error);
        return;
      }
      showToast('تمت تهيئة كلمة مرور المعلم إلى اسمه');
    } catch (e) {
      showToast('حدث خطأ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _persistTeachers() {
    SupervisorSessionCache.write(
      widget.branch,
      widget.supervisorName,
      {
        'teachersList': _teachers,
        'supervisorInfo': widget.supervisor.supervisorInfo,
      },
    );
  }

  void _applyFilter() {
    setState(() {
      filteredTeachers = _teachers.where((teacher) {
        if (!teacherVisibleForGenderFilter(teacher, selectedGender)) {
          return false;
        }
        final sectionName = teacher.teacherInfo['sectionName'] ?? '';
        final teacherName = teacher.teacherInfo['teacherName'] ?? '';
        return sectionName.contains(searchQuery) ||
            teacherName.contains(searchQuery);
      }).toList();
    });
  }

  Future<void> _openAddSection() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => SupervisorAddSectionPage(
          branch: widget.branch,
          supervisorId:
              widget.supervisor.supervisorInfo['supervisorID']?.toString(),
        ),
      ),
    );
    if (result == null || !mounted) return;

    final newTeacher = Teacher(
      teacherInfo: {
        'teacherID': result['teacherID']?.toString() ?? '',
        'teacherName': result['teacherName']?.toString() ?? '',
        'teacherGender': result['teacherGender']?.toString() ?? 'ذكر',
        'sectionName': result['sectionName']?.toString() ?? '',
      },
      studentsNames: [],
      studentsList: [],
    );

    setState(() {
      _teachers = [..._teachers, newTeacher];
    });
    _persistTeachers();
    _applyFilter();
  }

  Future<void> _confirmDeleteSection(Teacher teacher) async {
    final sectionName =
        teacher.teacherInfo['sectionName']?.toString().trim() ?? '';
    final teacherName =
        teacher.teacherInfo['teacherName']?.toString().trim() ?? '';
    if (sectionName.isEmpty) return;

    final studentCount = teacher.studentsList.length;
    if (studentCount > 0) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('تعذّر الحذف'),
          content: Text(
            'الحلقة "$sectionName" تحتوي على $studentCount طالباً.\n'
            'انقل الطلاب إلى حلقة أخرى ثم أعد المحاولة.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('حسناً'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الحلقة'),
        content: Text(
          'هل تريد حذف الحلقة "$sectionName" والمعلم "$teacherName"؟\n'
          'لا يمكن التراجع عن هذا الإجراء.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت لحذف الحلقة');
      return;
    }

    setState(() => _busy = true);
    try {
      final error = await SectionManagementService.deleteSection(
        branch: widget.branch,
        sectionName: sectionName,
      );
      if (error != null) {
        showToast(error);
        return;
      }

      setState(() {
        _teachers = _teachers
            .where(
              (t) => t.teacherInfo['sectionName']?.toString().trim() != sectionName,
            )
            .toList();
      });
      _persistTeachers();
      _applyFilter();
      showToast('تم حذف الحلقة بنجاح');
    } catch (e) {
      showToast('حدث خطأ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.of(context).pop();
        return false;
      },
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _busy ? null : _openAddSection,
          backgroundColor: const Color(0xFF00796B),
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            'إضافة حلقة',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        body: Stack(
          children: [
            Column(
              children: [
                CustomToolbar(
                  supervisorName: widget.supervisorName,
                  usertype: "supervisor",
                  modifyPassword: (supervisorName) {
                    modifyPassword(context, supervisorName, "section");
                  },
                  logout: (supervisorID) {
                    logout(supervisorID);
                  },
                  showBackArrow: true,
                  onBackPressed: () {
                    Navigator.of(context).pop();
                  },
                  showMenu: false,
                ),
                const SizedBox(height: 10),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 100,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: const Center(
                  child: Text(
                    "الحلقات",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00796B),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 145,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _genderChip('الكل', 'all'),
                    const SizedBox(width: 8),
                    _genderChip('ذكور', 'ذكر'),
                    const SizedBox(width: 8),
                    _genderChip('إناث', 'أنثى'),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 190,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: SizedBox(
                  height: 40.0,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (query) {
                      searchQuery = query;
                      _applyFilter();
                    },
                    decoration: InputDecoration(
                      hintText: "ابحث",
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25.0),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                      filled: true,
                      fillColor: const Color.fromARGB(0, 255, 255, 255),
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 10.0),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 240,
              child: SizedBox(
                height: MediaQuery.of(context).size.height - 240,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 0.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            ...filteredTeachers.map((teacher) {
                              return _sectionCard(teacher);
                            }),
                            const SizedBox(height: 88),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_busy)
              const Positioned.fill(
                child: ColoredBox(
                  color: Color(0x66000000),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF00796B),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(Teacher teacher) {
    final sectionName = teacher.teacherInfo['sectionName']?.toString() ?? 'N/A';
    final teacherName = teacher.teacherInfo['teacherName']?.toString() ?? 'N/A';

    return GestureDetector(
      onTap: () {
        if (teacher.teacherInfo['sectionName'] != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SupDetailedSectionPage(
                supervisorName: widget.supervisorName,
                supervisor: Supervisor(
                  teachersList: _teachers,
                  supervisorInfo: widget.supervisor.supervisorInfo,
                ),
                branch: widget.branch,
                sectionName: teacher.teacherInfo['sectionName'],
                teacherName: teacher.teacherInfo['teacherName'],
                directorName: "",
                usertype: "supervisor",
                genderFilter: selectedGender,
              ),
            ),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12.0),
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 236, 243, 243),
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: const Color.fromARGB(255, 1, 161, 148),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 12.0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      sectionName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color.fromARGB(255, 18, 117, 197),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "اسم المعلم",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black54,
                            ),
                          ),
                          Text(
                            teacherName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "عدد الطلاب",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black54,
                            ),
                          ),
                          Text(
                            teacherStudentCountForGender(
                              teacher,
                              selectedGender,
                            ).toString(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'تهيئة كلمة مرور المعلم',
              onPressed:
                  _busy ? null : () => _initTeacherPassword(teacher),
              icon: const Icon(
                Icons.lock_reset,
                color: Color(0xFF00796B),
              ),
            ),
            IconButton(
              tooltip: 'حذف الحلقة',
              onPressed: _busy ? null : () => _confirmDeleteSection(teacher),
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _genderChip(String label, String value) {
    final selected = selectedGender == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          selectedGender = value;
        });
        _applyFilter();
      },
      selectedColor: const Color(0xFF00796B),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
