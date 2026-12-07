import 'package:get/get.dart';
import '../core/constants.dart';
import '../core/socket_service.dart';
import '../models/organization.dart';
import '../models/queue_token.dart';
import '../models/service_item.dart';
import '../services/notification_service.dart';
import '../services/queue_api_service.dart';
import '../widgets/common_widgets.dart';

class TokenController extends GetxController {
  TokenController({
    required this._queueApi,
    required this._socketService,
    required this._notificationService,
  });

  final QueueApiService _queueApi;
  final SocketService _socketService;
  final NotificationService _notificationService;

  final Rxn<Organization> selectedOrg = Rxn<Organization>();
  final RxList<ServiceItem> orgServices = <ServiceItem>[].obs;
  final RxBool isLoadingServices = false.obs;
  final RxString servicesError = ''.obs;

  final Rxn<ServiceItem> selectedService = Rxn<ServiceItem>();
  final RxString selectedSlot = ''.obs;
  final RxBool isBooking = false.obs;

  final RxList<QueueToken> myTokens = <QueueToken>[].obs;
  final RxBool isLoadingTokens = false.obs;
  final RxString tokensError = ''.obs;

  final Rxn<QueueToken> trackedToken = Rxn<QueueToken>();
  final RxInt historyTabIndex = 0.obs;

  QueueToken? get activeToken {
    for (final t in myTokens) {
      if (t.isActive) return t;
    }
    return null;
  }

  List<QueueToken> get filteredHistoryTokens {
    switch (historyTabIndex.value) {
      case 1:
        return myTokens.where((t) => t.status == 'completed').toList();
      case 2:
        return myTokens
            .where((t) =>
                t.status == 'cancelled' ||
                t.status == 'skipped' ||
                t.status == 'no_show')
            .toList();
      default:
        return myTokens;
    }
  }

  void bindRealtimeListeners() {
    if (_queueApi.demoMode) return;
    _socketService.connect(
      onQueueUpdated: (payload) async {
        final sid = (payload['service_id'] as num?)?.toInt();
        if (trackedToken.value != null && trackedToken.value!.serviceId == sid) {
          await refreshTrackedToken(trackedToken.value!.id);
        }
        await loadMyTokens();
      },
      onTokenCalled: (payload) async {
        final tokenId = (payload['token_id'] as num?)?.toInt();
        final tokenCode = payload['token_code']?.toString() ?? '';
        final counterName = payload['counter_name']?.toString() ?? 'Counter 1';
        await _notificationService.showLocalNotification(
          title: 'Your turn now!',
          body: 'Token $tokenCode called — please proceed to $counterName',
        );
        if (tokenId != null) {
          await refreshTrackedToken(tokenId);
        }
        await loadMyTokens();
      },
    );
  }

  Future<void> openOrganization(Organization org) async {
    selectedOrg.value = org;
    Get.toNamed(AppRoutes.services);
    await loadServicesForOrg(org.id);
  }

  Future<void> loadServicesForOrg(int orgId) async {
    isLoadingServices.value = true;
    servicesError.value = '';
    try {
      final list = await _queueApi.getServicesForOrg(orgId);
      orgServices.assignAll(list);
    } catch (e) {
      servicesError.value = e.toString();
    } finally {
      isLoadingServices.value = false;
    }
  }

  void openBookToken(ServiceItem service) {
    selectedService.value = service;
    selectedSlot.value =
        service.timeSlots.isNotEmpty ? service.timeSlots.first : '10:30 AM';
    Get.toNamed(AppRoutes.bookToken);
  }

  Future<QueueToken?> bookToken() async {
    final service = selectedService.value;
    if (service == null) return null;
    isBooking.value = true;
    try {
      final booked = await _queueApi.bookToken(
        serviceId: service.id,
        scheduledSlot:
            selectedSlot.value.isNotEmpty ? selectedSlot.value : null,
      );
      trackedToken.value = booked;
      _socketService.joinService(booked.serviceId);
      await loadMyTokens();
      return booked;
    } catch (e) {
      showAppNotice('Booking Failed', e.toString(), isError: true);
      return null;
    } finally {
      isBooking.value = false;
    }
  }

  Future<void> loadMyTokens() async {
    isLoadingTokens.value = true;
    tokensError.value = '';
    try {
      final list = await _queueApi.getMyTokens();
      myTokens.assignAll(list);
      final currentTracked = trackedToken.value;
      if (currentTracked != null) {
        final match = list.where((t) => t.id == currentTracked.id);
        if (match.isNotEmpty) {
          trackedToken.value = match.first;
        }
      } else if (activeToken != null) {
        trackedToken.value = activeToken;
      }
      if (trackedToken.value != null) {
        _socketService.joinService(trackedToken.value!.serviceId);
      }
    } catch (e) {
      tokensError.value = e.toString();
    } finally {
      isLoadingTokens.value = false;
    }
  }

  Future<void> refreshTrackedToken(int tokenId) async {
    try {
      final fresh = await _queueApi.getTokenDetails(tokenId);
      trackedToken.value = fresh;
      _socketService.joinService(fresh.serviceId);
    } catch (_) {}
  }

  void viewToken(QueueToken token) {
    trackedToken.value = token;
    _socketService.joinService(token.serviceId);
    Get.toNamed(AppRoutes.myToken);
    refreshTrackedToken(token.id);
  }

  Future<void> cancelActiveToken(int tokenId) async {
    try {
      await _queueApi.cancelToken(tokenId);
      await loadMyTokens();
      if (trackedToken.value?.id == tokenId) {
        trackedToken.value = activeToken;
      }
      showAppNotice('Token Cancelled', 'Your queue token has been cancelled.');
    } catch (e) {
      showAppNotice('Cancel Failed', e.toString(), isError: true);
    }
  }

  Future<void> rescheduleActiveToken(int tokenId, String slot) async {
    try {
      final updated = await _queueApi.rescheduleToken(
        tokenId,
        scheduledSlot: slot,
      );
      trackedToken.value = updated;
      await loadMyTokens();
      showAppNotice('Rescheduled', 'Your time slot was updated to $slot.');
    } catch (e) {
      showAppNotice('Reschedule Failed', e.toString(), isError: true);
    }
  }
}
