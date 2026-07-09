import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Result of establishing a Firebase Auth session after username/password login.
class FirebaseAuthSessionResult {
  final bool success;
  final String? errorMessage;
  final String? branch;
  final String? section;
  final String? docId;

  const FirebaseAuthSessionResult._({
    required this.success,
    this.errorMessage,
    this.branch,
    this.section,
    this.docId,
  });

  factory FirebaseAuthSessionResult.ok({
    String? branch,
    String? section,
    String? docId,
  }) =>
      FirebaseAuthSessionResult._(
        success: true,
        branch: branch,
        section: section,
        docId: docId,
      );

  factory FirebaseAuthSessionResult.fail(String message) =>
      FirebaseAuthSessionResult._(success: false, errorMessage: message);
}

/// Establishes a Firebase Auth session after username/password login.
/// Required for Firestore rules that allow writes only for staff roles.
class FirebaseAuthSession {
  static FirebaseFunctions get _functions {
    final app = Firebase.app();
    return FirebaseFunctions.instanceFor(app: app, region: 'us-central1');
  }

  static Future<FirebaseAuthSessionResult> signIn({
    required String role,
    required String username,
    required String password,
    required String branch,
    String? section,
  }) async {
    try {
      final callable = _functions.httpsCallable('signInWithRole');
      final result = await callable.call({
        'role': role,
        'username': username,
        'password': password,
        'branch': branch,
        if (section != null && section.isNotEmpty) 'section': section,
      });

      final raw = result.data;
      if (raw is! Map) {
        return FirebaseAuthSessionResult.fail('استجابة غير صالحة من الخادم');
      }

      final data = Map<String, dynamic>.from(raw);
      final token = data['token']?.toString();
      if (token == null || token.isEmpty) {
        return FirebaseAuthSessionResult.fail('لم يتم استلام رمز الدخول');
      }

      await FirebaseAuth.instance.signInWithCustomToken(token);
      return FirebaseAuthSessionResult.ok(
        branch: data['branch']?.toString(),
        section: data['section']?.toString(),
        docId: data['docId']?.toString(),
      );
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'FirebaseAuthSession.signInWithCustomToken failed: ${e.code} ${e.message}',
      );
      final raw = e.message ?? '';
      if (raw.contains('CONFIGURATION_NOT_FOUND')) {
        return FirebaseAuthSessionResult.fail(
          'يجب تفعيل Authentication من Firebase Console',
        );
      }
      return FirebaseAuthSessionResult.fail('تعذر تأمين جلسة الدخول');
    } on FirebaseFunctionsException catch (e) {
      debugPrint(
        'FirebaseAuthSession.signIn failed: ${e.code} ${e.message} ${e.details}',
      );
      final message = switch (e.code) {
        'not-found' => 'اسم المستخدم غير موجود',
        'permission-denied' => 'كلمة المرور غير صحيحة',
        'invalid-argument' => 'بيانات الدخول غير صالحة',
        'unavailable' => 'الخادم غير متاح — تحقق من الاتصال',
        _ => 'تعذر تأمين جلسة الدخول',
      };
      return FirebaseAuthSessionResult.fail(message);
    } catch (e, st) {
      debugPrint('FirebaseAuthSession.signIn failed: $e\n$st');
      return FirebaseAuthSessionResult.fail('تعذر تأمين جلسة الدخول');
    }
  }

  static Future<void> signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('FirebaseAuthSession.signOut failed: $e');
    }
  }
}
