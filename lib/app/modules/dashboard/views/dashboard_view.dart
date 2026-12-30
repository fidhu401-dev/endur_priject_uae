import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/summary_card.dart';
import '../../employees/controllers/employee_controller.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final empCtrl = Get.find<EmployeeController>();
    final settings = Get.find<SettingsController>();

    return Obx(() {
      empCtrl.employees.length;
      controller.todayRecords.length;
      controller.monthRecords.length;
      settings.settings.value;
      final currency = settings.settings.value?.currency ?? 'AED';

      return LayoutBuilder(builder: (context, constraints) {
        final pad = constraints.maxWidth < 600 ? 16.0 : 32.0;
        return SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'Dashboard',
                subtitle: 'Overview of attendance, overtime, and payroll activity.',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: controller.refreshDashboard,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_month_outlined, size: 15, color: AppColors.accent),
                          const SizedBox(width: 8),
                          Text(
                            controller.monthLabel.toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              fontSize: 10.5,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (controller.isLoading.value) const LinearProgressIndicator(minHeight: 2),
              if (controller.isLoading.value) const SizedBox(height: 12),
              _summaryGrid([
                SummaryCard(title: 'Total Employees', value: '${controller.totalEmployees}', icon: Icons.people_alt_rounded, color: AppColors.primary, subtitle: 'Active workforce'),
                SummaryCard(title: 'Present Today', value: '${controller.presentToday}', icon: Icons.how_to_reg_rounded, color: AppColors.success, subtitle: 'Checked in / marked present'),
                SummaryCard(title: 'Absent Today', value: '${controller.absentToday}', icon: Icons.person_off_rounded, color: AppColors.danger, subtitle: 'Including unmarked'),
                SummaryCard(title: 'On Leave Today', value: '${controller.onLeaveToday}', icon: Icons.event_busy_rounded, color: AppColors.warning, subtitle: 'Approved leaves'),
              ]),
              const SizedBox(height: 16),
              _summaryGrid([
                SummaryCard(title: "Today's OT Hours", value: Formatters.hours(controller.todayOvertimeHours), icon: Icons.access_time_filled_rounded, color: const Color(0xFF8B7B6A), subtitle: 'Overtime logged today'),
                SummaryCard(title: "Today's Work Hours", value: Formatters.hours(controller.todayWorkHours), icon: Icons.timelapse_rounded, color: AppColors.info, subtitle: 'Total worked today'),
                SummaryCard(title: 'Monthly OT Pay', value: Formatters.money(controller.monthlyOvertimePay, currency: currency), icon: Icons.payments_rounded, color: AppColors.accent, subtitle: 'Estimated from records'),
                SummaryCard(title: 'Monthly Payroll', value: Formatters.money(controller.monthlyPayrollTotal, currency: currency), icon: Icons.account_balance_wallet_rounded, color: AppColors.primaryDark, subtitle: 'Estimated total payable'),
              ]),
              const SizedBox(height: 24),
              LayoutBuilder(builder: (context, constraints) {
                final wide = constraints.maxWidth > 1000;
                final chart = SectionCard(
                  title: 'Weekly Attendance (Present)',
                  trailing: const Text('Last 7 days', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  child: SizedBox(height: 270, child: _WeeklyChart(data: controller.weeklyAttendanceTrend)),
                );
                final pie = SectionCard(
                  title: 'Monthly Status Breakdown',
                  trailing: Text(controller.monthLabel, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 240),
                    child: _StatusPie(data: controller.statusBreakdown),
                  ),
                );
                if (!wide) return Column(children: [chart, const SizedBox(height: 16), pie]);
                return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: chart), const SizedBox(width: 16), Expanded(flex: 2, child: pie)]);
              }),
              const SizedBox(height: 24),
              SectionCard(
                title: 'Recent Attendance Activity',
                trailing: Text('${controller.recentRecords.length} records', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                padding: EdgeInsets.zero,
                child: controller.recentRecords.isEmpty
                    ? const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No attendance records yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14))))
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Date')),
                            DataColumn(label: Text('Employee')),
                            DataColumn(label: Text('Check In')),
                            DataColumn(label: Text('Check Out')),
                            DataColumn(label: Text('Work Hours')),
                            DataColumn(label: Text('Overtime')),
                            DataColumn(label: Text('Status')),
                          ],
                          rows: controller.recentRecords.map((r) {
                            final emp = empCtrl.byId(r.employeeId);
                            final date = AppUtils.parseDate(r.date);
                            return DataRow(cells: [
                              DataCell(Text(date != null ? Formatters.date.format(date) : r.date)),
                              DataCell(Text(emp?.name ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600))),
                              DataCell(Text(_fmtTime(r.checkIn))),
                              DataCell(Text(_fmtTime(r.checkOut))),
                              DataCell(Text(Formatters.hours(r.workHours))),
                              DataCell(Text(Formatters.hours(r.overtimeHours))),
                              DataCell(StatusChip(label: r.status)),
                            ]);
                          }).toList(),
                        ),
                      ),
              ),
            ],
          ),
        );
      });
    });
  }

  Widget _summaryGrid(List<Widget> children) {
    return SummaryGrid(children: children);
  }

  static String _fmtTime(String? t) => Formatters.displayTime(t);
}

