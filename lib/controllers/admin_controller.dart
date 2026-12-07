import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../models/admin_models.dart';
import '../models/service_item.dart';
import '../services/queue_api_service.dart';
import '../widgets/common_widgets.dart';

class AdminController extends GetxController {
  AdminController({required this._queueApi});

  final QueueApiService _queueApi;

  final Rxn<AdminDashboardStats> dashboardStats = Rxn<AdminDashboardStats>();
  final RxBool isLoadingDashboard = false.obs;

  final RxList<ServiceItem> services = <ServiceItem>[].obs;
  final RxInt selectedServiceId = 1.obs;
  final Rxn<ServiceQueueState> queueState = Rxn<ServiceQueueState>();
  final RxBool isLoadingQueue = false.obs;
  final RxBool isActionBusy = false.obs;

  final Rxn<ReportsData> reportsData = Rxn<ReportsData>();
  final RxBool isLoadingReports = false.obs;
  final Rx<DateTimeRange> dateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 6)),
    end: DateTime.now(),
  ).obs;

  Future<void> loadDashboard() async {
    isLoadingDashboard.value = true;
    try {
      final stats = await _queueApi.getAdminDashboard();
      dashboardStats.value = stats;
      if (stats.services.isNotEmpty) {
        services.assignAll(stats.services);
        if (!stats.services.any((s) => s.id == selectedServiceId.value)) {
          selectedServiceId.value = stats.services.first.id;
        }
      }
    } catch (e) {
      showAppNotice('Dashboard Error', e.toString(), isError: true);
    } finally {
      isLoadingDashboard.value = false;
    }
  }

  Future<void> loadServices() async {
    try {
      final list = await _queueApi.getAdminServices();
      services.assignAll(list);
      if (list.isNotEmpty && !list.any((s) => s.id == selectedServiceId.value)) {
        selectedServiceId.value = list.first.id;
      }
    } catch (e) {
      showAppNotice('Error', e.toString(), isError: true);
    }
  }

  Future<void> loadQueue([int? serviceId]) async {
    final targetId = serviceId ?? selectedServiceId.value;
    selectedServiceId.value = targetId;
    isLoadingQueue.value = true;
    try {
      queueState.value = await _queueApi.getAdminServiceQueue(targetId);
    } catch (e) {
      showAppNotice('Queue Error', e.toString(), isError: true);
    } finally {
      isLoadingQueue.value = false;
    }
  }

  Future<void> callNext() async {
    isActionBusy.value = true;
    try {
      final called = await _queueApi.callNext(selectedServiceId.value);
      await loadQueue(selectedServiceId.value);
      await loadDashboard();
      if (called == null) {
        showAppNotice('Queue Empty', 'No waiting tokens left in this queue.');
      } else {
        showAppNotice(
          'Token Called',
          'Now calling ${called.tokenCode} (${called.userName})',
        );
      }
    } catch (e) {
      showAppNotice('Error', e.toString(), isError: true);
    } finally {
      isActionBusy.value = false;
    }
  }

  Future<void> completeToken(int tokenId) async {
    isActionBusy.value = true;
    try {
      await _queueApi.completeToken(tokenId);
      await loadQueue(selectedServiceId.value);
      await loadDashboard();
    } catch (e) {
      showAppNotice('Error', e.toString(), isError: true);
    } finally {
      isActionBusy.value = false;
    }
  }

  Future<void> skipToken(int tokenId) async {
    isActionBusy.value = true;
    try {
      await _queueApi.skipToken(tokenId);
      await loadQueue(selectedServiceId.value);
      await loadDashboard();
    } catch (e) {
      showAppNotice('Error', e.toString(), isError: true);
    } finally {
      isActionBusy.value = false;
    }
  }

  Future<void> toggleServiceActive(ServiceItem service, bool active) async {
    try {
      await _queueApi.toggleServiceActive(service.id, active);
      await loadServices();
    } catch (e) {
      showAppNotice('Error', e.toString(), isError: true);
    }
  }

  Future<void> addService({
    required String name,
    required String codePrefix,
    required int avgMinutes,
    required String openTime,
    required String closeTime,
  }) async {
    try {
      final orgId = services.isNotEmpty ? services.first.orgId : 1;
      await _queueApi.createService(
        orgId: orgId,
        name: name,
        codePrefix: codePrefix,
        avgServiceTimeMin: avgMinutes,
        openTime: openTime,
        closeTime: closeTime,
      );
      await loadServices();
      await loadDashboard();
      showAppNotice('Service Added', '$name is now active.');
    } catch (e) {
      showAppNotice('Error', e.toString(), isError: true);
    }
  }

  Future<void> loadReports() async {
    isLoadingReports.value = true;
    try {
      final start = dateRange.value.start;
      final end = dateRange.value.end;
      String fmt(DateTime d) =>
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      reportsData.value = await _queueApi.getReports(
        from: fmt(start),
        to: fmt(end),
      );
    } catch (e) {
      showAppNotice('Reports Error', e.toString(), isError: true);
    } finally {
      isLoadingReports.value = false;
    }
  }

  Future<void> updateDateRange(DateTimeRange range) async {
    dateRange.value = range;
    await loadReports();
  }

  Future<QrPreviewData?> verifyQr(String qrValue) async {
    try {
      return await _queueApi.verifyQr(qrValue);
    } catch (e) {
      showAppNotice('Invalid QR', e.toString(), isError: true);
      return null;
    }
  }

  Future<bool> confirmQrCheckin(String qrValue) async {
    try {
      await _queueApi.confirmQrCheckin(qrValue);
      await loadQueue(selectedServiceId.value);
      await loadDashboard();
      return true;
    } catch (e) {
      showAppNotice('Check-in Failed', e.toString(), isError: true);
      return false;
    }
  }
}
