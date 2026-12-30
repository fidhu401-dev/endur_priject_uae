import 'dart:io';

import 'package:endur_project_uae/app/core/theme/app_theme.dart';
import 'package:endur_project_uae/app/core/widgets/keyboard_aware_dialog.dart';
import 'package:endur_project_uae/app/data/services/database_service.dart';
import 'package:endur_project_uae/app/data/services/repositories.dart';
import 'package:endur_project_uae/app/modules/attendance/controllers/attendance_controller.dart';
import 'package:endur_project_uae/app/modules/auth/views/login_view.dart';
import 'package:endur_project_uae/app/modules/attendance/views/attendance_view.dart';
import 'package:endur_project_uae/app/modules/dashboard/controllers/dashboard_controller.dart';
import 'package:endur_project_uae/app/modules/dashboard/views/dashboard_view.dart';
import 'package:endur_project_uae/app/modules/employees/controllers/employee_controller.dart';
import 'package:endur_project_uae/app/modules/employees/views/employees_view.dart';
import 'package:endur_project_uae/app/modules/leaves/controllers/leave_controller.dart';
import 'package:endur_project_uae/app/modules/leaves/views/leaves_view.dart';
import 'package:endur_project_uae/app/modules/overtime/controllers/overtime_controller.dart';
import 'package:endur_project_uae/app/modules/overtime/views/overtime_view.dart';
import 'package:endur_project_uae/app/modules/reports/controllers/report_controller.dart';
import 'package:endur_project_uae/app/modules/reports/views/reports_view.dart';
import 'package:endur_project_uae/app/modules/salary/controllers/salary_controller.dart';
import 'package:endur_project_uae/app/modules/salary/views/salary_view.dart';
import 'package:endur_project_uae/app/modules/settings/controllers/settings_controller.dart';
import 'package:endur_project_uae/app/modules/settings/views/settings_view.dart';
import 'package:endur_project_uae/app/modules/shell/controllers/shell_controller.dart';
import 'package:endur_project_uae/app/modules/shell/views/shell_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    // no-op: explicit for clarity
  }

  setUpAll(() async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final tempDir = Directory.systemTemp.createTempSync('worktrack_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      return tempDir.path;
    });
    await initializeDateFormatting();
    await DatabaseService.instance.database;
  });

  test('saved access locks sign in to the first credentials', () async {
    final db = await DatabaseService.instance.database;
    await db.delete('auth');
    final auth = AuthService.instance;

    expect(await auth.hasCredentials(), isFalse);
    expect(await auth.signIn('Admin@Example.com', 'secret123'), AuthResult.created);
    expect(await auth.isSignedIn(), isTrue);

    await auth.signOut();
    expect(await auth.isSignedIn(), isFalse);
    expect(await auth.signIn('admin@example.com', 'wrong'), AuthResult.invalid);
    expect(await auth.signIn('admin@example.com', 'secret123'), AuthResult.signedIn);
    expect(await auth.isSignedIn(), isTrue);
  });

  final pages = <String, Widget Function()>{
    'login': () => const LoginView(),
    'dashboard': () => const DashboardView(),
    'employees': () => const EmployeesView(),
    'attendance': () => const AttendanceView(),
    'overtime': () => const OvertimeView(),
    'salary': () => const SalaryView(),
    'leaves': () => const LeavesView(),
    'reports': () => const ReportsView(),
    'settings': () => const SettingsView(),
    'shell': () => const ShellView(),
  };

  final sizes = <Size>[
    const Size(320, 568),
    const Size(360, 640),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1280, 800),
  ];

  for (final size in sizes) {
    for (final entry in pages.entries) {
      testWidgets('overflow check ${entry.key} at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await tester.runAsync(() async {
          Get.reset();
          final settings = Get.put(SettingsController());
          final employees = Get.put(EmployeeController());
          final attendance = Get.put(AttendanceController());
          final leaves = Get.put(LeaveController());
          Get.put(DashboardController());
          Get.put(OvertimeController());
          Get.put(SalaryController());
          Get.put(ReportController());
          Get.put(ShellController());
          await Future.wait([
            settings.load(),
            employees.loadEmployees(),
            attendance.load(),
            leaves.load(),
          ]);
        });

        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final errors = <String>[];
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details.exceptionAsString());
        };
        addTearDown(() => FlutterError.onError = previous);

        await tester.pumpWidget(GetMaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: entry.value()),
        ));
        await tester.pump(const Duration(milliseconds: 200));
        if (entry.key == 'login') {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
          await tester.pump();
        }

        FlutterError.onError = previous;
        expect(errors, isEmpty, reason: errors.join('\n---\n'));
      });
    }
  }

  testWidgets('KeyboardAwareDialog does not overflow or double-inset when keyboard is open', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.reset);

    final errors = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details.exceptionAsString());
    addTearDown(() => FlutterError.onError = previous);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (_) => KeyboardAwareDialog(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              8,
                              (i) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: TextField(decoration: InputDecoration(labelText: 'Field $i')),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    FlutterError.onError = previous;
    expect(errors, isEmpty, reason: errors.join('\n---\n'));

    final dialogSurfaceRect = tester.getRect(
      find.descendant(of: find.byType(Dialog), matching: find.byType(Material)).first,
    );
    // With 640 height and 280 keyboard inset, dialog surface bottom should be <= 360 (above keyboard)
    // and > 280 (not double-pushed up).
    expect(dialogSurfaceRect.bottom, lessThanOrEqualTo(360));
    expect(dialogSurfaceRect.bottom, greaterThan(280));
  });
}