class _WeeklyChart extends StatelessWidget {
  final List<MapEntry<String, double>> data;
  const _WeeklyChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxY = (data.map((e) => e.value).fold<double>(0, (a, b) => a > b ? a : b) + 2).clamp(4, 100).toDouble();
    final interval = (maxY / 5).ceilToDouble().clamp(1.0, double.infinity);
    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: interval, getDrawingHorizontalLine: (v) => const FlLine(color: AppColors.borderLight, strokeWidth: 1)),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, interval: interval, getTitlesWidget: (v, meta) => Text(v.toInt().toString(), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)))),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, getTitlesWidget: (v, meta) {
            final i = v.toInt();
            if (i < 0 || i >= data.length) return const SizedBox();
            return Padding(padding: const EdgeInsets.only(top: 8), child: Text(data[i].key, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)));
          })),
        ),
        barGroups: List.generate(data.length, (i) {
          return BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: data[i].value,
              color: AppColors.primary,
              width: 14,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
              backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxY, color: AppColors.surfaceMuted),
            ),
          ]);
        }),
      ),
    );
  }
}

class _StatusPie extends StatelessWidget {
  final Map<String, double> data;
  const _StatusPie({required this.data});

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold<double>(0, (a, b) => a + b);
    final colors = {
      'Present': AppColors.success,
      'Half Day': AppColors.info,
      'Leave': AppColors.warning,
      'Absent': AppColors.danger,
    };
    if (total == 0) {
      return const SizedBox(
        height: 240,
        child: Center(child: Text('No data for this month yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14))),
      );
    }
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 360;
      final chart = PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: compact ? 36 : 46,
          sections: data.entries.where((e) => e.value > 0).map((e) {
            final pct = (e.value / total * 100);
            return PieChartSectionData(
              value: e.value,
              color: colors[e.key] ?? AppColors.primary,
              title: '${pct.toStringAsFixed(0)}%',
              radius: compact ? 42 : 50,
              titleStyle: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
            );
          }).toList(),
        ),
      );
      final legendItems = data.entries.map((e) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[e.key], borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 8),
            Text('${e.key}  ', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            Text('${e.value.toInt()}', style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        );
      }).toList();

      if (compact) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 180, child: chart),
            const SizedBox(height: 12),
            Wrap(spacing: 14, runSpacing: 8, alignment: WrapAlignment.center, children: legendItems),
          ],
        );
      }
      return SizedBox(
        height: 270,
        child: Row(
          children: [
            Expanded(child: chart),
            const SizedBox(width: 16),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: legendItems.map((item) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: item)).toList(),
            ),
          ],
        ),
      );
    });
  }
}
