import 'package:firebase_database/firebase_database.dart';

/// Saves public contact messages to the same RTDB path as the website form.
class DashboardContactService {
  static Future<String?> submit({
    required String name,
    required String subject,
    required String message,
  }) async {
    final trimmedName = name.trim();
    final trimmedSubject = subject.trim();
    final trimmedMessage = message.trim();

    if (trimmedName.isEmpty || trimmedSubject.isEmpty || trimmedMessage.isEmpty) {
      return 'يرجى تعبئة جميع الحقول';
    }

    try {
      final ref = FirebaseDatabase.instance.ref('contacts');
      final snapshot = await ref.get();
      var maxId = 0;

      if (snapshot.exists) {
        for (final child in snapshot.children) {
          final id = int.tryParse(child.key ?? '');
          if (id != null && id > maxId) maxId = id;
        }
      }

      await ref.child('${maxId + 1}').set({
        'name': trimmedName,
        'subject': trimmedSubject,
        'message': trimmedMessage,
      });
      return null;
    } catch (_) {
      return 'تعذر إرسال الرسالة. حاول مرة أخرى.';
    }
  }
}
