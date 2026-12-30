import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/section_card.dart';
import '../../employees/controllers/employee_controller.dart';
import '../controllers/report_controller.dart';

class ReportsView extends GetView<ReportController> {
  const ReportsView({super.key});

  @override
  Widget build(BuildContext context) {
    final empCtrl = Get.find<EmployeeController>();
    return LayoutBuilder(builder: (context, constraints) {
      final pad = constraints.maxWidth < 600 ? 16.0 : 32.0;
      final tableHeight = (constraints.maxHeight * 0.52).clamp(280.0, 720.0);
      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Reports',
              subtitle: 'Generate attendance, overtime, and payroll reports. Export to PDF or Excel.',
              trailing: Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  Obx(() => OutlinedButton.icon(
                        onPressed: controller.isExporting.value ? null : controller.exportExcel,
                        icon: const Icon(Icons.table_view_outlined, size: 18),
                        label: const Text('Export Excel'),
                      )),
                  Obx(() => ElevatedButton.icon(
                        onPressed: controller.isExporting.value ? null : controller.exportPdf,
                        icon: controller.isExporting.value
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                        label: const Text('Export PDF'),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Report Filters',
              icon: Icons.filter_alt_outlined,
              child: Obx(() => Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 240),
                        child: DropdownButtonFormField<String>(
                          initialValue: controller.reportType.value,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Report type'),
                          items: const [
                            'Daily Attendance',
                            'Weekly Attendance',
                            'Monthly Attendance',
                            'Employee-wise Attendance',
                            'Overtime Report',
                            'Monthly Payroll',
                          ].map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            controller.reportType.value = v;
                            final now = DateTime.now();
                            if (v == 'Daily Attendance') {
                              controller.rangeStart.value = DateTime(now.year, now.month, now.day);
                              controller.rangeEnd.value = controller.rangeStart.value;
                            } else if (v == 'Weekly Attendance') {
                              final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
                              controller.rangeStart.value = start;
                              controller.rangeEnd.value = start.add(const Duration(days: 6));
                            }
                          },
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 240),
                        child: DropdownButtonFormField<int?>(
                          initialValue: controller.employeeId.value,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Employee'),
                          items: [
                            const DropdownMenuItem<int?>(value: null, child: Text('All employees', overflow: TextOverflow.ellipsis)),
                            ...empCtrl.employees.map((e) => DropdownMenuItem<int?>(value: e.id, child: Text(e.name, overflow: TextOverflow.ellipsis))),
                          ],
                          onChanged: (v) => controller.employeeId.value = v,
                        ),
                      ),
                      if (_usesMonth(controller.reportType.value))
                        _monthPicker(context)
                      else ...[
                        _datePicker(context, 'Start date', controller.rangeStart),
                        _datePicker(context, 'End date', controller.rangeEnd),
                      ],
                    ],
                  )),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: tableHeight,
              child: SectionCard(
                title: 'Report Preview',
                icon: Icons.table_chart_outlined,
                expandChild: true,
                trailing: Obx(() {
                  final count = controller.previewRows.length;
                  final loading = controller.isLoadingPreview.value;
                  return Text(loading ? 'Loading...' : '$count rows', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12));
                }),
                padding: EdgeInsets.zero,
                child: Obx(() {
                  if (controller.isLoadingPreview.value) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final rows = controller.previewRows;
                  if (rows.isEmpty) {
                    return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No data for the selected filters.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14))));
                  }
                  final headers = rows.first.keys.toList();
                  return SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: headers.map((h) => DataColumn(label: Text(h))).toList(),
                        rows: rows.map((r) => DataRow(cells: headers.map((h) => DataCell(Text('${r[h] ?? ''}'))).toList())).toList(),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      );
    });
  }

  bool _usesMonth(String type) =>
      type == 'Monthly Attendance' || type == 'Monthly Payroll' || type == 'Overtime Report';

  Widget _monthPicker(BuildContext context) {
    return Obx(() => InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: controller.month.value,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              helpText: 'Select any day in month',
            );
            if (picked != null) controller.month.value = DateTime(picked.year, picked.month, 1);
          },
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 220),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(border: Border.all(color: AppColors.borderLight), borderRadius: BorderRadius.circular(6), color: AppColors.surface),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.calendar_month_outlined, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Flexible(child: Text(Formatters.monthYear.format(controller.month.value), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ));
  }

  Widget _datePicker(BuildContext context, String label, Rx<DateTime> value) {
    return Obx(() => InkWell(
          onTap: () async {
            final picked = await showDatePicker(context: context, initialDate: value.value, firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (picked != null) value.value = DateTime(picked.year, picked.month, picked.day);
          },
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(border: Border.all(color: AppColors.borderLight), borderRadius: BorderRadius.circular(6), color: AppColors.surface),
            child: Row(children: [
              const Icon(Icons.date_range_outlined, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                Text(Formatters.date.format(value.value), style: const TextStyle(fontSize: 13)),
              ])),
            ]),
          ),
        ));
  }
}
