import 'package:get/get.dart';
import '../../../core/utils/app_utils.dart';
import '../../../data/models/leave_record.dart';
import '../../../data/services/repositories.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../employees/controllers/employee_controller.dart';

class LeaveController extends GetxController {
  final LeaveService _service = LeaveService();
  final EmployeeController employeeController = Get.find<EmployeeController>();
  final AttendanceController attendanceController = Get.find<AttendanceController>();

  final RxList<LeaveRecord> leaves = <LeaveRecord>[].obs;
  final RxBool isLoading = false.obs;
  final RxString filterType = 'All'.obs;
  final RxnInt filterEmployeeId = RxnInt();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      leaves.assignAll(await _service.getAll());
    } finally {
      isLoading.value = false;
    }
  }

  List<LeaveRecord> get filtered {
    return leaves.where((l) {
      final matchType = filterType.value == 'All' || l.leaveType == filterType.value;
      final matchEmp = filterEmployeeId.value == null || l.employeeId == filterEmployeeId.value;
      return matchType && matchEmp;
    }).toList();
  }

  Future<void> saveLeave(LeaveRecord record) async {
    final start = AppUtils.parseDate(record.startDate);
    final end = AppUtils.parseDate(record.endDate);
    if (start == null || end == null) {
      throw Exception('Invalid leave date range.');
    }
    final from = start.isBefore(end) ? start : end;
    final to = start.isBefore(end) ? end : start;

    final dates = <String>[];
    for (var d = DateTime(from.year, from.month, from.day);
        !d.isAfter(DateTime(to.year, to.month, to.day));
        d = d.add(const Duration(days: 1))) {
      dates.add(AppUtils.dateKey(d));
    }
    final note = record.reason.isNotEmpty
        ? '${record.leaveType} leave: ${record.reason}'
        : '${record.leaveType} leave';

    await _service.saveAndSyncLeave(record: record, leaveDates: dates, leaveNote: note);
    await load();
    // Refresh attendance month views that may be affected.
    await attendanceController.reloadMonth(attendanceController.calendarMonth.value);
    final now = DateTime.now();
    if (AppUtils.monthKey(now) != AppUtils.monthKey(attendanceController.calendarMonth.value)) {
      // Keep dashboard/report month data fresh if they load current month on demand later.
      // (They fetch directly from DB; this is a safe no-op refresh hook.)
    }
  }

  Future<void> deleteLeave(LeaveRecord record) async {
    if (record.id == null) return;
    await _service.deleteAndUnsyncLeave(record.id!);
    await load();
    await attendanceController.reloadMonth(attendanceController.calendarMonth.value);
  }
}
