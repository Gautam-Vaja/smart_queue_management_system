import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../controllers/admin_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../widgets/common_widgets.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key, this.onQuickNavigate});

  final void Function(int tabIndex)? onQuickNavigate;

  @override
  Widget build(BuildContext context) {
    final adminCtrl = Get.find<AdminController>();
    final auth = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Switch to User App',
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () => auth.switchRolePreview(false),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            onPressed: auth.logout,
          ),
        ],
      ),
      body: Obx(() {
        final stats = adminCtrl.dashboardStats.value;
        if (adminCtrl.isLoadingDashboard.value && stats == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final hourly = stats?.hourlyTokens ?? const [];
        final spots = hourly.isNotEmpty
            ? hourly
                .map((h) => FlSpot(h.hour.toDouble(), h.count.toDouble()))
                .toList()
            : const [
                FlSpot(9, 4),
                FlSpot(10, 10),
                FlSpot(11, 16),
                FlSpot(12, 9),
                FlSpot(14, 13),
              ];

        return RefreshIndicator(
          onRefresh: adminCtrl.loadDashboard,
          child: ListView(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            children: [
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.25,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _StatCard(
                    title: 'Total Tokens Today',
                    value: '${stats?.totalTokensToday ?? 0}',
                    icon: Icons.confirmation_number_outlined,
                    color: AppColors.primary,
                  ),
                  _StatCard(
                    title: 'Waiting',
                    value: '${stats?.waitingCount ?? 0}',
                    icon: Icons.hourglass_bottom_rounded,
                    color: AppColors.warning,
                  ),
                  _StatCard(
                    title: 'Served',
                    value: '${stats?.servedCount ?? 0}',
                    icon: Icons.check_circle_outline_rounded,
                    color: AppColors.secondary,
                  ),
                  _StatCard(
                    title: 'Avg Wait Time',
                    value: '${stats?.avgWaitTimeMin ?? 0} min',
                    icon: Icons.timer_outlined,
                    color: AppColors.primaryDark,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              QueueEaseCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tokens per Hour',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Today’s booking trend across hours',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 180,
                      child: LineChart(
                        LineChartData(
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => const FlLine(
                              color: AppColors.divider,
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                getTitlesWidget: (val, _) => Text(
                                  val.toInt().toString(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, _) => Text(
                                  '${val.toInt()}h',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots,
                              isCurved: true,
                              color: AppColors.primary,
                              barWidth: 3,
                              dotData: const FlDotData(show: true),
                              belowBarData: BarAreaData(
                                show: true,
                                color:
                                    AppColors.primary.withValues(alpha: 0.12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _QuickActionTile(
                    icon: Icons.groups_rounded,
                    label: 'Manage Queue',
                    color: AppColors.primary,
                    onTap: () => onQuickNavigate?.call(1),
                  ),
                  _QuickActionTile(
                    icon: Icons.tune_rounded,
                    label: 'Services',
                    color: AppColors.secondary,
                    onTap: () => onQuickNavigate?.call(2),
                  ),
                  _QuickActionTile(
                    icon: Icons.bar_chart_rounded,
                    label: 'Reports',
                    color: AppColors.warning,
                    onTap: () => onQuickNavigate?.call(3),
                  ),
                  _QuickActionTile(
                    icon: Icons.qr_code_scanner_rounded,
                    label: 'Scan QR',
                    color: AppColors.primaryDark,
                    onTap: () => Get.toNamed(AppRoutes.qrScanner),
                  ),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return QueueEaseCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: color),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return QueueEaseCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
