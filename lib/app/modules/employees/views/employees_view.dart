import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/keyboard_aware_dialog.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/employee.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/employee_controller.dart';

class EmployeesView extends GetView<EmployeeController> {
  const EmployeesView({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final pad = constraints.maxWidth < 600 ? 16.0 : 32.0;
      final tableHeight = (constraints.maxHeight - 230).clamp(280.0, 760.0);
      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Employees',
              subtitle: 'Manage employee records, work schedules, and pay rates.',
              trailing: ElevatedButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Employee'),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
                
              ),
              child: LayoutBuilder(builder: (context, c) {
                final searchField = TextField(
                  onChanged: (v) => controller.search.value = v,
                  decoration: const InputDecoration(
                    hintText: 'Search by name, code, designation, phone...',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                );
                final countBadge = Obx(() => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${controller.filtered.length} employees',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ));
                if (c.maxWidth < 460) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      searchField,
                      const SizedBox(height: 10),
                      countBadge,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 12),
                    countBadge,
                  ],
                );
              }),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: tableHeight,
              child: Obx(() {
                if (controller.isLoading.value) return const Center(child: CircularProgressIndicator());
                final items = controller.filtered;
                if (items.isEmpty) {
                  return _emptyState(context);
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
                          columnSpacing: 24,
                          horizontalMargin: 16,
                          columns: const [
                            DataColumn(label: Text('Employee')),
                            DataColumn(label: Text('Designation')),
                            DataColumn(label: Text('Phone')),
                            DataColumn(label: Text('Basic Salary')),
                            DataColumn(label: Text('Hourly Rate')),
                            DataColumn(label: Text('Schedule')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: items.map((e) => _row(context, e)).toList(),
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

  DataRow _row(BuildContext context, Employee e) {
    return DataRow(cells: [
      DataCell(Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Text(_initials(e.name), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(e.employeeCode, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ],
          ),
        ],
      )),
      DataCell(Text(e.designation.isEmpty ? '-' : e.designation)),
      DataCell(Text(e.phone.isEmpty ? '-' : e.phone)),
      DataCell(Text(Formatters.money(e.basicSalary))),
      DataCell(Text(Formatters.money(e.hourlyRate))),
      DataCell(Text('${Formatters.displayTime(e.workStart)} - ${Formatters.displayTime(e.workEnd)}\nBreak ${e.breakMinutes}m', style: const TextStyle(fontSize: 12))),
      DataCell(StatusChip(label: e.isActive ? 'Active' : 'Inactive')),
      DataCell(Row(
        children: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
            onPressed: () => _openForm(context, employee: e),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            onPressed: () => _confirmDelete(context, e),
          ),
        ],
      )),
    ]);
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.borderLight)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 56, color: AppColors.textSecondary.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            const Text('No employees found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Add your first employee to start tracking attendance.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            const SizedBox(height: 16),
            ElevatedButton.icon(onPressed: () => _openForm(context), icon: const Icon(Icons.add), label: const Text('Add Employee')),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Employee e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete employee'),
        content: Text('Delete ${e.name}? This will also remove their attendance and leave records.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await controller.deleteEmployee(e);
  }

  Future<void> _openForm(BuildContext context, {Employee? employee}) async {
    final settings = Get.find<SettingsController>().settings.value;
    final code = employee?.employeeCode ?? await controller.nextCode();
    if (!context.mounted) return;
    final codeC = TextEditingController(text: code);
    final nameC = TextEditingController(text: employee?.name ?? '');
    final phoneC = TextEditingController(text: employee?.phone ?? '');
    final designationC = TextEditingController(text: employee?.designation ?? '');
    final joiningC = TextEditingController(text: employee?.joiningDate ?? AppUtils.dateKey(DateTime.now()));
    final salaryC = TextEditingController(text: employee?.basicSalary.toStringAsFixed(0) ?? '');
    final hourlyC = TextEditingController(text: employee?.hourlyRate.toStringAsFixed(0) ?? '');
    final workStartC = TextEditingController(text: Formatters.displayTime(employee?.workStart ?? settings?.workStart ?? '09:00'));
    final workEndC = TextEditingController(text: Formatters.displayTime(employee?.workEnd ?? settings?.workEnd ?? '18:00'));
    final breakC = TextEditingController(text: (employee?.breakMinutes ?? settings?.breakMinutes ?? 60).toString());
    final isActive = (employee?.isActive ?? true).obs;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => KeyboardAwareDialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(employee == null ? 'Add Employee' : 'Edit Employee', style: const TextStyle(fontFamily: AppTheme.serifFamily, fontSize: 20, fontWeight: FontWeight.w600))),
                        IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text('Enter employee details, schedule, and pay configuration.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                    const SizedBox(height: 18),
                    _grid(context, [
                      _tf(codeC, 'Employee ID / Code', Icons.badge_outlined, validator: _req),
                      _tf(nameC, 'Full name', Icons.person_outline, validator: _req),
                      _tf(phoneC, 'Phone number', Icons.phone_outlined),
                      _tf(designationC, 'Designation', Icons.work_outline),
                      _dateField(ctx, joiningC, 'Joining date'),
                      _tf(salaryC, 'Basic salary (monthly)', Icons.payments_outlined, keyboard: TextInputType.number, validator: _numReq),
                      _tf(hourlyC, 'Hourly rate', Icons.attach_money, keyboard: TextInputType.number, validator: _numReq),
                      _timeField(ctx, workStartC, 'Work start'),
                      _timeField(ctx, workEndC, 'Work end'),
                      _tf(breakC, 'Break (minutes)', Icons.coffee_outlined, keyboard: TextInputType.number, validator: _numReq),
                    ]),
                    const SizedBox(height: 8),
                    Obx(() => SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: isActive.value,
                          onChanged: (v) => isActive.value = v,
                          title: const Text('Active employee'),
                          subtitle: const Text('Inactive employees are hidden from quick selection.'),
                        )),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                          ElevatedButton.icon(
                            onPressed: () async {
                              if (!formKey.currentState!.validate()) return;
                              final emp = Employee(
                                id: employee?.id,
                                employeeCode: codeC.text.trim(),
                                name: nameC.text.trim(),
                                phone: phoneC.text.trim(),
                                designation: designationC.text.trim(),
                                joiningDate: joiningC.text.trim(),
                                basicSalary: double.tryParse(salaryC.text.trim()) ?? 0,
                                hourlyRate: double.tryParse(hourlyC.text.trim()) ?? 0,
                                workStart: workStartC.text.trim(),
                                workEnd: workEndC.text.trim(),
                                breakMinutes: int.tryParse(breakC.text.trim()) ?? 60,
                                isActive: isActive.value,
                              );
                              await controller.saveEmployee(emp);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: Text(employee == null ? 'Add Employee' : 'Save Changes'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, List<Widget> children) {
    return LayoutBuilder(builder: (context, c) {
      final twoCol = c.maxWidth > 560;
      if (!twoCol) {
        return Column(children: children.map((e) => Padding(padding: const EdgeInsets.only(bottom: 12), child: e)).toList());
      }
      final rows = <Widget>[];
      for (int i = 0; i < children.length; i += 2) {
        rows.add(Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: children[i]),
            const SizedBox(width: 12),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ],
        ));
        rows.add(const SizedBox(height: 12));
      }
      return Column(children: rows);
    });
  }

  Widget _tf(TextEditingController c, String label, IconData icon, {TextInputType? keyboard, String? Function(String?)? validator}) {
    return TextFormField(
      controller: c,
      keyboardType: keyboard,
      validator: validator,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }

  Widget _dateField(BuildContext context, TextEditingController c, String label) {
    return TextFormField(
      controller: c,
      readOnly: true,
      validator: _req,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.calendar_today_outlined),
      ),
      onTap: () async {
        final initial = AppUtils.parseDate(c.text) ?? DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) c.text = AppUtils.dateKey(picked);
      },
    );
  }

  Widget _timeField(BuildContext context, TextEditingController c, String label) {
    return TextFormField(
      controller: c,
      readOnly: true,
      validator: _req,
      decoration: const InputDecoration(prefixIcon: Icon(Icons.access_time)).copyWith(labelText: label),
      onTap: () async {
        final initial = AppUtils.parseTimeOfDay(c.text) ?? const TimeOfDay(hour: 9, minute: 0);
        final picked = await showTimePicker(context: context, initialTime: initial);
        if (picked != null) c.text = AppUtils.timeOfDayToString(picked);
      },
    );
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
  String? _numReq(String? v) {
    if (v == null || v.trim().isEmpty) return 'Required';
    if (double.tryParse(v.trim()) == null) return 'Invalid number';
    return null;
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}
