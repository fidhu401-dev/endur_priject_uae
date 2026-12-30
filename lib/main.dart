import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'app/core/theme/app_theme.dart';
import 'app/core/values/app_constants.dart';
import 'app/data/services/database_service.dart';
import 'app/data/services/repositories.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (fall back to local-only mode if unavailable on this platform)
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization skipped: $e');
  }

  // Initialize SQLite for desktop platforms
  if (!kIsWeb &&
      (Platform.isWindows ||
          Platform.isLinux ||
          Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialize date formatting
  await initializeDateFormatting();

  // Initialize local database
  await DatabaseService.instance.database;

  // Check authentication status
  final signedIn = await AuthService.instance.isSignedIn();

  runApp(
    WorkTrackApp(
      initialRoute: signedIn ? Routes.shell : Routes.login,
    ),
  );
}

class WorkTrackApp extends StatelessWidget {
  final String initialRoute;

  const WorkTrackApp({
    super.key,
    this.initialRoute = Routes.login,
  });

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: initialRoute,
      getPages: AppPages.pages,
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 220),
    );
  }
}
