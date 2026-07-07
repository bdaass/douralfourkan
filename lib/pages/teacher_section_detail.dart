import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import '../static_classes.dart';
import '../teacher_session_cache.dart';
import '../web.dart';
import '../widget/teacher_section_panel.dart';
import '../widget/teacher_topmenu.dart';
import 'modify_password.dart';

class TeacherSectionDetailPage extends StatefulWidget {
  final String teacherName;
  final String branch;
  final String section;
  final Teacher teacher;

  const TeacherSectionDetailPage({
    super.key,
    required this.teacherName,
    required this.branch,
    required this.section,
    required this.teacher,
  });

  @override
  State<TeacherSectionDetailPage> createState() =>
      _TeacherSectionDetailPageState();
}

class _TeacherSectionDetailPageState extends State<TeacherSectionDetailPage> {
  late Teacher _teacher;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _teacher = _teacherFromCache() ?? widget.teacher;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSectionData());
  }

  Teacher? _teacherFromCache() {
    final cached = TeacherSessionCache.read(widget.branch, widget.teacherName);
    if (cached == null) return null;
    return Teacher(
      teacherInfo: Map<String, dynamic>.from(cached['teacherInfo'] ?? {}),
      studentsNames: List<String>.from(cached['studentsNames'] ?? []),
      studentsList: List<Student>.from(cached['studentsList'] ?? []),
    );
  }

  List<Student> _existingStudentsForSync() {
    final cached = TeacherSessionCache.read(widget.branch, widget.teacherName);
    if (cached != null) {
      return List<Student>.from(cached['studentsList'] ?? []);
    }
    return _teacher.studentsList;
  }

  Future<void> _loadSectionData() async {
    if (!await hasNetworkConnection()) {
      if (!mounted) return;
      setState(() {
        _teacher = widget.teacher;
        _isLoading = false;
        _error = _teacher.studentsList.isEmpty
            ? 'لا يوجد اتصال بالإنترنت'
            : null;
      });
      if (_error == null) {
        showToast('عرض البيانات المحفوظة — لا يوجد اتصال');
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final teacherInformation = await downloadTeacherDatabase(
        section: widget.section,
        teacherName: widget.teacherName,
        mode: TeacherSyncMode.full,
        existingStudents: _existingStudentsForSync(),
        clearLocal: false,
        showCompletionToast: false,
      );

      if (!mounted) return;

      TeacherSessionCache.write(
        widget.branch,
        widget.teacherName,
        teacherInformation,
      );

      setState(() {
        _teacher = Teacher(
          teacherInfo: Map<String, dynamic>.from(
            teacherInformation['teacherInfo'] ?? {},
          ),
          studentsNames: List<String>.from(
            teacherInformation['studentsNames'] ?? [],
          ),
          studentsList: List<Student>.from(
            teacherInformation['studentsList'] ?? [],
          ),
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'تعذر تحميل بيانات الحلقة: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: Column(
              children: [
                TopMenuTeacher(
                  usertype: 'أستاذ',
                  teacherName: widget.teacherName,
                  section: widget.section,
                  modifyPassword: modifyPassword,
                  logout: logout,
                  teacherID: 'studentid',
                  showBackArrow: true,
                  showMenu: false,
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _loadSectionData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'جدول الحلقة',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDarker,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_teacher.studentsList.length} طالب — الغياب والحفظ والمراجعة',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: Colors.black54),
                          ),
                          const SizedBox(height: 20),
                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          else if (_error != null)
                            Column(
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.red),
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: _loadSectionData,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('إعادة المحاولة'),
                                ),
                              ],
                            )
                          else
                            TeacherSectionPanel(teacher: _teacher),
                        ],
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
}
