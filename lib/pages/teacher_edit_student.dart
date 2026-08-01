import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../common_functions.dart';
import '../student_request_service.dart';
import '../web.dart';

class TeacherEditStudentPage extends StatefulWidget {
  final String teacherName;
  final String branch;
  final String section;
  final String studentDocId;
  final String studentName;
  final String phone;
  final String birthday;
  final String gender;

  const TeacherEditStudentPage({
    super.key,
    required this.teacherName,
    required this.branch,
    required this.section,
    required this.studentDocId,
    required this.studentName,
    required this.phone,
    required this.birthday,
    required this.gender,
  });

  @override
  State<TeacherEditStudentPage> createState() => _TeacherEditStudentPageState();
}

class _TeacherEditStudentPageState extends State<TeacherEditStudentPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _birthdayController;
  late final String _oldName;
  late final String _oldPhone;
  late final String _oldBirthday;
  late final String _oldGender;

  late String _selectedGender;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _oldName = widget.studentName;
    _oldPhone = widget.phone;
    _oldBirthday = widget.birthday.replaceAll('/', '-');
    _oldGender = widget.gender;

    _nameController = TextEditingController(text: _oldName);
    _phoneController = TextEditingController(text: _oldPhone);
    _birthdayController = TextEditingController(text: _oldBirthday);
    _selectedGender = _oldGender == 'أنثى' ? 'أنثى' : 'ذكر';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _birthdayController.dispose();
    super.dispose();
  }

  Future<void> _selectBirthday() async {
    final firstDate = DateTime(1900);
    final lastDate = DateTime.now();
    DateTime initialDate = lastDate;
    final parts = _birthdayController.text.split('-');
    if (parts.length == 3) {
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final day = int.tryParse(parts[2]);
      if (year != null && month != null && day != null) {
        initialDate = DateTime(year, month, day);
      }
    }
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('ar'),
    );
    if (picked != null) {
      setState(() {
        _birthdayController.text = '${picked.year}-${picked.month}-${picked.day}';
      });
    }
  }

  Future<void> _submit() async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت لإرسال الطلب');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final error = await StudentRequestService.submitEditRequest(
        branch: widget.branch,
        section: widget.section,
        teacherName: widget.teacherName,
        studentDocId: widget.studentDocId,
        oldName: _oldName,
        newName: _nameController.text.trim(),
        oldPhone: _oldPhone,
        newPhone: _phoneController.text.trim(),
        oldBirthday: _oldBirthday,
        newBirthday: _birthdayController.text.trim(),
        oldGender: _oldGender,
        newGender: _selectedGender,
      );

      if (error != null) {
        showToast(error);
        return;
      }

      showToast('تم إرسال طلب التعديل إلى المشرف للموافقة');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      showToast('حدث خطأ: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      body: Scaffold(
        appBar: AppBar(
          title: const Text('تعديل طالب'),
          backgroundColor: const Color(0xFF009688),
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildInfoTile('الفرع', widget.branch),
              _buildInfoTile('الحلقة', widget.section),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFCC80)),
                ),
                child: const Text(
                  'سيتم إرسال طلب التعديل إلى مشرف الفرع للموافقة قبل تطبيق التغييرات.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, height: 1.5),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'اسم الطالب',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _birthdayController,
                readOnly: true,
                onTap: _selectBirthday,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'تاريخ الميلاد',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: Text(_selectedGender == 'ذكر' ? 'ذكر' : 'أنثى'),
                value: _selectedGender == 'ذكر',
                onChanged: (value) {
                  setState(() => _selectedGender = value ? 'ذكر' : 'أنثى');
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF009688),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'إرسال طلب التعديل للمشرف',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        textAlign: TextAlign.right,
      ),
    );
  }
}
