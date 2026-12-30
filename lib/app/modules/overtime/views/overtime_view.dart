import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/summary_card.dart';
import '../../../core/widgets/keyboard_aware_dialog.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../employees/controllers/employee_controller.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/overtime_controller.dart';

class OvertimeView extends GetView<OvertimeController> {
  const OvertimeView({super.key});

  @override
  Widget build(BuildContext context) {
    final empCtrl = Get.find<EmployeeController>();
    final settings = Get.find<SettingsController>();
    return LayoutBuilder(builder: (context, constraints) {
      final pad = constraints.maxWidth < 600 ? 16.0 : 32.0;
      final tableHeight = (constraints.maxHeight * 0.52).clamp(300.0, 720.0);
      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: (constraints.maxHeight - pad * 2).clamp(0.0, double.infinity)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              PageHeader(
                title: 'Overtime Management',
                subtitle: 'Track overtime hours, rates, and payouts by employee and month.',
                trailing: Obx(() => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(onPressed: () => controller.prevMonth(), icon: const Icon(Icons.chevron_left_rounded)),
                          Text(Formatters.monthYear.format(controller.month.value), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          IconButton(onPressed: () => controller.nextMonth(), icon: const Icon(Icons.chevron_right_rounded)),
                        ],
                      ),
                    )),
              ),
              const SizedBox(height: 16),
              Obx(() {
                controller.monthRecordsList.length; empCtrl.employees.length; settings.settings.value;
                final currency = settings.settings.value?.currency ?? 'AED';
                final total = controller.totalOtHours;
                final pay = controller.totalOtPay;
                final items = controller.monthRecords;
                return SummaryGrid(
                  maxColumns: 3,
                  spacing: 14,
                  children: [
                    SummaryCard(title: 'Total OT Hours', value: Formatters.hours(total), icon: Icons.more_time_rounded, color: AppColors.primary, subtitle: 'Selected month'),
                    SummaryCard(title: 'Total OT Pay', value: Formatters.money(pay, currency: currency), icon: Icons.payments_rounded, color: AppColors.success, subtitle: 'Hours x hourly rate x multiplier'),
                    SummaryCard(title: 'OT Records', value: '${items.length}', icon: Icons.list_alt_rounded, color: AppColors.warning, subtitle: 'Entries with overtime'),
                  ],
                );
              }),
              const SizedBox(height: 16),
              SizedBox(
                height: tableHeight,
                child: SectionCard(
                  title: 'Overtime History',
                  expandChild: true,
                  trailing: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Obx(() => DropdownButtonFormField<int?>(
                          initialValue: controller.filterEmployeeId.value,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Filter employee', isDense: true),
                          items: [
                            const DropdownMenuItem<int?>(value: null, child: Text('All employees', overflow: TextOverflow.ellipsis)),
                            ...empCtrl.employees.map((e) => DropdownMenuItem<int?>(value: e.id, child: Text(e.name, overflow: TextOverflow.ellipsis))),
                          ],
                          onChanged: (v) => controller.filterEmployeeId.value = v,
                        )),
                  ),
                  padding: EdgeInsets.zero,
                  child: Obx(() {
                    if (controller.isLoading.value) return const Center(child: CircularProgressIndicator());
                    empCtrl.employees.length; settings.settings.value;
                    final items = controller.monthRecords;
                    final currency = settings.settings.value?.currency ?? 'AED';
                    if (items.isEmpty) {
                      return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No overtime records for this month.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14))));
                    }
                    return SingleChildScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Date')),
                            DataColumn(label: Text('Employee')),
                            DataColumn(label: Text('Work Hours')),
                            DataColumn(label: Text('OT Hours')),
                            DataColumn(label: Text('Rate')),
                            DataColumn(label: Text('Hourly Rate')),
                            DataColumn(label: Text('OT Pay')),
                            DataColumn(label: Text('Source')),
                            DataColumn(label: Text('Action')),
                          ],
                          rows: items.map((r) {
                            final emp = empCtrl.byId(r.employeeId);
                            final mult = controller.multiplierFor(r);
                            final pay = controller.overtimePayFor(r);
                            final date = AppUtils.parseDate(r.date);
                            return DataRow(cells: [
                              DataCell(Text(date != null ? Formatters.date.format(date) : r.date)),
                              DataCell(Text(emp?.name ?? 'Unknown')),
                              DataCell(Text(Formatters.hours(r.workHours))),
                              DataCell(Text(Formatters.hours(r.overtimeHours), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary))),
                              DataCell(Text('x${mult.toStringAsFixed(2)}')),
                              DataCell(Text(Formatters.money(emp?.hourlyRate ?? 0, currency: currency))),
                              DataCell(Text(Formatters.money(pay, currency: currency), style: const TextStyle(fontWeight: FontWeight.w600))),
                              DataCell(Text(r.manualOvertime ? 'Manual' : 'Auto')),
                              DataCell(IconButton(
                                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                                tooltip: 'Adjust in attendance',
                                onPressed: () => _quickAdjust(context, r),
                              )),
                            ]);
                          }).toList(),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _quickAdjust(BuildContext context, dynamic record) async {
    final attCtrl = Get.find<AttendanceController>();
    final settings = Get.find<SettingsController>();
    final empCtrl = Get.find<EmployeeController>();
    final emp = empCtrl.byId(record.employeeId);
    if (emp == null) return;
    final otC = TextEditingController(text: record.overtimeHours.toStringAsFixed(2));
    final multC = TextEditingController(text: (record.overtimeRateMultiplier ?? settings.settings.value?.defaultOvertimeMultiplier ?? 1.5).toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => KeyboardAwareDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: Text('Adjust Overtime', style: TextStyle(fontFamily: AppTheme.serifFamily, fontSize: 20, fontWeight: FontWeight.w600))),
                      IconButton(onPressed: () => Navigator.pop(ctx, false), icon: const Icon(Icons.close)),
                     ],
                   ),
                  Text('${emp.name}  -  ${record.date}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  const SizedBox(height: 12),
                  TextField(controller: otC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Overtime hours')),
                  const SizedBox(height: 10),
                  TextField(controller: multC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Rate multiplier (1, 1.5, 2)')),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                        ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (ok == true) {
      final updated = record.copyWith(
        overtimeHours: double.tryParse(otC.text.trim()) ?? record.overtimeHours,
        overtimeRateMultiplier: double.tryParse(multC.text.trim()),
        manualOvertime: true,
      );
      await attCtrl.saveRecord(updated);
      await controller.load();
      Get.snackbar('Overtime updated', 'Overtime was adjusted for ${emp.name}.', snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    }
  }
}
