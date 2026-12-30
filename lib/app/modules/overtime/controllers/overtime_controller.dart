import 'package:get/get.dart';
import '../../../data/models/attendance_record.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../employees/controllers/employee_controller.dart';
import '../../settings/controllers/settings_controller.dart';

class OvertimeController extends GetxController {
  final AttendanceController attendanceController = Get.find<AttendanceController>();
  final EmployeeController employeeController = Get.find<EmployeeController>();
  final SettingsController settingsController = Get.find<SettingsController>();

  final Rx<DateTime> month = DateTime(DateTime.now().year, DateTime.now().month, 1).obs;
  final RxnInt filterEmployeeId = RxnInt();
  final RxList<AttendanceRecord> monthRecordsList = <AttendanceRecord>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
    ever(month, (_) => load());
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final records = await attendanceController.getRecordsForMonth(month.value);
      monthRecordsList.assignAll(records);
    } finally {
      isLoading.value = false;
    }
  }

  List<AttendanceRecord> get monthRecords {
    return monthRecordsList.where((r) {
      final matchEmp = filterEmployeeId.value == null || r.employeeId == filterEmployeeId.value;
      return matchEmp && (r.overtimeHours > 0 || r.manualOvertime);
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  double get totalOtHours => monthRecords.fold(0.0, (s, r) => s + r.overtimeHours);

  double get defaultMultiplier => settingsController.settings.value?.defaultOvertimeMultiplier ?? 1.5;

  double multiplierFor(AttendanceRecord r) => r.overtimeRateMultiplier ?? defaultMultiplier;

  double overtimePayFor(AttendanceRecord r) {
    final emp = employeeController.byId(r.employeeId);
    if (emp == null) return 0;
    return r.overtimeHours * emp.hourlyRate * multiplierFor(r);
  }

  double get totalOtPay => monthRecords.fold(0.0, (sum, r) => sum + overtimePayFor(r));

  Future<void> nextMonth() async {
    month.value = DateTime(month.value.year, month.value.month + 1, 1);
  }

  Future<void> prevMonth() async {
    month.value = DateTime(month.value.year, month.value.month - 1, 1);
  }
}
