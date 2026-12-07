import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../controllers/token_controller.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../widgets/common_widgets.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokenCtrl = Get.find<TokenController>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('History'),
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            onTap: (idx) => tokenCtrl.historyTabIndex.value = idx,
            tabs: const [
              Tab(text: 'All'),
              Tab(text: 'Completed'),
              Tab(text: 'Cancelled'),
            ],
          ),
        ),
        body: Obx(() {
          if (tokenCtrl.isLoadingTokens.value && tokenCtrl.myTokens.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = tokenCtrl.filteredHistoryTokens;
          if (items.isEmpty) {
            return const EmptyStateView(
              icon: Icons.history_rounded,
              title: 'No tokens here yet',
              subtitle: 'Your booked, completed, and cancelled tokens appear here.',
            );
          }

          return RefreshIndicator(
            onRefresh: tokenCtrl.loadMyTokens,
            child: ListView.separated(
              padding: const EdgeInsets.all(AppConstants.pagePadding),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final t = items[index];
                return QueueEaseCard(
                  onTap: () => tokenCtrl.viewToken(t),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            t.tokenCode,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.orgName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${t.serviceName} • ${t.date}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusChip.fromTokenStatus(
                        t.status,
                        peopleAhead: t.peopleAhead,
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        }),
      ),
    );
  }
}
