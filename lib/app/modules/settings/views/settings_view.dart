import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/section_card.dart';
import '../controllers/settings_controller.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.settings.value == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return LayoutBuilder(builder: (context, constraints) {
        final pad = constraints.maxWidth < 600 ? 16.0 : 32.0;
        return SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'Settings',
                subtitle: 'Configure company, working hours, overtime and payroll rules.',
                trailing: ElevatedButton.icon(
                  onPressed: controller.isSaving.value ? null : controller.save,
                  icon: controller.isSaving.value
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Save Settings'),
                ),
              ),
              const SizedBox(height: 20),
            LayoutBuilder(builder: (context, constraints) {
              final wide = constraints.maxWidth > 1000;
              final left = Column(
                children: [
                  SectionCard(
                    title: 'Company Details',
                    child: Column(
                      children: [
                        _field('Company name', controller.companyName, Icons.business_outlined),
                        const SizedBox(height: 12),
                        _field('Email', controller.companyEmail, Icons.email_outlined),
                        const SizedBox(height: 12),
                        _field('Phone', controller.companyPhone, Icons.phone_outlined),
                        const SizedBox(height: 12),
                        _field('Address', controller.companyAddress, Icons.location_on_outlined, maxLines: 2),
                        const SizedBox(height: 12),
                        _field('Currency', controller.currency, Icons.payments_outlined),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Working Schedule',
                    child: Column(
                      children: [
                        LayoutBuilder(builder: (context, c) {
                          final stacked = c.maxWidth < 360;
                          if (stacked) {
                            return Column(
                              children: [
                                _timeField(context, 'Work start', controller.workStart),
                                const SizedBox(height: 12),
                                _timeField(context, 'Work end', controller.workEnd),
                                const SizedBox(height: 12),
                                _field('Break (minutes)', controller.breakMinutes, Icons.coffee_outlined, keyboard: TextInputType.number),
                                const SizedBox(height: 12),
                                _field('Standard hours/day', controller.standardWorkHours, Icons.timelapse_outlined, keyboard: TextInputType.number),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(child: _timeField(context, 'Work start', controller.workStart)),
                                  const SizedBox(width: 12),
                                  Expanded(child: _timeField(context, 'Work end', controller.workEnd)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: _field('Break (minutes)', controller.breakMinutes, Icons.coffee_outlined, keyboard: TextInputType.number)),
                                  const SizedBox(width: 12),
                                  Expanded(child: _field('Standard hours/day', controller.standardWorkHours, Icons.timelapse_outlined, keyboard: TextInputType.number)),
                                ],
                              ),
                            ],
                          );
                        }),
                        const SizedBox(height: 12),
                        _field('Late grace (minutes)', controller.lateGrace, Icons.timer_outlined, keyboard: TextInputType.number),
                        const SizedBox(height: 14),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Working days', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                        ),
                        const SizedBox(height: 8),
                        Obx(() => Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: AppConstants.weekDays.map((d) {
                                final selected = controller.workingDays.contains(d);
                                return FilterChip(
                                  label: Text(d.substring(0, 3)),
                                  selected: selected,
                                  onSelected: (_) => controller.toggleWorkingDay(d),
                                  selectedColor: AppColors.primary.withValues(alpha: 0.12),
                                  checkmarkColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: selected ? AppColors.primary : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                );
                              }).toList(),
                            )),
                      ],
                    ),
                  ),
                ],
              );
              final right = Column(
                children: [
                  SectionCard(
                    title: 'Overtime Rates',
                    child: Column(
                      children: [
                        _field('Normal rate (x)', controller.otNormal, Icons.speed_outlined, keyboard: TextInputType.number),
                        const SizedBox(height: 12),
                        _field('Special rate (x)', controller.otSpecial, Icons.bolt_outlined, keyboard: TextInputType.number),
                        const SizedBox(height: 12),
                        _field('Holiday rate (x)', controller.otHoliday, Icons.celebration_outlined, keyboard: TextInputType.number),
                        const SizedBox(height: 12),
                        _field('Default multiplier', controller.defaultOtMultiplier, Icons.tune_outlined, keyboard: TextInputType.number),
                        const SizedBox(height: 8),
                        const Text(
                          'Overtime pay = overtime hours x hourly rate x multiplier. You can override multiplier per attendance record.',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Salary Calculation',
                    child: Obx(() => RadioGroup<String>(
                          groupValue: controller.salaryCalcMode.value,
                          onChanged: (v) => controller.salaryCalcMode.value = v ?? 'monthly',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                            RadioListTile<String>(
                              value: 'monthly',
                              title: const Text('Monthly salary (pro-rata by absences)'),
                              subtitle: const Text('Deducts absent/half-day proportion from basic salary.'),
                              contentPadding: EdgeInsets.zero,
                              activeColor: AppColors.primary,
                            ),
                            RadioListTile<String>(
                              value: 'hourly',
                              title: const Text('Hourly based'),
                              subtitle: const Text('Basic pay = total worked hours x hourly rate.'),
                              contentPadding: EdgeInsets.zero,
                              activeColor: AppColors.primary,
                            ),
                            ],
                          ),
                        )),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Firebase Cloud',
                    child: Obx(() => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Optional cloud sync for this signed-in Firebase account. Local SQLite remains the primary data store.',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: controller.isCloudSyncing.value ? null : controller.syncSettingsToCloud,
                                  icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                                  label: const Text('Sync Settings Up'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: controller.isCloudSyncing.value ? null : controller.pullSettingsFromCloud,
                                  icon: const Icon(Icons.cloud_download_outlined, size: 18),
                                  label: const Text('Pull Settings'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: controller.isCloudSyncing.value ? null : controller.uploadLatestBackupToCloud,
                                  icon: const Icon(Icons.backup_outlined, size: 18),
                                  label: const Text('Upload Backup'),
                                ),
                              ],
                            ),
                            if (controller.cloudStatus.value.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(controller.cloudStatus.value,
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                            ],
                          ],
                        )),
                  ),
                ],
              );

              if (!wide) {
                return Column(children: [left, const SizedBox(height: 16), right]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: left),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: right),
                ],
              );
            }),
            ],
          ),
        );
      });
    });
  }

  Widget _field(String label, TextEditingController c, IconData icon,
      {TextInputType? keyboard, int maxLines = 1}) {
    return TextField(
      controller: c,
      keyboardType: keyboard,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }

  Widget _timeField(BuildContext context, String label, TextEditingController c) {
    return TextField(
      controller: c,
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.access_time),
        suffixIcon: IconButton(
          icon: const Icon(Icons.schedule),
          onPressed: () => controller.pickTime(c, context),
        ),
      ),
      onTap: () => controller.pickTime(c, context),
    );
  }
}
