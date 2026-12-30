import 'package:flutter_test/flutter_test.dart';
import 'package:endur_project_uae/app/data/models/app_settings.dart';
import 'package:endur_project_uae/app/data/models/attendance_record.dart';
import 'package:endur_project_uae/app/data/models/employee.dart';
import 'package:endur_project_uae/app/data/services/calculation_service.dart';

void main() {
  final settings = AppSettings.defaults();
  final employee = Employee(
    id: 1,
    employeeCode: 'EMP-001',
    name: 'Test',
    phone: '',
    designation: 'Tech',
    joiningDate: '2026-01-01',
    basicSalary: 3000,
    hourlyRate: 20,
    workStart: '09:00',
    workEnd: '18:00',
    breakMinutes: 60,
    isActive: true,
  );

  test('calculates normal day hours and no overtime', () {
    final r = CalculationService.computeAttendance(
      employee: employee,
      date: DateTime(2026, 4, 1),
      checkIn: '09:00',
      checkOut: '18:00',
      requestedStatus: 'Present',
      settings: settings,
    );
    expect(r.workHours, 8.0);
    expect(r.overtimeHours, 0.0);
    expect(r.lateMinutes, 0);
    expect(r.status, 'Present');
  });

  test('calculates overtime and late arrival', () {
    final r = CalculationService.computeAttendance(
      employee: employee,
      date: DateTime(2026, 4, 1),
      checkIn: '09:30',
      checkOut: '20:00',
      requestedStatus: 'Present',
      settings: settings,
    );
    expect(r.workHours, 9.5);
    expect(r.overtimeHours, 1.5);
    expect(r.lateMinutes, 20); // 30 min late minus 10 min grace
    expect(r.status, 'Present');
  });

  test('handles overnight shift', () {
    final nightEmp = employee.copyWith(workStart: '22:00', workEnd: '06:00', breakMinutes: 60);
    final r = CalculationService.computeAttendance(
      employee: nightEmp,
      date: DateTime(2026, 4, 1),
      checkIn: '22:00',
      checkOut: '06:00',
      requestedStatus: 'Present',
      settings: settings,
    );
    expect(r.workHours, 7.0);
    expect(r.overtimeHours, 0.0);
  });

  test('computes monthly salary with overtime and deductions', () {
    final records = <AttendanceRecord>[
      AttendanceRecord(employeeId: 1, date: '2026-04-01', status: 'Present', workHours: 8, overtimeHours: 2, lateMinutes: 0, earlyLeaveMinutes: 0, overtimeRateMultiplier: 1.5),
      AttendanceRecord(employeeId: 1, date: '2026-04-02', status: 'Absent', workHours: 0, overtimeHours: 0, lateMinutes: 0, earlyLeaveMinutes: 0),
      AttendanceRecord(employeeId: 1, date: '2026-04-03', status: 'Half Day', workHours: 4, overtimeHours: 0, lateMinutes: 0, earlyLeaveMinutes: 0),
    ];
    final calc = CalculationService.computeSalary(
      employee: employee,
      monthRecords: records,
      settings: settings,
      month: DateTime(2026, 4, 1),
      allowance: 200,
      deduction: 50,
    );
    expect(calc.presentDays, 1);
    expect(calc.absentDays, 1);
    expect(calc.halfDays, 1);
    expect(calc.totalOvertimeHours, 2.0);
    // OT pay = 2 * 20 * 1.5 = 60
    expect(calc.overtimePay, 60.0);
    expect(calc.allowance, 200.0);
    expect(calc.totalPayable, greaterThan(0));
  });
}
