import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/keyboard_aware_dialog.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/leave_record.dart';
import '../../employees/controllers/employee_controller.dart';
import '../controllers/leave_controller.dart';

class LeavesView extends GetView<LeaveController> {
  const LeavesView({super.key});

  @override
  Widget build(BuildContext context) {
    final empCtrl = Get.find<EmployeeController>();
    return LayoutBuilder(builder: (context, constraints) {
      final pad = constraints.maxWidth < 600 ? 16.0 : 32.0;
      final tableHeight = (constraints.maxHeight - 240).clamp(280.0, 760.0);
      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Leave Management',
              subtitle: 'Add and manage employee leaves. Approved leaves are reflected in attendance.',
              trailing: ElevatedButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Leave'),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
                
              ),
              child: Obx(() => Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 260),
                        child: DropdownButtonFormField<int?>(
                          initialValue: controller.filterEmployeeId.value,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Employee', isDense: true),
                          items: [
                            const DropdownMenuItem<int?>(value: null, child: Text('All employees', overflow: TextOverflow.ellipsis)),
                            ...empCtrl.employees.map((e) => DropdownMenuItem<int?>(value: e.id, child: Text(e.name, overflow: TextOverflow.ellipsis))),
                          ],
                          onChanged: (v) => controller.filterEmployeeId.value = v,
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: DropdownButtonFormField<String>(
                          initialValue: controller.filterType.value,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Leave type', isDense: true),
                          items: ['All', ...AppConstants.leaveTypes].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                          onChanged: (v) => controller.filterType.value = v ?? 'All',
                        ),
                      ),
                    ],
                  )),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: tableHeight,
              child: Obx(() {
                if (controller.isLoading.value) return const Center(child: CircularProgressIndicator());
                final items = controller.filtered;
                if (items.isEmpty) {
                  return Center(
                    child: Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                        
                      ),
                      child: const Text('No leave records found.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                    ),
                  );
                }
                return Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                    
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Employee')),
                            DataColumn(label: Text('Type')),
                            DataColumn(label: Text('From')),
                            DataColumn(label: Text('To')),
                            DataColumn(label: Text('Days')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Reason')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: items.map((l) {
                            final emp = empCtrl.byId(l.employeeId);
                            final start = AppUtils.parseDate(l.startDate);
                            final end = AppUtils.parseDate(l.endDate);
                            final days = (start != null && end != null) ? end.difference(start).inDays + 1 : 0;
                            return DataRow(cells: [
                              DataCell(Text(emp?.name ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600))),
                              DataCell(Text(l.leaveType)),
                              DataCell(Text(start != null ? Formatters.date.format(start) : l.startDate)),
                              DataCell(Text(end != null ? Formatters.date.format(end) : l.endDate)),
                              DataCell(Text('$days')),
                              DataCell(StatusChip(label: l.status, color: l.status == 'Approved' ? AppColors.success : (l.status == 'Rejected' ? AppColors.danger : AppColors.warning))),
                              DataCell(SizedBox(width: 220, child: Text(l.reason.isEmpty ? '-' : l.reason, overflow: TextOverflow.ellipsis))),
                              DataCell(Row(children: [
                                IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.primary), onPressed: () => _openForm(context, record: l)),
                                IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.danger), onPressed: () => _confirmDelete(context, l)),
                              ])),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _confirmDelete(BuildContext context, LeaveRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete leave'),
        content: const Text('Delete this leave record? Attendance entries will remain unchanged.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger), onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await controller.deleteLeave(r);
  }

  Future<void> _openForm(BuildContext context, {LeaveRecord? record}) async {
    final empCtrl = Get.find<EmployeeController>();
    final employees = empCtrl.employees.where((e) => e.isActive || e.id == record?.employeeId).toList();
    if (employees.isEmpty) {
      Get.snackbar('No employees', 'Add an employee first.', snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
      return;
    }
    final employeeId = (record?.employeeId ?? employees.first.id!).obs;
    final type = (record?.leaveType ?? AppConstants.leaveTypes.first).obs;
    final status = (record?.status ?? 'Approved').obs;
    final startC = TextEditingController(text: record?.startDate ?? AppUtils.dateKey(DateTime.now()));
    final endC = TextEditingController(text: record?.endDate ?? AppUtils.dateKey(DateTime.now()));
    final reasonC = TextEditingController(text: record?.reason ?? '');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => KeyboardAwareDialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Obx(() => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(child: Text(record == null ? 'Add Leave' : 'Edit Leave', style: const TextStyle(fontFamily: AppTheme.serifFamily, fontSize: 20, fontWeight: FontWeight.w600))),
                          IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                        ]),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<int>(
                          initialValue: employeeId.value,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Employee', prefixIcon: Icon(Icons.person_outline)),
                          items: employees.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (v) => employeeId.value = v ?? employeeId.value,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: type.value,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Leave type', prefixIcon: Icon(Icons.category_outlined)),
                          items: AppConstants.leaveTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                          onChanged: (v) => type.value = v ?? type.value,
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(builder: (context, c) {
                          if (c.maxWidth < 360) {
                            return Column(children: [
                              _dateField(ctx, startC, 'Start date'),
                              const SizedBox(height: 12),
                              _dateField(ctx, endC, 'End date'),
                            ]);
                          }
                          return Row(children: [
                            Expanded(child: _dateField(ctx, startC, 'Start date')),
                            const SizedBox(width: 12),
                            Expanded(child: _dateField(ctx, endC, 'End date')),
                          ]);
                        }),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: status.value,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Status', prefixIcon: Icon(Icons.flag_outlined)),
                          items: const ['Approved', 'Pending', 'Rejected'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                          onChanged: (v) => status.value = v ?? status.value,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: reasonC,
                          maxLines: 2,
                          decoration: const InputDecoration(labelText: 'Reason', prefixIcon: Icon(Icons.notes_outlined)),
                        ),
                        const SizedBox(height: 18),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                              ElevatedButton(
                                onPressed: () async {
                                  if (!formKey.currentState!.validate()) return;
                                  final start = AppUtils.parseDate(startC.text.trim());
                                  final end = AppUtils.parseDate(endC.text.trim());
                                  if (start != null && end != null && end.isBefore(start)) {
                                    Get.snackbar('Invalid dates', 'End date cannot be before start date.', snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
                                    return;
                                  }
                                  final rec = LeaveRecord(
                                    id: record?.id,
                                    employeeId: employeeId.value,
                                    leaveType: type.value,
                                    startDate: startC.text.trim(),
                                    endDate: endC.text.trim(),
                                    reason: reasonC.text.trim(),
                                    status: status.value,
                                  );
                                  await controller.saveLeave(rec);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  Get.snackbar('Leave saved', 'Leave record saved successfully.', snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
                                },
                                child: const Text('Save Leave'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateField(BuildContext context, TextEditingController c, String label) {
    return TextFormField(
      controller: c,
      readOnly: true,
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
      decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.calendar_today_outlined)),
      onTap: () async {
        final initial = AppUtils.parseDate(c.text) ?? DateTime.now();
        final picked = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (picked != null) c.text = AppUtils.dateKey(picked);
      },
    );
  }
}
