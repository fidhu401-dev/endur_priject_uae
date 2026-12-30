import 'package:get/get.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/attendance_record.dart';
import '../../../data/services/calculation_service.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../employees/controllers/employee_controller.dart';
import '../../leaves/controllers/leave_controller.dart';
import '../../settings/controllers/settings_controller.dart';

class DashboardController extends GetxController {
  final EmployeeController employeeController = Get.find<EmployeeController>();
  final AttendanceController attendanceController = Get.find<AttendanceController>();
  final LeaveController leaveController = Get.find<LeaveController>();
  final SettingsController settingsController = Get.find<SettingsController>();

  final RxList<AttendanceRecord> todayRecords = <AttendanceRecord>[].obs;
  final RxList<AttendanceRecord> monthRecords = <AttendanceRecord>[].obs;
  final RxList<AttendanceRecord> recentRecordsList = <AttendanceRecord>[].obs;
  final RxList<MapEntry<String, double>> weeklyTrend = <MapEntry<String, double>>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    refreshDashboard();
  }

  AppSettings get _settings => settingsController.settings.value ?? AppSettings.defaults();

  Future<void> refreshDashboard() async {
    isLoading.value = true;
    try {
      final now = DateTime.now();
      final month = DateTime(now.year, now.month, 1);
      final weekStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
      final weekEnd = DateTime(now.year, now.month, now.day);
      final results = await Future.wait<List<AttendanceRecord>>([
        attendanceController.getRecordsForDate(now),
        attendanceController.getRecordsForMonth(month),
        attendanceController.getRecordsForDateRange(weekStart, weekEnd),
      ]);
      final today = results[0];
      final monthList = results[1];
      final weekList = results[2];

      todayRecords.assignAll(today);
      monthRecords.assignAll(monthList);

      final recent = [...monthList]..sort((a, b) {
        final c = b.date.compareTo(a.date);
        if (c != 0) return c;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
      recentRecordsList.assignAll(recent.take(8));

      final trend = <MapEntry<String, double>>[];
      for (int i = 6; i >= 0; i--) {
        final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
        final key = AppUtils.dateKey(day);
        final count = weekList.where((r) => r.date == key && r.status == 'Present').length;
        trend.add(MapEntry(Formatters.dateShort.format(day), count.toDouble()));
      }
      weeklyTrend.assignAll(trend);
    } finally {
      isLoading.value = false;
    }
  }

  int get totalEmployees => employeeController.employees.where((e) => e.isActive).length;

  int get presentToday => todayRecords.where((r) => r.status == 'Present').length;
  int get absentToday {
    final activeIds = employeeController.employees.where((e) => e.isActive && e.id != null).map((e) => e.id!).toSet();
    final recordedIds = todayRecords.map((r) => r.employeeId).toSet();
    final explicitAbsent = todayRecords.where((r) => r.status == 'Absent').map((r) => r.employeeId).toSet();
    final notMarked = activeIds.difference(recordedIds);
    return explicitAbsent.union(notMarked).length;
  }

  int get onLeaveToday => todayRecords.where((r) => r.status == 'Leave').length;
  int get halfDayToday => todayRecords.where((r) => r.status == 'Half Day').length;

  double get todayOvertimeHours => todayRecords.fold(0.0, (s, r) => s + r.overtimeHours);
  double get todayWorkHours => todayRecords.fold(0.0, (s, r) => s + r.workHours);

  String get monthLabel => Formatters.monthYear.format(DateTime.now());

  double get monthlyOvertimeHours => monthRecords.fold(0.0, (s, r) => s + r.overtimeHours);

  double get monthlyOvertimePay {
    double total = 0;
    for (final r in monthRecords) {
      final emp = employeeController.byId(r.employeeId);
      if (emp == null) continue;
      final mult = r.overtimeRateMultiplier ?? _settings.defaultOvertimeMultiplier;
      total += r.overtimeHours * emp.hourlyRate * mult;
    }
    return total;
  }

  double get monthlyPayrollTotal {
    double total = 0;
    final month = DateTime.now();
    for (final emp in employeeController.employees.where((e) => e.isActive)) {
      final recs = monthRecords.where((r) => r.employeeId == emp.id).toList();
      final calc = CalculationService.computeSalary(employee: emp, monthRecords: recs, settings: _settings, month: month);
      total += calc.totalPayable;
    }
    return total;
  }

  List<MapEntry<String, double>> get weeklyAttendanceTrend => weeklyTrend;

  Map<String, double> get statusBreakdown {
    final month = monthRecords;
    return {
      'Present': month.where((r) => r.status == 'Present').length.toDouble(),
      'Half Day': month.where((r) => r.status == 'Half Day').length.toDouble(),
      'Leave': month.where((r) => r.status == 'Leave').length.toDouble(),
      'Absent': month.where((r) => r.status == 'Absent').length.toDouble(),
    };
  }

  List<AttendanceRecord> get recentRecords => recentRecordsList;
}
