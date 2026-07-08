import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Establishes a Firebase Auth session after username/password login.
/// Required for Firestore rules that allow writes only for staff roles.
class FirebaseAuthSession {
  static Future<bool> signIn({
    required String role,
    required String username,
    required String password,
    required String branch,
    String? section,
  }) async {
    try {
      final callable =
          FirebaseFunctions.instance.httpsCallable('signInWithRole');
      final result = await callable.call<Map<String, dynamic>>({
        'role': role,
        'username': username,
        'password': password,
        'branch': branch,
        if (section != null && section.isNotEmpty) 'section': section,
      });

      final token = result.data['token']?.toString();
      if (token == null || token.isEmpty) return false;

      await FirebaseAuth.instance.signInWithCustomToken(token);
      return true;
    } catch (e, st) {
      debugPrint('FirebaseAuthSession.signIn failed: $e\n$st');
      return false;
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
