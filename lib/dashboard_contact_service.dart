import 'package:cloud_firestore/cloud_firestore.dart';

class DashboardContactMessage {
  final String id;
  final String name;
  final String contact;
  final String message;
  final bool read;
  final DateTime? createdAt;

  const DashboardContactMessage({
    required this.id,
    required this.name,
    required this.contact,
    required this.message,
    required this.read,
    this.createdAt,
  });

  factory DashboardContactMessage.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final ts = data['createdAt'];
    return DashboardContactMessage(
      id: doc.id,
      name: data['name']?.toString() ?? '',
      contact: data['contact']?.toString() ?? '',
      message: data['message']?.toString() ?? '',
      read: data['read'] == true,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

/// Public contact form → Firestore; admin reads from dashboard.
class DashboardContactService {
  static const _collection = 'dashboard_messages';

  static Future<String?> submit({
    required String name,
    required String contact,
    required String message,
  }) async {
    final trimmedName = name.trim();
    final trimmedContact = contact.trim();
    final trimmedMessage = message.trim();

    if (trimmedName.isEmpty || trimmedContact.isEmpty || trimmedMessage.isEmpty) {
      return 'يرجى تعبئة جميع الحقول';
    }

    try {
      await FirebaseFirestore.instance.collection(_collection).add({
        'name': trimmedName,
        'contact': trimmedContact,
        'message': trimmedMessage,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return null;
    } catch (_) {
      return 'تعذر إرسال الرسالة. حاول مرة أخرى.';
    }
  }

  static Stream<List<DashboardContactMessage>> watchMessages() {
    return FirebaseFirestore.instance
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map(DashboardContactMessage.fromDoc).toList());
  }

  static Future<void> markRead(String id) async {
    await FirebaseFirestore.instance.collection(_collection).doc(id).update({
      'read': true,
    });
  }

  static Future<void> deleteMessage(String id) async {
    await FirebaseFirestore.instance.collection(_collection).doc(id).delete();
  }
}
