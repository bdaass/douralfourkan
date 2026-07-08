import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'common_functions.dart';
import 'firebase_auth_session.dart';
import 'notification_service.dart';
import 'static_classes.dart';
import 'pages/student_main.dart';
import 'pages/teacher_main.dart';
import 'pages/supervisor_main.dart';
import 'pages/director_main.dart';

/// Saved login from [saveAccountCredentials].
class CachedUserSession {
  final String username;
  final String password;
  final String userType;
  final String branch;
  final String? section;

  const CachedUserSession({
    required this.username,
    required this.password,
    required this.userType,
    required this.branch,
    this.section,
  });

  bool get isAdmin => userType == 'admin';

  bool get hasRoleHome =>
      userType == 'student' ||
      userType == 'teacher' ||
      userType == 'supervisor' ||
      userType == 'director';
}

/// Restores credentials, Firebase Auth, globals, and push registration on startup.
class AppSessionService {
  static CachedUserSession? _active;

  static CachedUserSession? get activeSession => _active;

  static Future<CachedUserSession?> readCachedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('username')?.trim();
    final password = prefs.getString('password')?.trim();
    final userType = prefs.getString('userType')?.trim();
    final branch = prefs.getString('userBranch')?.trim();
    final section = prefs.getString('userSection')?.trim();

    if (username == null ||
        username.isEmpty ||
        password == null ||
        password.isEmpty ||
        userType == null ||
        userType.isEmpty ||
        branch == null ||
        branch.isEmpty) {
      return null;
    }

    return CachedUserSession(
      username: username,
      password: password,
      userType: userType,
      branch: branch,
      section: section?.isNotEmpty == true ? section : null,
    );
  }

  static void applyGlobals(CachedUserSession session) {
    globalcurrentusertype = session.userType;
    globalcurrentusername = session.username;
    globalcurrentuserbranch = session.branch;
    _active = session;
  }

  static void clearActiveSession() {
    _active = null;
    globalcurrentusertype = '';
    globalcurrentusername = '';
    globalcurrentuserbranch = '';
  }

  /// Silent restore on cold start / dashboard open. Does not navigate away.
  static Future<bool> restoreSession({bool bindNotifications = true}) async {
    final session = await readCachedSession();
    if (session == null) {
      clearActiveSession();
      return false;
    }

    applyGlobals(session);

    final hasFirebaseUser = FirebaseAuth.instance.currentUser != null;
    if (!hasFirebaseUser) {
      final result = await FirebaseAuthSession.signIn(
        role: session.userType,
        username: session.username,
        password: session.password,
        branch: session.branch,
        section: session.section,
      );
      if (!result.success) {
        await removeAccountCredentials();
        clearActiveSession();
        return false;
      }
    }

    if (bindNotifications && !session.isAdmin) {
      await NotificationService.bindUser(
        role: session.userType,
        name: session.username,
        branch: session.branch,
        section: session.section,
      );
    }

    return true;
  }

  static Future<void> openRoleHome(
    BuildContext context, {
    bool replace = false,
  }) async {
    final session = _active ?? await readCachedSession();
    if (session == null || !context.mounted) return;

    applyGlobals(session);

    Route<void> routeForSession() {
      switch (session.userType) {
        case 'student':
          return MaterialPageRoute(
            builder: (context) => StudentPage(
              studentName: session.username,
              branch: session.branch,
              initialSection: session.section,
            ),
          );
        case 'teacher':
          return MaterialPageRoute(
            builder: (context) => TeacherPage(
              teacherName: session.username,
              branch: session.branch,
              initialSection: session.section,
            ),
          );
        case 'supervisor':
          return MaterialPageRoute(
            builder: (context) => SupervisorPage(
              supervisorName: session.username,
              branch: session.branch,
            ),
          );
        case 'director':
          return MaterialPageRoute(
            builder: (context) => DirectorPage(
              directorName: session.username,
            ),
          );
        default:
          throw StateError('unsupported role');
      }
    }

    try {
      final route = routeForSession();
      if (replace) {
        await Navigator.pushReplacement(context, route);
      } else {
        await Navigator.push(context, route);
      }
    } on StateError {
      return;
    }
  }
}
