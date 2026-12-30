import '../models/app_settings.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../../core/utils/app_utils.dart';

class AttendanceComputation {
  final double workHours;
  final double overtimeHours;
  final int lateMinutes;
  final int earlyLeaveMinutes;
  final String status;

  const AttendanceComputation({
    required this.workHours,
    required this.overtimeHours,
    required this.lateMinutes,
    required this.earlyLeaveMinutes,
    required this.status,
  });
}

class SalaryComputation {
  final double basicSalary;
  final double overtimePay;
  final double allowance;
  final double deduction;
  final double totalPayable;
  final int presentDays;
  final int halfDays;
  final int absentDays;
  final int leaveDays;
  final double totalWorkHours;
  final double totalOvertimeHours;

  const SalaryComputation({
    required this.basicSalary,
    required this.overtimePay,
    required this.allowance,
    required this.deduction,
    required this.totalPayable,
    required this.presentDays,
    required this.halfDays,
    required this.absentDays,
    required this.leaveDays,
    required this.totalWorkHours,
    required this.totalOvertimeHours,
  });
}

class CalculationService {
  static int _toMinutes(String value) {
    final v = value.trim();
    final ampm = RegExp(r'^(\d{1,2}):(\d{2})\s*([AaPp][Mm])$').firstMatch(v);
    if (ampm != null) {
      var h = int.tryParse(ampm.group(1)!) ?? 0;
      final m = int.tryParse(ampm.group(2)!) ?? 0;
      final period = ampm.group(3)!.toUpperCase();
      if (h == 12) h = 0;
      if (period == 'PM') h += 12;
      return h * 60 + m;
    }
    final parts = v.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '0') ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1].replaceAll(RegExp(r'[^0-9]'), '') : '0') ?? 0;
    return h * 60 + m;
  }

  static double _round2(double v) => double.parse(v.toStringAsFixed(2));

  static int scheduledMinutesForEmployee(Employee e) {
    final start = _toMinutes(e.workStart);
    var end = _toMinutes(e.workEnd);
    if (end <= start) end += 24 * 60; // overnight
    final raw = end - start - e.breakMinutes;
    return raw < 0 ? 0 : raw;
  }

  static int scheduledMinutesFromSettings(AppSettings s) {
    final start = _toMinutes(s.workStart);
    var end = _toMinutes(s.workEnd);
    if (end <= start) end += 24 * 60;
    final raw = end - start - s.breakMinutes;
    return raw < 0 ? 0 : raw;
  }

  static AttendanceComputation computeAttendance({
    required Employee employee,
    required DateTime date,
    required String? checkIn,
    required String? checkOut,
    required String requestedStatus,
    required AppSettings settings,
    double? manualOvertimeHours,
    bool manualOvertime = false,
  }) {
    // Leave/absent with no times
    if (requestedStatus == 'Leave') {
      return const AttendanceComputation(
        workHours: 0,
        overtimeHours: 0,
        lateMinutes: 0,
        earlyLeaveMinutes: 0,
        status: 'Leave',
      );
    }
    if (requestedStatus == 'Absent') {
      return const AttendanceComputation(
        workHours: 0,
        overtimeHours: 0,
        lateMinutes: 0,
        earlyLeaveMinutes: 0,
        status: 'Absent',
      );
    }

    if (checkIn == null || checkIn.isEmpty || checkOut == null || checkOut.isEmpty) {
      // No times but marked present/half day -> treat as that status with zero hours
      final status = requestedStatus == 'Half Day' ? 'Half Day' : requestedStatus;
      return AttendanceComputation(
        workHours: 0,
        overtimeHours: manualOvertime ? (manualOvertimeHours ?? 0) : 0,
        lateMinutes: 0,
        earlyLeaveMinutes: 0,
        status: status,
      );
    }

    final start = _toMinutes(employee.workStart);
    var end = _toMinutes(employee.workEnd);
    if (end <= start) end += 24 * 60;

    final inMin = _toMinutes(checkIn);
    var outMin = _toMinutes(checkOut);
    // Handle overnight shift checkout (next day)
    if (outMin <= inMin) outMin += 24 * 60;

    var workedMinutes = outMin - inMin - employee.breakMinutes;
    if (workedMinutes < 0) workedMinutes = 0;

    final scheduled = scheduledMinutesForEmployee(employee);
    final lateMinutes = (inMin - start - settings.lateGraceMinutes);
    final late = lateMinutes > 0 ? lateMinutes : 0;
    final early = end > outMin ? (end - outMin) : 0;

    double overtimeHours;
    if (manualOvertime) {
      overtimeHours = manualOvertimeHours ?? 0;
    } else {
      final otMinutes = workedMinutes - scheduled;
      overtimeHours = otMinutes > 0 ? otMinutes / 60.0 : 0.0;
    }

    String status = requestedStatus;
    if (requestedStatus != 'Half Day') {
      // Auto-suggest status based on hours if admin left as Present
      if (workedMinutes == 0) {
        status = 'Absent';
      } else if (scheduled > 0 && workedMinutes < (scheduled * 0.5)) {
        status = 'Half Day';
      } else {
        status = 'Present';
      }
    }

    return AttendanceComputation(
      workHours: _round2(workedMinutes / 60.0),
      overtimeHours: _round2(overtimeHours),
      lateMinutes: late,
      earlyLeaveMinutes: early,
      status: status,
    );
  }

  static double overtimeRateForMultiplier(AppSettings settings, double multiplier) {
    // multiplier itself is the rate (1, 1.5, 2). Settings hold named defaults but we use multiplier directly.
    return multiplier;
  }

  static SalaryComputation computeSalary({
    required Employee employee,
    required List<AttendanceRecord> monthRecords,
    required AppSettings settings,
    required DateTime month,
    double allowance = 0,
    double deduction = 0,
  }) {
    int presentDays = 0;
    int halfDays = 0;
    int absentDays = 0;
    int leaveDays = 0;
    double totalWorkHours = 0;
    double totalOvertimeHours = 0;
    double overtimePay = 0;

    for (final r in monthRecords) {
      totalWorkHours += r.workHours;
      totalOvertimeHours += r.overtimeHours;
      switch (r.status) {
        case 'Present':
          presentDays++;
          break;
        case 'Half Day':
          halfDays++;
          break;
        case 'Absent':
          absentDays++;
          break;
        case 'Leave':
          leaveDays++;
          break;
      }
      final multiplier = r.overtimeRateMultiplier ?? settings.defaultOvertimeMultiplier;
      overtimePay += r.overtimeHours * employee.hourlyRate * multiplier;
    }

    final workingDaysInMonth = _countWorkingDaysInMonth(month, settings.workingDays);
    double basicPay = employee.basicSalary;
    double absenceDeduction = 0;
    if (settings.salaryCalcMode == 'hourly') {
      basicPay = totalWorkHours * employee.hourlyRate;
    } else {
      if (workingDaysInMonth > 0) {
        final perDay = employee.basicSalary / workingDaysInMonth;
        absenceDeduction = (absentDays * perDay) + (halfDays * perDay * 0.5);
        basicPay = employee.basicSalary - absenceDeduction;
        if (basicPay < 0) basicPay = 0;
      }
    }

    final totalDeduction = deduction + absenceDeduction;
    final total = (settings.salaryCalcMode == 'hourly' ? basicPay : (employee.basicSalary - absenceDeduction)) +
        overtimePay + allowance - deduction;
    final normalizedTotal = total < 0 ? 0 : total;

    return SalaryComputation(
      basicSalary: _round2(settings.salaryCalcMode == 'hourly' ? basicPay : employee.basicSalary),
      overtimePay: _round2(overtimePay),
      allowance: _round2(allowance),
      deduction: _round2(totalDeduction),
      totalPayable: _round2(normalizedTotal.toDouble()),
      presentDays: presentDays,
      halfDays: halfDays,
      absentDays: absentDays,
      leaveDays: leaveDays,
      totalWorkHours: _round2(totalWorkHours),
      totalOvertimeHours: _round2(totalOvertimeHours),
    );
  }

  static int _countWorkingDaysInMonth(DateTime month, List<String> workingDays) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0);
    int count = 0;
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      if (workingDays.contains(AppUtils.weekdayName(d))) count++;
    }
    return count;
  }

  static int countWorkingDaysUpTo(DateTime month, DateTime upTo, List<String> workingDays) {
    final start = DateTime(month.year, month.month, 1);
    final end = upTo.isBefore(DateTime(month.year, month.month + 1, 0))
        ? upTo
        : DateTime(month.year, month.month + 1, 0);
    int count = 0;
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      if (workingDays.contains(AppUtils.weekdayName(d))) count++;
    }
    return count;
  }
}
