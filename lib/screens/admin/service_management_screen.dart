import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../controllers/admin_controller.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../widgets/common_widgets.dart';

class ServiceManagementScreen extends StatelessWidget {
  const ServiceManagementScreen({super.key});

  void _showAddServiceSheet(BuildContext context, AdminController adminCtrl) {
    final nameCtrl = TextEditingController();
    final prefixCtrl = TextEditingController(text: 'B');
    final avgCtrl = TextEditingController(text: '6');
    final openCtrl = TextEditingController(text: '09:00');
    final closeCtrl = TextEditingController(text: '17:00');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Add Service',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Service Name',
                    hintText: 'e.g. Cardiology OPD',
                    prefixIcon: Icon(Icons.medical_services_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: prefixCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Token Prefix',
                          prefixIcon: Icon(Icons.tag_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: avgCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Avg Time (min)',
                          prefixIcon: Icon(Icons.timer_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: openCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Opening Time',
                          hintText: '09:00',
                          prefixIcon: Icon(Icons.schedule_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: closeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Closing Time',
                          hintText: '17:00',
                          prefixIcon: Icon(Icons.schedule_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Save Service',
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.of(ctx).pop();
                    adminCtrl.addService(
                      name: nameCtrl.text.trim(),
                      codePrefix: prefixCtrl.text.trim(),
                      avgMinutes: int.tryParse(avgCtrl.text.trim()) ?? 5,
                      openTime: openCtrl.text.trim(),
                      closeTime: closeCtrl.text.trim(),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminCtrl = Get.find<AdminController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Service Management')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Service'),
        onPressed: () => _showAddServiceSheet(context, adminCtrl),
      ),
      body: Obx(() {
        final list = adminCtrl.services;
        if (list.isEmpty) {
          return EmptyStateView(
            icon: Icons.tune_rounded,
            title: 'No services configured',
            subtitle: 'Tap Add Service to create your first counter queue.',
            actionLabel: 'Add Service',
            onAction: () => _showAddServiceSheet(context, adminCtrl),
          );
        }

        return RefreshIndicator(
          onRefresh: adminCtrl.loadServices,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.pagePadding,
              AppConstants.pagePadding,
              AppConstants.pagePadding,
              96,
            ),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, idx) {
              final s = list[idx];
              return QueueEaseCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          s.codePrefix,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${s.openTime} - ${s.closeTime} • Avg ${s.avgServiceTimeMin} min',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: s.isActive,
                      activeThumbColor: AppColors.secondary,
                      onChanged: (val) =>
                          adminCtrl.toggleServiceActive(s, val),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
