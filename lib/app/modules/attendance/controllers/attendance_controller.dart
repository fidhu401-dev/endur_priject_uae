import 'package:get/get.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/attendance_record.dart';
import '../../../data/models/employee.dart';
import '../../../data/services/calculation_service.dart';
import '../../../data/services/repositories.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../employees/controllers/employee_controller.dart';
import '../../overtime/controllers/overtime_controller.dart';
import '../../reports/controllers/report_controller.dart';
import '../../salary/controllers/salary_controller.dart';
import '../../settings/controllers/settings_controller.dart';

class AttendanceController extends GetxController {
  final AttendanceService _service = AttendanceService();
  final EmployeeController employeeController = Get.find<EmployeeController>();
  final SettingsController settingsController = Get.find<SettingsController>();

  /// Loaded attendance records for the active calendar month (UI focus month).
  final RxList<AttendanceRecord> records = <AttendanceRecord>[].obs;
  final RxBool isLoading = false.obs;
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final Rx<DateTime> calendarMonth = DateTime(DateTime.now().year, DateTime.now().month, 1).obs;
  final RxnInt filterEmployeeId = RxnInt();
  final RxString filterStatus = 'All'.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final monthKey = AppUtils.monthKey(calendarMonth.value);
      final list = await _service.getByMonth(monthKey);
      records.assignAll(list);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> reloadMonth([DateTime? month]) async {
    final target = month ?? calendarMonth.value;
    final monthKey = AppUtils.monthKey(target);
    final list = await _service.getByMonth(monthKey);
    if (AppUtils.monthKey(calendarMonth.value) == monthKey) {
      records.assignAll(list);
    }
    await _refreshDependentControllers(month: DateTime(target.year, target.month, 1));
  }

  Future<void> _refreshDependentControllers({DateTime? month}) async {
    final m = month ?? calendarMonth.value;
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().refreshDashboard();
    }
    if (Get.isRegistered<SalaryController>()) {
      final c = Get.find<SalaryController>();
      if (AppUtils.monthKey(c.month.value) == AppUtils.monthKey(m)) {
        await c.load();
      }
    }
    if (Get.isRegistered<OvertimeController>()) {
      final c = Get.find<OvertimeController>();
      if (AppUtils.monthKey(c.month.value) == AppUtils.monthKey(m)) {
        await c.load();
      }
    }
    if (Get.isRegistered<ReportController>()) {
      await Get.find<ReportController>().refreshPreview();
    }
  }

  List<AttendanceRecord> get filteredRecords {
    final dateKey = AppUtils.dateKey(selectedDate.value);
    return records.where((r) {
      final matchDate = r.date == dateKey;
      final matchEmp = filterEmployeeId.value == null || r.employeeId == filterEmployeeId.value;
      final matchStatus = filterStatus.value == 'All' || r.status == filterStatus.value;
      return matchDate && matchEmp && matchStatus;
    }).toList()
      ..sort((a, b) {
        final ea = employeeController.byId(a.employeeId)?.name ?? '';
        final eb = employeeController.byId(b.employeeId)?.name ?? '';
        return ea.compareTo(eb);
      });
  }

  List<AttendanceRecord> recordsForDay(DateTime day) {
    final key = AppUtils.dateKey(day);
    return records.where((r) => r.date == key).toList();
  }

  List<AttendanceRecord> recordsForEmployeeMonth(int employeeId) {
    final monthKey = AppUtils.monthKey(calendarMonth.value);
    return records.where((r) => r.employeeId == employeeId && r.date.startsWith(monthKey)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  AttendanceRecord? recordForEmployeeOnDate(int employeeId, DateTime date) {
    final key = AppUtils.dateKey(date);
    return records.firstWhereOrNull((r) => r.employeeId == employeeId && r.date == key);
  }

  Future<void> setMonth(DateTime month) async {
    calendarMonth.value = DateTime(month.year, month.month, 1);
    await load();
  }

  Future<void> saveRecord(AttendanceRecord record) async {
    await _service.upsert(record);
    final changedMonth = AppUtils.parseDate(record.date);
    if (changedMonth != null) {
      await reloadMonth(DateTime(changedMonth.year, changedMonth.month, 1));
    } else {
      await load();
    }
  }

  Future<void> deleteRecord(AttendanceRecord record) async {
    if (record.id == null) return;
    await _service.delete(record.id!);
    final changedMonth = AppUtils.parseDate(record.date);
    if (changedMonth != null) {
      await reloadMonth(DateTime(changedMonth.year, changedMonth.month, 1));
    } else {
      await load();
    }
  }

  AppSettings get _settings => settingsController.settings.value ?? AppSettings.defaults();

  AttendanceRecord buildRecord({
    int? id,
    required Employee employee,
    required DateTime date,
    String? checkIn,
    String? checkOut,
    required String requestedStatus,
    String notes = '',
    bool manualOvertime = false,
    double? manualOvertimeHours,
    double? overtimeMultiplier,
    int? sourceLeaveId,
    bool clearSourceLeaveId = false,
  }) {
    final comp = CalculationService.computeAttendance(
      employee: employee,
      date: date,
      checkIn: checkIn,
      checkOut: checkOut,
      requestedStatus: requestedStatus,
      settings: _settings,
      manualOvertime: manualOvertime,
      manualOvertimeHours: manualOvertimeHours,
    );
    return AttendanceRecord(
      id: id,
      employeeId: employee.id!,
      date: AppUtils.dateKey(date),
      checkIn: (checkIn == null || checkIn.isEmpty) ? null : checkIn,
      checkOut: (checkOut == null || checkOut.isEmpty) ? null : checkOut,
      status: comp.status,
      workHours: comp.workHours,
      overtimeHours: manualOvertime ? (manualOvertimeHours ?? 0) : comp.overtimeHours,
      lateMinutes: comp.lateMinutes,
      earlyLeaveMinutes: comp.earlyLeaveMinutes,
      notes: notes,
      manualOvertime: manualOvertime,
      overtimeRateMultiplier: overtimeMultiplier,
      sourceLeaveId: clearSourceLeaveId ? null : sourceLeaveId,
    );
  }

  Map<String, int> daySummary(DateTime day) {
    final list = recordsForDay(day);
    int present = 0, absent = 0, leave = 0, half = 0;
    for (final r in list) {
      switch (r.status) {
        case 'Present':
          present++;
          break;
        case 'Absent':
          absent++;
          break;
        case 'Leave':
          leave++;
          break;
        case 'Half Day':
          half++;
          break;
      }
    }
    return {'present': present, 'absent': absent, 'leave': leave, 'half': half};
  }

  Future<List<AttendanceRecord>> getRecordsForMonth(DateTime month) async {
    return _service.getByMonth(AppUtils.monthKey(month));
  }

  Future<List<AttendanceRecord>> getRecordsForDateRange(DateTime start, DateTime end) async {
    return _service.getByDateRange(AppUtils.dateKey(start), AppUtils.dateKey(end));
  }

  Future<List<AttendanceRecord>> getRecordsForDate(DateTime date) async {
    return _service.getByDate(AppUtils.dateKey(date));
  }
}
