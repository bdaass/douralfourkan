import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;
import '../common_functions.dart';
import '../static_classes.dart';
import '../web.dart';
import '../teacher_session_cache.dart';
import '../notification_service.dart';
import '../student_session_cache.dart';
import '../widget/student_page_layout.dart';
import '../widget/student_topmenu.dart';
import 'modify_password.dart';


class HomeworksPage extends StatefulWidget {
  final Student student;
  final Map<String, dynamic> studentHomeworks;

  const HomeworksPage({
    super.key, // Use super parameter for the key
    required this.student,
    required this.studentHomeworks,
  });

  @override
  HomeworksPageState createState() => HomeworksPageState();
}

class HomeworksPageState extends State<HomeworksPage> {
  late Student student;
  late Map<String, dynamic> studentHomeworks;
  late ScrollController _homeworksscrollcontroller;
  bool _loadingHomeworks = false;


  @override
  void initState() {
    super.initState();
    student = widget.student;
    _homeworksscrollcontroller = ScrollController();
    studentHomeworks = widget.studentHomeworks;
    student.studentHomeworks = studentHomeworks;
    _loadHomeworksIfNeeded();
  }

  Future<void> _loadHomeworksIfNeeded() async {
    if (studentHomeworks.isNotEmpty) return;

    final info = student.studentInfo;
    final section = info['sectionName']?.toString() ?? '';
    final studentId = info['studentID']?.toString() ?? '';
    final studentName = info['studentName']?.toString() ?? '';
    if (section.isEmpty || studentId.isEmpty || studentName.isEmpty) return;

    if (!mounted) return;
    setState(() => _loadingHomeworks = true);

    try {
      final loaded = await fetchAndSaveHomeworks(
        studentname: studentName,
        studentid: studentId,
        sectionName: section,
      );
      if (!mounted) return;
      setState(() {
        studentHomeworks = loaded;
        student.studentHomeworks = loaded;
        _loadingHomeworks = false;
      });

      if (globalcurrentusertype == 'teacher') {
        TeacherSessionCache.patchStudentData(
          globalcurrentuserbranch,
          globalcurrentusername,
          studentId,
          homeworks: loaded,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingHomeworks = false);
        showToast('تعذّر تحميل الواجبات');
      }
    }
  }

