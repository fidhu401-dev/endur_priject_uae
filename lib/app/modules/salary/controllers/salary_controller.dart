import 'package:get/get.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/attendance_record.dart';
import '../../../data/models/salary_adjustment.dart';
import '../../../data/services/calculation_service.dart';
import '../../../data/services/repositories.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../employees/controllers/employee_controller.dart';
import '../../settings/controllers/settings_controller.dart';

class SalaryRowData {
  final int employeeId;
  final String name;
  final String code;
  final double basicSalary;
  final double hourlyRate;
  final double workHours;
  final double overtimeHours;
  final double overtimePay;
  final double allowance;
  final double deduction;
  final double totalPayable;
  final int presentDays;
  final int halfDays;
  final int absentDays;
  final int leaveDays;

  const SalaryRowData({
    required this.employeeId,
    required this.name,
    required this.code,
    required this.basicSalary,
    required this.hourlyRate,
    required this.workHours,
    required this.overtimeHours,
    required this.overtimePay,
    required this.allowance,
    required this.deduction,
    required this.totalPayable,
    required this.presentDays,
    required this.halfDays,
    required this.absentDays,
    required this.leaveDays,
  });
}

class SalaryController extends GetxController {
  final EmployeeController employeeController = Get.find<EmployeeController>();
  final AttendanceController attendanceController = Get.find<AttendanceController>();
  final SettingsController settingsController = Get.find<SettingsController>();
  final SalaryAdjustmentService _adjustmentService = SalaryAdjustmentService();

  final Rx<DateTime> month = DateTime(DateTime.now().year, DateTime.now().month, 1).obs;
  final RxMap<int, double> allowances = <int, double>{}.obs;
  final RxMap<int, double> deductions = <int, double>{}.obs;
  final RxList<AttendanceRecord> monthRecords = <AttendanceRecord>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
    ever(month, (_) => load());
  }

  AppSettings get _settings => settingsController.settings.value ?? AppSettings.defaults();

  Future<void> load() async {
    isLoading.value = true;
    try {
      final key = AppUtils.monthKey(month.value);
      final results = await Future.wait([
        attendanceController.getRecordsForMonth(month.value),
        _adjustmentService.getByMonth(key),
      ]);
      final records = (results[0] as List<AttendanceRecord>);
      final adjustments = (results[1] as List<SalaryAdjustment>);
      monthRecords.assignAll(records);
      allowances.assignAll({for (final a in adjustments) a.employeeId: a.allowance});
      deductions.assignAll({for (final a in adjustments) a.employeeId: a.deduction});
    } finally {
      isLoading.value = false;
    }
  }

  List<SalaryRowData> get rows {
    final list = <SalaryRowData>[];
    for (final emp in employeeController.employees.where((e) => e.isActive)) {
      final recs = monthRecords.where((r) => r.employeeId == emp.id).toList();
      final allowance = allowances[emp.id] ?? 0;
      final deduction = deductions[emp.id] ?? 0;
      final calc = CalculationService.computeSalary(
        employee: emp,
        monthRecords: recs,
        settings: _settings,
        month: month.value,
        allowance: allowance,
        deduction: deduction,
      );
      list.add(SalaryRowData(
        employeeId: emp.id!,
        name: emp.name,
        code: emp.employeeCode,
        basicSalary: calc.basicSalary,
        hourlyRate: emp.hourlyRate,
        workHours: calc.totalWorkHours,
        overtimeHours: calc.totalOvertimeHours,
        overtimePay: calc.overtimePay,
        allowance: allowance,
        deduction: calc.deduction,
        totalPayable: calc.totalPayable,
        presentDays: calc.presentDays,
        halfDays: calc.halfDays,
        absentDays: calc.absentDays,
        leaveDays: calc.leaveDays,
      ));
    }
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  double get totalBasic => rows.fold(0.0, (s, r) => s + r.basicSalary);
  double get totalOvertime => rows.fold(0.0, (s, r) => s + r.overtimePay);
  double get totalDeductions => rows.fold(0.0, (s, r) => s + r.deduction);
  double get totalPayable => rows.fold(0.0, (s, r) => s + r.totalPayable);

  void prevMonth() => month.value = DateTime(month.value.year, month.value.month - 1, 1);
  void nextMonth() => month.value = DateTime(month.value.year, month.value.month + 1, 1);

  Future<void> setAdjustment(int employeeId, {required double allowance, required double deduction}) async {
    final monthKey = AppUtils.monthKey(month.value);
    await _adjustmentService.upsert(SalaryAdjustment(
      employeeId: employeeId,
      monthKey: monthKey,
      allowance: allowance,
      deduction: deduction,
      updatedAt: DateTime.now().toIso8601String(),
    ));
    allowances[employeeId] = allowance;
    deductions[employeeId] = deduction;
    allowances.refresh();
    deductions.refresh();
  }
}
