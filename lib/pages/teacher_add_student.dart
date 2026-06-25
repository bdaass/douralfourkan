import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../common_functions.dart';
import '../student_request_service.dart';
import '../web.dart';

class TeacherAddStudentPage extends StatefulWidget {
  final String teacherName;
  final String branch;
  final String section;

  const TeacherAddStudentPage({
    super.key,
    required this.teacherName,
    required this.branch,
    required this.section,
  });

  @override
  State<TeacherAddStudentPage> createState() => _TeacherAddStudentPageState();
}

class _TeacherAddStudentPageState extends State<TeacherAddStudentPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _birthdayController = TextEditingController();
  String _selectedGender = 'ذكر';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _birthdayController.dispose();
    super.dispose();
  }

  Future<void> _selectBirthday() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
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
      final error = await StudentRequestService.submitAddRequest(
        branch: widget.branch,
        section: widget.section,
        teacherName: widget.teacherName,
        studentName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        birthday: _birthdayController.text.trim(),
        gender: _selectedGender,
      );

      if (error != null) {
        showToast(error);
        return;
      }

      showToast('تم إرسال طلب الإضافة إلى المشرف للموافقة');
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
          title: const Text('إضافة طالب'),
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
                  'سيتم إرسال طلب الإضافة إلى مشرف الفرع للموافقة قبل تسجيل الطالب.',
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
                        'إرسال الطلب للمشرف',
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
