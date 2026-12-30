import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/summary_card.dart';
import '../../../core/widgets/keyboard_aware_dialog.dart';
import '../../employees/controllers/employee_controller.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/salary_controller.dart';

class SalaryView extends GetView<SalaryController> {
  const SalaryView({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    final empCtrl = Get.find<EmployeeController>();
    return LayoutBuilder(builder: (context, constraints) {
      final pad = constraints.maxWidth < 600 ? 16.0 : 32.0;
      final tableHeight = (constraints.maxHeight * 0.55).clamp(300.0, 720.0);
      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: (constraints.maxHeight - pad * 2).clamp(0.0, double.infinity)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              PageHeader(
                title: 'Salary & Payroll',
                subtitle: 'Monthly salary calculation with overtime, allowances, and deductions.',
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
                          IconButton(onPressed: controller.prevMonth, icon: const Icon(Icons.chevron_left_rounded)),
                          Text(Formatters.monthYear.format(controller.month.value), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          IconButton(onPressed: controller.nextMonth, icon: const Icon(Icons.chevron_right_rounded)),
                        ],
                      ),
                    )),
              ),
              const SizedBox(height: 16),
              Obx(() {
                controller.rows; // reactive
                settings.settings.value;
                empCtrl.employees.length;
                final currency = settings.settings.value?.currency ?? 'AED';
                return SummaryGrid(
                  maxColumns: 4,
                  spacing: 14,
                  children: [
                    SummaryCard(title: 'Basic Salary Total', value: Formatters.money(controller.totalBasic, currency: currency), icon: Icons.account_balance_wallet_outlined, color: AppColors.primary),
                    SummaryCard(title: 'Overtime Pay', value: Formatters.money(controller.totalOvertime, currency: currency), icon: Icons.more_time_rounded, color: AppColors.accent),
                    SummaryCard(title: 'Deductions', value: Formatters.money(controller.totalDeductions, currency: currency), icon: Icons.remove_circle_outline, color: AppColors.danger),
                    SummaryCard(title: 'Total Payable', value: Formatters.money(controller.totalPayable, currency: currency), icon: Icons.payments_rounded, color: AppColors.success),
                  ],
                );
              }),
              const SizedBox(height: 16),
              SizedBox(
                height: tableHeight,
                child: SectionCard(
                  title: 'Monthly Salary Statement',
                  expandChild: true,
                  trailing: const Text('Click a row to set allowance/deduction', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  padding: EdgeInsets.zero,
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final rows = controller.rows;
                    final currency = settings.settings.value?.currency ?? 'AED';
                    if (rows.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No active employees found.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14))));
                    return SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          showCheckboxColumn: false,
                          columns: const [
                            DataColumn(label: Text('Employee')),
                            DataColumn(label: Text('Basic')),
                            DataColumn(label: Text('Work Hrs')),
                            DataColumn(label: Text('OT Hrs')),
                            DataColumn(label: Text('OT Pay')),
                            DataColumn(label: Text('Allowances')),
                            DataColumn(label: Text('Deductions')),
                            DataColumn(label: Text('Net Payable')),
                            DataColumn(label: Text('Days (P/H/A/L)')),
                          ],
                          rows: rows.map((r) => DataRow(
                            onSelectChanged: (_) => _editAdjustments(context, r),
                            cells: [
                              DataCell(Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                                Text(r.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text(r.code, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              ])),
                              DataCell(Text(Formatters.money(r.basicSalary, currency: currency))),
                              DataCell(Text(Formatters.hours(r.workHours))),
                              DataCell(Text(Formatters.hours(r.overtimeHours))),
                              DataCell(Text(Formatters.money(r.overtimePay, currency: currency))),
                              DataCell(Text(Formatters.money(r.allowance, currency: currency))),
                              DataCell(Text(Formatters.money(r.deduction, currency: currency), style: const TextStyle(color: AppColors.danger))),
                              DataCell(Text(Formatters.money(r.totalPayable, currency: currency), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.success))),
                              DataCell(Text('${r.presentDays}/${r.halfDays}/${r.absentDays}/${r.leaveDays}')),
                            ],
                          )).toList(),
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

  Future<void> _editAdjustments(BuildContext context, SalaryRowData row) async {
    final allowanceC = TextEditingController(text: row.allowance.toStringAsFixed(2));
    final deductionC = TextEditingController(text: (controller.deductions[row.employeeId] ?? 0).toStringAsFixed(2));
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
                      Expanded(child: Text('Adjustments - ${row.name}', style: const TextStyle(fontFamily: AppTheme.serifFamily, fontSize: 20, fontWeight: FontWeight.w600))),
                      IconButton(onPressed: () => Navigator.pop(ctx, false), icon: const Icon(Icons.close)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: allowanceC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Allowance', prefixIcon: Icon(Icons.add_circle_outline))),
                  const SizedBox(height: 10),
                  TextField(controller: deductionC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Additional deduction', prefixIcon: Icon(Icons.remove_circle_outline))),
                  const SizedBox(height: 8),
                  const Text('Absence/half-day deduction is calculated automatically based on settings.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                        ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Apply')),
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
      await controller.setAdjustment(
        row.employeeId,
        allowance: double.tryParse(allowanceC.text.trim()) ?? 0,
        deduction: double.tryParse(deductionC.text.trim()) ?? 0,
      );
      Get.snackbar('Saved', 'Salary adjustment saved for this month.', snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    }
  }
}
