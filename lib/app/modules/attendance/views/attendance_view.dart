import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/keyboard_aware_dialog.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/attendance_record.dart';
import '../../employees/controllers/employee_controller.dart';
import '../controllers/attendance_controller.dart';

class AttendanceView extends GetView<AttendanceController> {
  const AttendanceView({super.key});

  @override
  Widget build(BuildContext context) {
    final employeeController = Get.find<EmployeeController>();
    return LayoutBuilder(builder: (context, constraints) {
      final pad = constraints.maxWidth < 600 ? 16.0 : 32.0;
      final wide = constraints.maxWidth > 1100;
      final listPanel = _recordsPanel(context, employeeController);
      final calendarPanel = _calendarPanel(context, employeeController);
      final wideHeight = (constraints.maxHeight - 130).clamp(420.0, 820.0);

      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: 'Attendance',
              subtitle: 'Record daily check-in/out, review history, and manage monthly attendance.',
              trailing: ElevatedButton.icon(
                onPressed: () => _openRecordForm(context),
                icon: const Icon(Icons.add_task_rounded, size: 18),
                label: const Text('Record Attendance'),
              ),
            ),
            const SizedBox(height: 16),
            if (!wide) ...[
              calendarPanel,
              const SizedBox(height: 16),
              SizedBox(height: 480, child: listPanel),
            ] else
              SizedBox(
                height: wideHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: listPanel),
                    const SizedBox(width: 16),
                    Expanded(flex: 4, child: SingleChildScrollView(child: calendarPanel)),
                  ],
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _recordsPanel(BuildContext context, EmployeeController employeeController) {
    return SectionCard(
      title: 'Daily Attendance Records',
      expandChild: true,
      trailing: Obx(() => TextButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: controller.selectedDate.value,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (picked != null) controller.selectedDate.value = picked;
            },
            icon: const Icon(Icons.calendar_month_outlined, size: 18),
            label: Text(Formatters.date.format(controller.selectedDate.value)),
          )),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Obx(() => Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: DropdownButtonFormField<int?>(
                      key: ValueKey('att_emp_${controller.filterEmployeeId.value}'),
                      initialValue: controller.filterEmployeeId.value,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Employee', isDense: true),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('All employees', overflow: TextOverflow.ellipsis)),
                        ...employeeController.employees.map((e) => DropdownMenuItem<int?>(value: e.id, child: Text(e.name, overflow: TextOverflow.ellipsis))),
                      ],
                      onChanged: (v) => controller.filterEmployeeId.value = v,
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('att_status_${controller.filterStatus.value}'),
                      initialValue: controller.filterStatus.value,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Status', isDense: true),
                      items: const ['All', 'Present', 'Half Day', 'Absent', 'Leave']
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) => controller.filterStatus.value = v ?? 'All',
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      controller.filterEmployeeId.value = null;
                      controller.filterStatus.value = 'All';
                    },
                    child: const Text('Clear'),
                  ),
                ],
              )),
          const SizedBox(height: 10),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) return const Center(child: CircularProgressIndicator());
              final items = controller.filteredRecords;
              if (items.isEmpty) {
                return Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event_busy_outlined, size: 44, color: AppColors.textSecondary.withValues(alpha: 0.5)),
                        const SizedBox(height: 8),
                        const Text('No attendance records for this date', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(onPressed: () => _openRecordForm(context, date: controller.selectedDate.value), icon: const Icon(Icons.add), label: const Text('Add record')),
                      ],
                    ),
                  ),
                );
              }
              return ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = items[i];
                  final emp = employeeController.byId(r.employeeId);
                  final subtitleText =
                      'In: ${_fmtTime(r.checkIn)}  |  Out: ${_fmtTime(r.checkOut)}  |  Work: ${Formatters.hours(r.workHours)}  |  OT: ${Formatters.hours(r.overtimeHours)}'
                      '${r.lateMinutes > 0 ? '  |  Late: ${Formatters.hmFromMinutes(r.lateMinutes)}' : ''}';
                  final actions = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StatusChip(label: r.status),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 20),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _openRecordForm(context, record: r),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _confirmDelete(context, r),
                      ),
                    ],
                  );
                  return LayoutBuilder(builder: (context, itemConstraints) {
                    final compact = itemConstraints.maxWidth < 460;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                            child: Text(_initials(emp?.name ?? '?'), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(emp?.name ?? 'Unknown employee', style: const TextStyle(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(subtitleText, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                if (compact) ...[
                                  const SizedBox(height: 8),
                                  actions,
                                ],
                              ],
                            ),
                          ),
                          if (!compact) ...[
                            const SizedBox(width: 8),
                            actions,
                          ],
                        ],
                      ),
                    );
                  });
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _calendarPanel(BuildContext context, EmployeeController employeeController) {
    return SectionCard(
      title: 'Attendance Journal',
      trailing: Obx(() => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  final m = controller.calendarMonth.value;
                  controller.setMonth(DateTime(m.year, m.month - 1, 1));
                },
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
              ),
              Flexible(
                child: Text(
                  Formatters.monthYear.format(controller.calendarMonth.value).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 10, letterSpacing: 0.8),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  final m = controller.calendarMonth.value;
                  controller.setMonth(DateTime(m.year, m.month + 1, 1));
                },
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
              ),
            ],
          )),
      child: Obx(() {
        final month = controller.calendarMonth.value;
        final first = DateTime(month.year, month.month, 1);
        final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
        final leading = (first.weekday % 7); // make Sun=0
        final totalCells = leading + daysInMonth;
        final rows = (totalCells / 7).ceil();
        final selectedKey = AppUtils.dateKey(controller.selectedDate.value);
        return Column(
          children: [
            Row(
              children: ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT']
                  .map((d) => Expanded(child: Center(child: Text(d, style: const TextStyle(fontSize: 8.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600, letterSpacing: 0.9)))))
                  .toList(),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.borderLight),
            ...List.generate(rows, (r) {
              return Row(
                children: List.generate(7, (c) {
                  final index = r * 7 + c;
                  final dayNum = index - leading + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return const Expanded(child: SizedBox(height: 54));
                  }
                  final day = DateTime(month.year, month.month, dayNum);
                  final key = AppUtils.dateKey(day);
                  final summary = controller.daySummary(day);
                  final hasAny = (summary['present']! + summary['absent']! + summary['leave']! + summary['half']!) > 0;
                  final isSelected = key == selectedKey;
                  final isToday = AppUtils.isSameDay(day, DateTime.now());
                  return Expanded(
                    child: InkWell(
                      onTap: () => controller.selectedDate.value = day,
                      borderRadius: BorderRadius.circular(2),
                      child: Container(
                        height: 54,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : (isToday ? AppColors.accent.withValues(alpha: 0.5) : AppColors.borderLight),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontFamily: AppTheme.serifFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? AppColors.surface : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            if (hasAny)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (summary['present']! > 0) _dot(AppColors.success),
                                  if (summary['half']! > 0) _dot(AppColors.info),
                                  if (summary['leave']! > 0) _dot(AppColors.warning),
                                  if (summary['absent']! > 0) _dot(AppColors.danger),
                                ],
                              )
                            else
                              const SizedBox(height: 5),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            }),
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.borderLight),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                _Legend(color: AppColors.success, label: 'Present'),
                _Legend(color: AppColors.info, label: 'Half Day'),
                _Legend(color: AppColors.warning, label: 'Leave'),
                _Legend(color: AppColors.danger, label: 'Absent'),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _dot(Color color) => Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(color: color, shape: BoxShape.circle));

  Future<void> _confirmDelete(BuildContext context, AttendanceRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete attendance record'),
        content: const Text('Are you sure you want to delete this attendance record?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger), onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await controller.deleteRecord(r);
  }

  Future<void> _openRecordForm(BuildContext context, {AttendanceRecord? record, DateTime? date}) async {
    final employeeController = Get.find<EmployeeController>();
    final employees = employeeController.employees.where((e) => e.isActive || e.id == record?.employeeId).toList();
    if (employees.isEmpty) {
      Get.snackbar('No employees', 'Add an employee first.', snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
      return;
    }
    final selectedEmployeeId = (record?.employeeId ?? employees.first.id!).obs;
    final selectedDate = (record != null ? AppUtils.parseDate(record.date) ?? DateTime.now() : (date ?? controller.selectedDate.value)).obs;
    final status = (record?.status ?? 'Present').obs;
    final checkInC = TextEditingController(text: record?.checkIn ?? '');
    final checkOutC = TextEditingController(text: record?.checkOut ?? '');
    final notesC = TextEditingController(text: record?.notes ?? '');
    final manualOt = (record?.manualOvertime ?? false).obs;
    final otHoursC = TextEditingController(text: record?.overtimeHours.toStringAsFixed(2) ?? '0.00');
    final multiplierC = TextEditingController(text: record?.overtimeRateMultiplier?.toString() ?? '');

    void applyEmployeeDefaults() {
      final emp = employeeController.byId(selectedEmployeeId.value);
      if (emp == null) return;
      if (record == null && checkInC.text.isEmpty && checkOutC.text.isEmpty && status.value == 'Present') {
        checkInC.text = Formatters.displayTime(emp.workStart);
        checkOutC.text = Formatters.displayTime(emp.workEnd);
      }
    }
    applyEmployeeDefaults();

    await showDialog<void>(
      context: context,
      builder: (ctx) => KeyboardAwareDialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Obx(() {
                final emp = employeeController.byId(selectedEmployeeId.value) ?? employees.first;
                final preview = controller.buildRecord(
                  id: record?.id,
                  employee: emp,
                  date: selectedDate.value,
                  checkIn: checkInC.text.trim().isEmpty ? null : checkInC.text.trim(),
                  checkOut: checkOutC.text.trim().isEmpty ? null : checkOutC.text.trim(),
                  requestedStatus: status.value,
                  notes: notesC.text.trim(),
                  manualOvertime: manualOt.value,
                  manualOvertimeHours: double.tryParse(otHoursC.text.trim()),
                  overtimeMultiplier: double.tryParse(multiplierC.text.trim()),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: [
                      Expanded(child: Text(record == null ? 'Record Attendance' : 'Edit Attendance', style: const TextStyle(fontFamily: AppTheme.serifFamily, fontSize: 20, fontWeight: FontWeight.w600))),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                    ]),
                    const SizedBox(height: 6),
                    const Text('Check-in/out times are used to calculate work hours, lateness, and overtime automatically.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                    const SizedBox(height: 16),
                    LayoutBuilder(builder: (context, c) {
                      final two = c.maxWidth > 560;
                      Widget row(Widget a, Widget b) => two ? Row(children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]) : Column(children: [a, const SizedBox(height: 12), b]);
                      return Column(children: [
                        row(
                          DropdownButtonFormField<int>(
                            initialValue: selectedEmployeeId.value,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Employee', prefixIcon: Icon(Icons.person_outline)),
                            items: employees.map((e) => DropdownMenuItem(value: e.id, child: Text('${e.name} (${e.employeeCode})', overflow: TextOverflow.ellipsis))).toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              selectedEmployeeId.value = v;
                              final ne = employeeController.byId(v);
                              if (ne != null && record == null) {
                                checkInC.text = Formatters.displayTime(ne.workStart);
                                checkOutC.text = Formatters.displayTime(ne.workEnd);
                              }
                            },
                          ),
                          TextFormField(
                            readOnly: true,
                            decoration: const InputDecoration(labelText: 'Date', prefixIcon: Icon(Icons.calendar_today_outlined)),
                            controller: TextEditingController(text: AppUtils.dateKey(selectedDate.value)),
                            onTap: () async {
                              final picked = await showDatePicker(context: context, initialDate: selectedDate.value, firstDate: DateTime(2020), lastDate: DateTime(2100));
                              if (picked != null) selectedDate.value = picked;
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        row(
                          _timeField(ctx, checkInC, 'Check-in time', allowClear: true),
                          _timeField(ctx, checkOutC, 'Check-out time', allowClear: true),
                        ),
                        const SizedBox(height: 12),
                        row(
                          DropdownButtonFormField<String>(
                            initialValue: status.value,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Status', prefixIcon: Icon(Icons.flag_outlined)),
                            items: const ['Present', 'Half Day', 'Absent', 'Leave'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                            onChanged: (v) => status.value = v ?? 'Present',
                          ),
                          TextFormField(
                            controller: multiplierC,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'OT multiplier (optional)', prefixIcon: Icon(Icons.close), hintText: 'e.g. 1.5'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: manualOt.value,
                          onChanged: (v) => manualOt.value = v,
                          title: const Text('Manually set overtime hours'),
                          subtitle: const Text('Override automatic overtime calculation for this record.'),
                        ),
                        if (manualOt.value) ...[
                          TextFormField(
                            controller: otHoursC,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Overtime hours', prefixIcon: Icon(Icons.more_time)),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: notesC,
                          maxLines: 2,
                          decoration: const InputDecoration(labelText: 'Notes', prefixIcon: Icon(Icons.notes_outlined)),
                        ),
                      ]);
                    }),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.borderLight)),
                      child: Wrap(
                        spacing: 18,
                        runSpacing: 10,
                        children: [
                          _previewItem('Status', preview.status),
                          _previewItem('Work hours', Formatters.hours(preview.workHours)),
                          _previewItem('Overtime', Formatters.hours(preview.overtimeHours)),
                          _previewItem('Late', Formatters.hmFromMinutes(preview.lateMinutes)),
                          _previewItem('Early leave', Formatters.hmFromMinutes(preview.earlyLeaveMinutes)),
                        ],
                      ),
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
                          ElevatedButton.icon(
                            onPressed: () async {
                              final toSave = controller.buildRecord(
                                id: record?.id,
                                employee: emp,
                                date: selectedDate.value,
                                checkIn: checkInC.text.trim().isEmpty ? null : checkInC.text.trim(),
                                checkOut: checkOutC.text.trim().isEmpty ? null : checkOutC.text.trim(),
                                requestedStatus: status.value,
                                notes: notesC.text.trim(),
                                manualOvertime: manualOt.value,
                                manualOvertimeHours: double.tryParse(otHoursC.text.trim()),
                                overtimeMultiplier: double.tryParse(multiplierC.text.trim()),
                              );
                              await controller.saveRecord(toSave);
                              if (ctx.mounted) Navigator.pop(ctx);
                              Get.snackbar('Attendance saved', 'Attendance record saved successfully.', snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
                            },
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: const Text('Save Record'),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _timeField(BuildContext context, TextEditingController c, String label, {bool allowClear = false}) {
    return TextFormField(
      controller: c,
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.access_time),
        suffixIcon: allowClear && c.text.isNotEmpty
            ? IconButton(icon: const Icon(Icons.clear), onPressed: () => c.clear())
            : const Icon(Icons.schedule),
      ),
      onTap: () async {
        final initial = AppUtils.parseTimeOfDay(c.text) ?? const TimeOfDay(hour: 9, minute: 0);
        final picked = await showTimePicker(context: context, initialTime: initial);
        if (picked != null) c.text = AppUtils.timeOfDayToString(picked);
      },
    );
  }

  Widget _previewItem(String label, String value) {
    return SizedBox(
      width: 120,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ]),
    );
  }

  static String _fmtTime(String? t) => Formatters.displayTime(t);

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
    ]);
  }
}