  Future<void> _reloadHomeworks({bool showErrors = true}) async {
    final info = student.studentInfo;
    final section = info['sectionName']?.toString() ?? '';
    final studentId = info['studentID']?.toString() ?? '';
    final studentName = info['studentName']?.toString() ?? '';
    if (section.isEmpty || studentId.isEmpty || studentName.isEmpty) return;

    if (!mounted) return;
    setState(() => _loadingHomeworks = true);

    try {
      final loaded = await fetchAndSaveHomeworks(
        studentname: studentName,
        studentid: studentId,
        sectionName: section,
      );
      if (!mounted) return;
      setState(() {
        studentHomeworks = loaded;
        student.studentHomeworks = loaded;
        _loadingHomeworks = false;
      });

      if (globalcurrentusertype == 'teacher') {
        TeacherSessionCache.patchStudentData(
          globalcurrentuserbranch,
          globalcurrentusername,
          studentId,
          homeworks: loaded,
        );
      } else if (globalcurrentusertype == 'student') {
        StudentSessionCache.patchFromStudent(
          globalcurrentuserbranch,
          studentName,
          student,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingHomeworks = false);
      if (showErrors) showToast('تعذّر تحديث الواجبات');
    }
  }

  Future<void> _pullRefresh() async {
    await _reloadHomeworks(showErrors: true);
  }

  @override
  void dispose() {
    _homeworksscrollcontroller.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = StudentPageLayout.of(
      context,
      hasTeacherAction: globalcurrentusertype == 'teacher',
    );

    String teacherName = widget.student.studentInfo["teacherName"] ?? "";
    String section = widget.student.studentInfo["sectionName"] ?? "";

    return ResponsiveScaffold(
      body: WillPopScope(
        onWillPop: () async {
          if (globalcurrentusertype == "student") {
            Navigator.pop(context);
            return false;
          }
          if (globalcurrentusertype == "teacher") {
            Navigator.pop(context);
            return false;
          }
          return true;
        },
        child: Scaffold(
          body: Stack(
            children: [
              Column(
                children: [
                  TopMenu(
                    usertype:
                        globalcurrentusertype == "student" ? "طالب" : "أستاذ",
                    studentName: student.studentInfo['studentName'],
                    teacherName: teacherName,
                    branch: globalcurrentuserbranch,
                    section: section,
                    modifyPassword: modifyPassword,
                    logout: logout,
                    studentID: student.studentInfo["studentID"],
                    showBackArrow: true,
                    showMenu: globalcurrentusertype == "student",
                  ),
                  if (globalcurrentusertype == 'teacher')
                    Padding(
                      padding: layout.pagePadding(vertical: 10),
                      child: layout.constrainContent(
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () async {
                              final added = await _addHomework(context);
                              if (added && mounted) {
                                await _reloadHomeworks(showErrors: false);
                              }
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.teal,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              'إرسال ملاحظة/واجب',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: layout.bodyFontSize(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _pullRefresh,
                      child: Padding(
                        padding: layout.pagePadding(),
                        child: layout.constrainContent(
                          student.studentHomeworks.isEmpty && !_loadingHomeworks
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    SizedBox(
                                      height: layout.contentHeight * 0.5,
                                      child: Center(
                                        child: Text(
                                          'لا توجد واجبات',
                                          style: TextStyle(
                                            fontSize: layout.bodyFontSize(),
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : ListView(
                                  controller: _homeworksscrollcontroller,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.only(bottom: 16),
                                  children:
                                      _buildHomeworkList(context, student),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_loadingHomeworks)
                Container(
                  color: Colors.black26,
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
    );
  }

List<Widget> _buildHomeworkList(BuildContext context, Student student) {
  final layout = StudentPageLayout.of(
    context,
    hasTeacherAction: globalcurrentusertype == 'teacher',
  );
  List<Widget> homeworkWidgets = [];

  // Convert dates to a sorted list (from most recent to oldest)
  List<String> sortedDates = student.studentHomeworks.keys.toList()
    ..sort((a, b) => DateTime.parse(b).compareTo(DateTime.parse(a)));

  // Iterate through sorted dates
  for (String date in sortedDates) {
    var homeworkData = student.studentHomeworks[date];
    
    if (homeworkData is Map<String, dynamic> && homeworkData['homeworks'] is Map<String, dynamic>) {
      Map<String, dynamic> homeworks = homeworkData['homeworks'];
      List<Widget> homeworkDetailsWidgets = [];

      // Iterate over homeworks
      homeworks.forEach((homeworkID, homeworkDetails) {
        String homeworkText = homeworkDetails['homeworkText'] ?? 'No description';

        Widget homeworkWidget = Padding(
          padding: EdgeInsets.symmetric(
            vertical: 6,
            horizontal: layout.isCompact ? 8 : 12,
          ),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 173, 219, 208),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: EdgeInsets.all(layout.isCompact ? 12 : 14),
              child: Text(
                homeworkText,
                style: TextStyle(fontSize: layout.bodyFontSize()),
                textDirection: TextDirection.rtl,
              ),
            ),
          ),
        );

        if (globalcurrentusertype == 'teacher') {
          homeworkWidget = Dismissible(
            key: Key('$date-$homeworkID'),
            direction: DismissDirection.endToStart,
            confirmDismiss: (direction) async {
              final updated = await deleteHomeworkEntry(
                student,
                date: date,
                homeworkId: homeworkID,
              );
              if (!mounted) return false;
              if (updated != null) {
                setState(() {
                  studentHomeworks = updated;
                  student.studentHomeworks = updated;
                });
                return true;
              }
              return false;
            },
            background: Container(
              color: Colors.red,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Icon(Icons.delete, color: Colors.white, size: 30),
                ),
              ),
            ),
            child: homeworkWidget,
          );
        }

        homeworkDetailsWidgets.add(homeworkWidget);
      });

      // Add the card for this date
      homeworkWidgets.add(
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Card(
            margin: const EdgeInsets.only(bottom: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    "${getDayNameInArabic("${date.split('-')[2]}-${date.split('-')[1]}", date.split('-')[0])} - ${date.split('-')[1]} - ${date.split('-')[0]}",
                    style: TextStyle(
                      fontSize: layout.titleFontSize(normal: 17, compact: 15),
                      fontWeight: FontWeight.bold,
                    ),
                    textDirection: TextDirection.rtl,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: homeworkDetailsWidgets,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  return homeworkWidgets;
}

  Future<Map<String, dynamic>?> deleteHomeworkEntry(
    Student targetStudent, {
    required String date,
    required String homeworkId,
  }) async {
    try {
      final databaseReference =
          realtimedatabase.FirebaseDatabase.instance.ref();

      final idParts = homeworkId.split('-');
      final rtDbKey = idParts.length >= 4 ? idParts[3] : homeworkId;

      final path =
          'homeworks/branches/$globalcurrentuserbranch/sections/${targetStudent.studentInfo['sectionName']}/students/${targetStudent.studentInfo['studentID']}/${targetStudent.studentInfo['studentName']}/$date/$rtDbKey';

      await databaseReference.child(path).remove();

      final updatedHomeworks = await fetchAndSaveHomeworks(
        studentid: targetStudent.studentInfo['studentID'],
        studentname: targetStudent.studentInfo['studentName'],
        sectionName: targetStudent.studentInfo['sectionName'],
      );

      showToast('تم مسح الواجب بنجاح');
      return updatedHomeworks;
    } catch (error) {
      showToast('تعذّر حذف الواجب: $error');
      return null;
    }
  }

  Future<bool> _addHomework(BuildContext context) async {
    final texthomeworkController = TextEditingController();

    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('إرسال واجب/ملاحظة جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: texthomeworkController,
                decoration: const InputDecoration(labelText: 'أدخل النص هنا'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final text = texthomeworkController.text.trim();
                if (text.isEmpty) {
                  showToast('أدخل نص الواجب');
                  return;
                }

                final dateOfToday =
                    DateTime.now().toIso8601String().split('T')[0];
                final path =
                    'homeworks/branches/$globalcurrentuserbranch/sections/${student.studentInfo['sectionName']}/students/${student.studentInfo['studentID']}/${student.studentInfo['studentName']}/$dateOfToday';

                try {
                  final databaseReference =
                      realtimedatabase.FirebaseDatabase.instance.ref();
                  final snapshot = await databaseReference.child(path).get();

                  Map<dynamic, dynamic> homeworksForDate = {};
                  if (snapshot.exists) {
                    final value = snapshot.value;
                    if (value is List<Object?>) {
                      for (int i = 0; i < value.length; i++) {
                        if (value[i] != null) {
                          homeworksForDate[i.toString()] = value[i];
                        }
                      }
                    } else if (value is Map<dynamic, dynamic>) {
                      homeworksForDate = value;
                    }
                  }

                  final nextKey = homeworksForDate.isEmpty
                      ? 0
                      : homeworksForDate.keys
                              .map((key) => int.tryParse(key.toString()) ?? 0)
                              .reduce((a, b) => a > b ? a : b) +
                          1;

                  homeworksForDate[nextKey.toString()] = text;
                  await databaseReference.child(path).set(homeworksForDate);

                  final studentName =
                      student.studentInfo['studentName']?.toString() ?? '';
                  final sectionName =
                      student.studentInfo['sectionName']?.toString() ?? '';
                  final teacherName = globalcurrentusername.isNotEmpty
                      ? globalcurrentusername
                      : (student.studentInfo['teacherName']?.toString() ??
                          'الأستاذ');

                  unawaited(NotificationService.notifyHomework(
                    studentName: studentName,
                    branch: globalcurrentuserbranch,
                    section: sectionName,
                    teacherName: teacherName,
                    preview: text,
                    studentId: student.studentInfo['studentID']?.toString(),
                  ));

                  showToast('لقد تم إرسال الواجب بنجاح');
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  showToast('تعذّر إرسال الواجب: $error');
                }
              },
              child: const Text('إرسال'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
          ],
        );
      },
    );

    texthomeworkController.dispose();
    return added == true;
  }

}
