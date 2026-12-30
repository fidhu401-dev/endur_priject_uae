import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/values/app_constants.dart';
import '../../../data/services/cloud_sync_service.dart';
import '../../../data/services/repositories.dart';
import '../../../routes/app_routes.dart';
import '../../attendance/views/attendance_view.dart';
import '../../dashboard/views/dashboard_view.dart';
import '../../employees/views/employees_view.dart';
import '../../leaves/views/leaves_view.dart';
import '../../overtime/views/overtime_view.dart';
import '../../reports/views/reports_view.dart';
import '../../salary/views/salary_view.dart';
import '../../settings/views/settings_view.dart';
import '../controllers/shell_controller.dart';

class ShellView extends GetView<ShellController> {
  const ShellView({super.key});

  static const _items = [
    _NavItem('Dashboard', Icons.dashboard_outlined),
    _NavItem('Employees', Icons.people_outline),
    _NavItem('Attendance', Icons.fact_check_outlined),
    _NavItem('Overtime', Icons.schedule_outlined),
    _NavItem('Salary', Icons.payments_outlined),
    _NavItem('Leaves', Icons.event_busy_outlined),
    _NavItem('Reports', Icons.bar_chart_outlined),
    _NavItem('Settings', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = const [
      DashboardView(),
      EmployeesView(),
      AttendanceView(),
      OvertimeView(),
      SalaryView(),
      LeavesView(),
      ReportsView(),
      SettingsView(),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 980;
      return Obx(() {
        final index = controller.selectedIndex.value;
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                _Sidebar(
                  items: _items,
                  selectedIndex: index,
                  onSelect: controller.changeIndex,
                ),
                Expanded(
                  child: Column(
                    children: [
                      _TopBar(title: _items[index].label),
                      Expanded(
                        child: ColoredBox(
                          color: AppColors.background,
                          child: IndexedStack(index: index, children: pages),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.track_changes_rounded, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    _items[index].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.border),
            ),
          ),
          drawer: Drawer(
            backgroundColor: AppColors.sidebarBg,
            child: SafeArea(
              child: _Sidebar(
                items: _items,
                selectedIndex: index,
                onSelect: (i) {
                  controller.changeIndex(i);
                  Navigator.of(context).pop();
                },
                embedded: true,
              ),
            ),
          ),
          body: ColoredBox(
            color: AppColors.background,
            child: IndexedStack(index: index, children: pages),
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: NavigationBar(
              selectedIndex: index > 4 ? 0 : index,
              onDestinationSelected: (i) => controller.changeIndex(i),
              backgroundColor: AppColors.surface,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_outlined),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people_outline),
                  label: 'Staff',
                ),
                NavigationDestination(
                  icon: Icon(Icons.fact_check_outlined),
                  selectedIcon: Icon(Icons.fact_check_outlined),
                  label: 'Attend',
                ),
                NavigationDestination(
                  icon: Icon(Icons.schedule_outlined),
                  selectedIcon: Icon(Icons.schedule_outlined),
                  label: 'OT',
                ),
                NavigationDestination(
                  icon: Icon(Icons.payments_outlined),
                  selectedIcon: Icon(Icons.payments_outlined),
                  label: 'Salary',
                ),
              ],
            ),
          ),
        );
      });
    });
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  const _NavItem(this.label, this.icon);
}

class _Sidebar extends StatelessWidget {
  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool embedded;
  const _Sidebar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: embedded ? double.infinity : 264,
      decoration: const BoxDecoration(
        color: AppColors.sidebarBg,
        gradient: AppColors.sidebarGradient,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: const Icon(Icons.track_changes_rounded, color: AppColors.primary, size: 19),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.appName,
                        style: TextStyle(
                          fontFamily: AppTheme.serifFamily,
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          color: AppColors.sidebarText,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'WORKFORCE SUITE',
                        style: TextStyle(
                          fontSize: 8.5,
                          color: AppColors.sidebarMuted,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'WORKSPACE',
                style: TextStyle(
                  fontSize: 8.5,
                  color: AppColors.sidebarMuted.withValues(alpha: 0.7),
                  letterSpacing: 1.8,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                final selected = i == selectedIndex;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: selected ? Colors.white.withValues(alpha: 0.10) : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                      border: Border(
                        left: BorderSide(
                          color: selected ? AppColors.surface : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: () => onSelect(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 18,
                              color: selected ? AppColors.sidebarText : AppColors.sidebarMuted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  color: selected ? AppColors.sidebarText : AppColors.sidebarMuted.withValues(alpha: 0.85),
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              'ENDUR  /  UAE',
              style: TextStyle(
                fontSize: 8.5,
                color: AppColors.sidebarMuted.withValues(alpha: 0.7),
                letterSpacing: 1.8,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: () async {
                await AuthService.instance.signOut();
                Get.offAllNamed(Routes.login);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    const Icon(Icons.logout_outlined, size: 18, color: AppColors.sidebarMuted),
                    const SizedBox(width: 12),
                    Text(
                      CloudSyncService.instance.isSignedIn ? 'Sign Out (Cloud)' : 'Sign Out',
                      style: TextStyle(
                        color: AppColors.sidebarMuted.withValues(alpha: 0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  const _TopBar({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 1.6,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.accent),
                const SizedBox(width: 8),
                Text(
                  _formatDate(DateTime.now()),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }
}
