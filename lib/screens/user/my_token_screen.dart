import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../controllers/token_controller.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/queue_token.dart';
import '../../widgets/common_widgets.dart';

class MyTokenScreen extends StatelessWidget {
  const MyTokenScreen({super.key, this.embeddedInTab = false});

  final bool embeddedInTab;

  void _showRescheduleSheet(BuildContext context, TokenController tokenCtrl, QueueToken token) {
    const slots = ['10:30 AM', '11:00 AM', '11:30 AM', '12:00 PM', '02:30 PM'];
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Reschedule Time Slot',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: slots.map((slot) {
                  return ActionChip(
                    label: Text(slot),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      tokenCtrl.rescheduleActiveToken(token.id, slot);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _confirmCancel(BuildContext context, TokenController tokenCtrl, QueueToken token) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Token?'),
        content: Text(
          'Are you sure you want to release token ${token.tokenCode} at ${token.orgName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep Token'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              tokenCtrl.cancelActiveToken(token.id);
            },
            child: const Text(
              'Cancel Token',
              style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokenCtrl = Get.find<TokenController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Token'),
        automaticallyImplyLeading: !embeddedInTab,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              final current = tokenCtrl.trackedToken.value ?? tokenCtrl.activeToken;
              if (current != null) {
                tokenCtrl.refreshTrackedToken(current.id);
              } else {
                tokenCtrl.loadMyTokens();
              }
            },
          ),
        ],
      ),
      body: Obx(() {
        final token = tokenCtrl.trackedToken.value ?? tokenCtrl.activeToken;

        if (tokenCtrl.isLoadingTokens.value && token == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (token == null) {
          return const EmptyStateView(
            icon: Icons.confirmation_number_outlined,
            title: 'No active token',
            subtitle:
                'Book a token from the Home tab to track your queue position live.',
          );
        }

        final isTurnNow = token.isCalledOrServing;
        final accentColor =
            isTurnNow ? AppColors.secondary : AppColors.primary;

        return RefreshIndicator(
          onRefresh: () => tokenCtrl.refreshTrackedToken(token.id),
          child: ListView(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            children: [
              if (isTurnNow)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Your turn now!',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Please proceed to ${token.counterName}',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              QueueEaseCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                token.orgName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                token.serviceName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusChip.fromTokenStatus(
                          token.status,
                          peopleAhead: token.peopleAhead,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: 176,
                      height: 176,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isTurnNow
                            ? AppColors.secondaryLight
                            : AppColors.primaryLight,
                        border: Border.all(
                          color: accentColor,
                          width: 6,
                        ),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'TOKEN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                              color: accentColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            token.tokenCode,
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              color: accentColor,
                            ),
                          ),
                          if (token.scheduledSlot != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              token.scheduledSlot!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'People ahead',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${token.peopleAhead}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 36,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'Estimated wait',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${token.estimatedWaitMin} min',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: accentColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: token.progress.clamp(0.05, 1.0),
                        minHeight: 10,
                        backgroundColor: AppColors.divider,
                        valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            token.nowServingCode != null
                                ? 'Now serving: ${token.nowServingCode}'
                                : 'Queue active',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(token.progress * 100).round()}% progress',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              QueueEaseCard(
                child: Column(
                  children: [
                    const Text(
                      'Check-in QR Code',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Show this code at reception or counter',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: QrImageView(
                        data: token.qrCodeValue.isNotEmpty
                            ? token.qrCodeValue
                            : 'QE1:${token.id}:${token.serviceId}:${token.date}:qr',
                        version: QrVersions.auto,
                        size: 160,
                      ),
                    ),
                  ],
                ),
              ),
              if (token.isActive) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: AppConstants.buttonHeight,
                        child: OutlinedButton(
                          onPressed: () =>
                              _showRescheduleSheet(context, tokenCtrl, token),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.schedule_rounded, size: 18),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Reschedule',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Cancel Token',
                        backgroundColor: AppColors.error,
                        onPressed: () =>
                            _confirmCancel(context, tokenCtrl, token),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}
