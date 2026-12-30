import 'package:get/get.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/auth/views/signup_view.dart';
import '../modules/attendance/controllers/attendance_controller.dart';
import '../modules/dashboard/controllers/dashboard_controller.dart';
import '../modules/employees/controllers/employee_controller.dart';
import '../modules/leaves/controllers/leave_controller.dart';
import '../modules/overtime/controllers/overtime_controller.dart';
import '../modules/reports/controllers/report_controller.dart';
import '../modules/salary/controllers/salary_controller.dart';
import '../modules/settings/controllers/settings_controller.dart';
import '../modules/shell/controllers/shell_controller.dart';
import '../modules/shell/views/shell_view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage(
      name: Routes.login,
      page: () => const LoginView(),
    ),
    GetPage(
      name: Routes.signup,
      page: () => const SignupView(),
    ),
    GetPage(
      name: Routes.shell,
      page: () => const ShellView(),
      binding: BindingsBuilder(() {
        Get.put(ShellController());
        Get.put(SettingsController(), permanent: true);
        Get.put(EmployeeController(), permanent: true);
        Get.put(AttendanceController(), permanent: true);
        Get.put(LeaveController(), permanent: true);
        Get.put(DashboardController(), permanent: true);
        Get.put(OvertimeController(), permanent: true);
        Get.put(SalaryController(), permanent: true);
        Get.put(ReportController(), permanent: true);
      }),
    ),
  ];
}
