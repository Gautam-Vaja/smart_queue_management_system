import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../controllers/admin_controller.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../widgets/common_widgets.dart';

class QueueManagerScreen extends StatelessWidget {
  const QueueManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final adminCtrl = Get.find<AdminController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Queue Manager'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => adminCtrl.loadQueue(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.qr_code_scanner_rounded),
        label: const Text('Scan QR'),
        onPressed: () => Get.toNamed(AppRoutes.qrScanner),
      ),
      body: Obx(() {
        final services = adminCtrl.services;
        final queue = adminCtrl.queueState.value;
        final nowServing = queue?.nowServing;
        final waiting = queue?.waitingList ?? const [];

        return RefreshIndicator(
          onRefresh: () => adminCtrl.loadQueue(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.pagePadding,
              AppConstants.pagePadding,
              AppConstants.pagePadding,
              96,
            ),
            children: [
              if (services.isNotEmpty)
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: services.any(
                          (s) => s.id == adminCtrl.selectedServiceId.value)
                      ? adminCtrl.selectedServiceId.value
                      : services.first.id,
                  decoration: const InputDecoration(
                    labelText: 'Select Service Queue',
                    prefixIcon: Icon(Icons.list_alt_rounded),
                  ),
                  items: services
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            s.orgName.isNotEmpty
                                ? '${s.orgName} — ${s.name}'
                                : s.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) adminCtrl.loadQueue(val);
                  },
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    const Text(
                      'NOW SERVING',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      nowServing?.tokenCode ?? '---',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nowServing != null
                          ? '${nowServing.userName} • ${nowServing.counterName ?? "Counter 1"}'
                          : 'No token currently called',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        if (nowServing != null) ...[
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white54),
                                ),
                                onPressed: adminCtrl.isActionBusy.value
                                    ? null
                                    : () =>
                                        adminCtrl.completeToken(nowServing.id),
                                child: const Text(
                                  'Complete',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: PrimaryButton(
                            label: 'Call Next',
                            backgroundColor: AppColors.secondary,
                            isLoading: adminCtrl.isActionBusy.value,
                            icon: Icons.campaign_outlined,
                            onPressed: adminCtrl.callNext,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Waiting List',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${waiting.length} waiting',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (adminCtrl.isLoadingQueue.value && queue == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (waiting.isEmpty)
                const EmptyStateView(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'Queue is clear',
                  subtitle: 'No customers are currently waiting for this service.',
                )
              else
                ...waiting.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: QueueEaseCard(
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                entry.tokenCode,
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
                                  entry.userName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Waiting ${entry.waitingMinutes} min',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => adminCtrl.skipToken(entry.id),
                            child: const Text(
                              'Skip',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ),
                          TextButton(
                            onPressed: () => adminCtrl.completeToken(entry.id),
                            child: const Text(
                              'Complete',
                              style: TextStyle(color: AppColors.secondary),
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
      }),
    );
  }
}
