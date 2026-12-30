import 'dart:io';
import 'package:excel/excel.dart' hide Border;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/attendance_record.dart';
import '../../../data/models/employee.dart';
import '../../../data/services/calculation_service.dart';
import '../../../data/services/repositories.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../employees/controllers/employee_controller.dart';
import '../../settings/controllers/settings_controller.dart';

class ReportController extends GetxController {
  final EmployeeController employeeController = Get.find<EmployeeController>();
  final AttendanceController attendanceController = Get.find<AttendanceController>();
  final SettingsController settingsController = Get.find<SettingsController>();
  final SalaryAdjustmentService _salaryAdjustmentService = SalaryAdjustmentService();

  final RxString reportType = 'Monthly Attendance'.obs;
  final Rx<DateTime> month = DateTime(DateTime.now().year, DateTime.now().month, 1).obs;
  final Rx<DateTime> rangeStart = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day).obs;
  final Rx<DateTime> rangeEnd = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day).obs;
  final RxnInt employeeId = RxnInt();
  final RxBool isExporting = false.obs;
  final RxBool isLoadingPreview = false.obs;
  final RxList<Map<String, dynamic>> previewRows = <Map<String, dynamic>>[].obs;

  AppSettings get settings => settingsController.settings.value ?? AppSettings.defaults();

  @override
  void onInit() {
    super.onInit();
    refreshPreview();
    ever(reportType, (_) => refreshPreview());
    ever(month, (_) => refreshPreview());
    ever(rangeStart, (_) => refreshPreview());
    ever(rangeEnd, (_) => refreshPreview());
    ever(employeeId, (_) => refreshPreview());
  }

  Future<void> refreshPreview() async {
    isLoadingPreview.value = true;
    try {
      previewRows.assignAll(await buildRows());
    } finally {
      isLoadingPreview.value = false;
    }
  }

  Future<List<AttendanceRecord>> _loadAttendanceForReport() async {
    final type = reportType.value;
    if (_usesMonth(type)) {
      return attendanceController.getRecordsForMonth(month.value);
    }
    final start = DateTime(rangeStart.value.year, rangeStart.value.month, rangeStart.value.day);
    final end = DateTime(rangeEnd.value.year, rangeEnd.value.month, rangeEnd.value.day);
    final normalizedStart = start.isAfter(end) ? end : start;
    final normalizedEnd = start.isAfter(end) ? start : end;
    return attendanceController.getRecordsForDateRange(normalizedStart, normalizedEnd);
  }

  bool _usesMonth(String type) =>
      type == 'Monthly Attendance' || type == 'Monthly Payroll' || type == 'Overtime Report';

  Future<List<Map<String, dynamic>>> buildRows() async {
    final type = reportType.value;
    final allEmployees = employeeController.employees.toList();
    final empMap = {for (final e in allEmployees) e.id: e};
    final rows = <Map<String, dynamic>>[];
    final records = await _loadAttendanceForReport();

    if (type == 'Monthly Payroll') {
      final adjustments = await _salaryAdjustmentService.getByMonth(AppUtils.monthKey(month.value));
      final allowanceByEmp = {for (final a in adjustments) a.employeeId: a.allowance};
      final deductionByEmp = {for (final a in adjustments) a.employeeId: a.deduction};
      for (final emp in allEmployees.where((e) => e.isActive)) {
        if (employeeId.value != null && emp.id != employeeId.value) continue;
        final recs = records.where((r) => r.employeeId == emp.id).toList();
        final allowance = allowanceByEmp[emp.id] ?? 0;
        final deduction = deductionByEmp[emp.id] ?? 0;
        final calc = CalculationService.computeSalary(
          employee: emp,
          monthRecords: recs,
          settings: settings,
          month: month.value,
          allowance: allowance,
          deduction: deduction,
        );
        rows.add({
          'Employee': emp.name,
          'Code': emp.employeeCode,
          'Basic': calc.basicSalary.toStringAsFixed(2),
          'Work Hours': calc.totalWorkHours.toStringAsFixed(2),
          'OT Hours': calc.totalOvertimeHours.toStringAsFixed(2),
          'OT Pay': calc.overtimePay.toStringAsFixed(2),
          'Allowance': allowance.toStringAsFixed(2),
          'Deductions': calc.deduction.toStringAsFixed(2),
          'Net Payable': calc.totalPayable.toStringAsFixed(2),
          'Present': calc.presentDays,
          'Absent': calc.absentDays,
          'Leave': calc.leaveDays,
        });
      }
      rows.sort((a, b) => ('${a['Employee']}').compareTo('${b['Employee']}'));
      return rows;
    }

    Iterable<AttendanceRecord> filtered = records;
    if (employeeId.value != null) {
      filtered = filtered.where((r) => r.employeeId == employeeId.value);
    }
    if (type == 'Overtime Report') {
      filtered = filtered.where((r) => r.overtimeHours > 0 || r.manualOvertime);
    }

    final list = filtered.toList()..sort((a, b) {
      final c = b.date.compareTo(a.date);
      if (c != 0) return c;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });

    for (final r in list) {
      final Employee? emp = empMap[r.employeeId];
      final mult = r.overtimeRateMultiplier ?? settings.defaultOvertimeMultiplier;
      final otPay = r.overtimeHours * (emp?.hourlyRate ?? 0) * mult;
      rows.add({
        'Date': r.date,
        'Employee': emp?.name ?? 'Unknown',
        'Code': emp?.employeeCode ?? '',
        'Status': r.status,
        'Check In': Formatters.displayTime(r.checkIn),
        'Check Out': Formatters.displayTime(r.checkOut),
        'Work Hours': r.workHours.toStringAsFixed(2),
        'OT Hours': r.overtimeHours.toStringAsFixed(2),
        'OT Rate': 'x${mult.toStringAsFixed(2)}',
        'OT Pay': otPay.toStringAsFixed(2),
        'Late (min)': r.lateMinutes,
        'Early (min)': r.earlyLeaveMinutes,
        'Notes': r.notes,
      });
    }
    return rows;
  }

  Future<void> exportPdf() async {
    final rows = await buildRows();
    if (rows.isEmpty) {
      Get.snackbar('No data', 'There is no data to export for the selected filters.', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    isExporting.value = true;
    try {
      final doc = pw.Document();
      final headers = rows.first.keys.toList();
      final data = rows.map((r) => headers.map((h) => '${r[h] ?? ''}').toList()).toList();
      final title = reportType.value;
      final period = _periodLabel();

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => [
            pw.Text(settings.companyName.trim().isEmpty ? AppConstants.appName : settings.companyName, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text(title, style: const pw.TextStyle(fontSize: 13)),
            pw.Text(period, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: headers,
              data: data,
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF1F6FEB)),
              cellStyle: const pw.TextStyle(fontSize: 7),
              cellAlignment: pw.Alignment.centerLeft,
              headerAlignment: pw.Alignment.centerLeft,
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            ),
            pw.SizedBox(height: 10),
            pw.Text('Generated on ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          ],
        ),
      );

      await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: '${_fileBase()}.pdf');
    } finally {
      isExporting.value = false;
    }
  }

  Future<void> exportExcel() async {
    final rows = await buildRows();
    if (rows.isEmpty) {
      Get.snackbar('No data', 'There is no data to export for the selected filters.', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    isExporting.value = true;
    try {
      final excel = Excel.createExcel();
      final sheetName = 'Report';
      final defaultSheet = excel.getDefaultSheet();
      if (defaultSheet != null) {
        excel.rename(defaultSheet, sheetName);
      }
      final sheet = excel[sheetName];
      final headers = rows.first.keys.toList();
      sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
      for (final row in rows) {
        sheet.appendRow(headers.map((h) {
          final v = row[h];
          if (v is int) return IntCellValue(v);
          if (v is double) return DoubleCellValue(v);
          if (v is num) return DoubleCellValue(v.toDouble());
          if (v == null) return TextCellValue('');
          final s = v.toString();
          final asInt = int.tryParse(s);
          if (asInt != null && !s.contains('.')) return IntCellValue(asInt);
          final asDouble = double.tryParse(s);
          if (asDouble != null && s.trim().isNotEmpty) return DoubleCellValue(asDouble);
          return TextCellValue(s);
        }).toList());
      }

      final bytes = excel.encode();
      if (bytes == null) throw Exception('Failed to encode Excel file');
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/${_fileBase()}.xlsx');
      await file.writeAsBytes(bytes, flush: true);
      Get.snackbar('Excel exported', 'Saved to ${file.path}', snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16), duration: const Duration(seconds: 5));
    } catch (e) {
      Get.snackbar('Export failed', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isExporting.value = false;
    }
  }

  String _periodLabel() {
    if (_usesMonth(reportType.value)) {
      return 'Period: ${Formatters.monthYear.format(month.value)}';
    }
    final s = rangeStart.value.isAfter(rangeEnd.value) ? rangeEnd.value : rangeStart.value;
    final e = rangeStart.value.isAfter(rangeEnd.value) ? rangeStart.value : rangeEnd.value;
    return 'Period: ${DateFormat('dd MMM yyyy').format(s)} - ${DateFormat('dd MMM yyyy').format(e)}';
  }

  String _fileBase() {
    final type = reportType.value.toLowerCase().replaceAll(' ', '_');
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    return 'worktrack_${type}_$stamp';
  }
}
