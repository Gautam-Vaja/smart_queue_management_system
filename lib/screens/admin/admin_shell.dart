import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../controllers/admin_controller.dart';
import 'admin_dashboard_screen.dart';
import 'queue_manager_screen.dart';
import 'reports_screen.dart';
import 'service_management_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    final adminCtrl = Get.find<AdminController>();
    adminCtrl.loadDashboard();
    adminCtrl.loadQueue();
    adminCtrl.loadReports();
  }

  void _selectTab(int idx) {
    setState(() => _tabIndex = idx);
    final adminCtrl = Get.find<AdminController>();
    if (idx == 0) adminCtrl.loadDashboard();
    if (idx == 1) adminCtrl.loadQueue();
    if (idx == 2) adminCtrl.loadServices();
    if (idx == 3) adminCtrl.loadReports();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdminDashboardScreen(onQuickNavigate: _selectTab),
      const QueueManagerScreen(),
      const ServiceManagementScreen(),
      const ReportsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Queue',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune_rounded),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}
