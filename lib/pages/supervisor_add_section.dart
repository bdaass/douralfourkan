import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../common_functions.dart';
import '../section_management_service.dart';
import '../web.dart';

class SupervisorAddSectionPage extends StatefulWidget {
  final String branch;
  final String? supervisorId;

  const SupervisorAddSectionPage({
    super.key,
    required this.branch,
    this.supervisorId,
  });

  @override
  State<SupervisorAddSectionPage> createState() =>
      _SupervisorAddSectionPageState();
}

class _SupervisorAddSectionPageState extends State<SupervisorAddSectionPage> {
  final TextEditingController _sectionController = TextEditingController();
  final TextEditingController _teacherController = TextEditingController();
  final TextEditingController _teacherPhoneController = TextEditingController();
  String _selectedGender = 'ذكر';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _sectionController.dispose();
    _teacherController.dispose();
    _teacherPhoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت لإضافة حلقة');
      return;
    }

    final sectionName = _sectionController.text.trim();
    final teacherName = _teacherController.text.trim();
    final teacherPhone = _teacherPhoneController.text.trim();
    if (sectionName.isEmpty) {
      showToast('أدخل اسم الحلقة');
      return;
    }
    if (teacherName.isEmpty) {
      showToast('أدخل اسم المعلم');
      return;
    }
    if (teacherPhone.isEmpty) {
      showToast('أدخل رقم هاتف المعلم');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final result = await SectionManagementService.createSectionWithTeacher(
        branch: widget.branch,
        sectionName: sectionName,
        teacherName: teacherName,
        teacherPhone: teacherPhone,
        teacherGender: _selectedGender,
        supervisorId: widget.supervisorId,
      );

      if (!result.ok) {
        showToast(result.error ?? 'تعذّر إنشاء الحلقة');
        return;
      }

      showToast('تم إنشاء الحلقة وتعيين المعلم بنجاح');
      if (mounted) {
        Navigator.pop(context, {
          'sectionName': result.sectionName,
          'teacherID': result.teacherId,
          'teacherName': result.teacherName,
          'teacherGender': result.teacherGender,
        });
      }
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
          title: const Text('إضافة حلقة'),
          backgroundColor: const Color(0xFF009688),
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _infoTile('الفرع', widget.branch),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF80CBC4)),
                ),
                child: const Text(
                  'كل حلقة جديدة تتطلب تعيين معلم. كلمة مرور المعلم الافتراضية هي اسمه.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, height: 1.5),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _sectionController,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'اسم الحلقة',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _teacherController,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'اسم المعلم',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _teacherPhoneController,
                textAlign: TextAlign.right,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'هاتف المعلم',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: Text(_selectedGender == 'ذكر' ? 'ذكر' : 'أنثى'),
                value: _selectedGender == 'ذكر',
                activeColor: const Color(0xFF009688),
                onChanged: (isMale) {
                  setState(() => _selectedGender = isMale ? 'ذكر' : 'أنثى');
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
                        'إنشاء الحلقة',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.black54,
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
