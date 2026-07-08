import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'firebase_options.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_session_service.dart';
import 'app_theme.dart';
import 'responsive_layout.dart';
import 'common_functions.dart';
import 'grade_offline_sync.dart';
import 'static_classes.dart';
import 'notification_service.dart';
import 'pages/dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  enableOfflinePersistence();
  GradeOfflineSync.init();
  unawaited(NotificationService.init());
  unawaited(_restoreSessionOnLaunch());

  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
  runApp(const MainApp());
}

Future<void> _restoreSessionOnLaunch() async {
  await AppSessionService.restoreSession();
  NotificationService.tryOpenPendingDestination();
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(AppSessionService.restoreSession());
      unawaited(NotificationService.refreshFromBoundSession());
      unawaited(GradeOfflineSync.syncAll());
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [
        Locale('en'),
        Locale('ar'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light,
      builder: (context, child) {
        final r = AppResponsive.of(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(r.textScale),
          ),
          child: Theme(
            data: AppTheme.lightFor(context),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      home: const DashboardPage(),
    );
  }
}
