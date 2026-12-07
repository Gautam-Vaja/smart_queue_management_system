import '../core/api_client.dart';
import '../models/admin_models.dart';
import '../models/app_user.dart';
import '../models/organization.dart';
import '../models/queue_token.dart';
import '../models/service_item.dart';

class QueueApiService {
  QueueApiService({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;
  bool demoMode = false;

  final _DemoStore _demo = _DemoStore();

  void resetDemo() => _demo.reset();

  AppUser demoLogin({
    required String role,
    String name = 'Gautam Vaja',
    String phone = '+91 98765 43210',
    String email = 'gautam@queueease.app',
  }) {
    demoMode = true;
    return _demo.login(role: role, name: name, phone: phone, email: email);
  }

  Future<List<Organization>> getOrganizations({
    String search = '',
    String type = 'all',
  }) async {
    if (demoMode) {
      return _demo.getOrganizations(search: search, type: type);
    }
    try {
      final data = await _api.get(
        '/organizations',
        queryParameters: {
          if (search.trim().isNotEmpty) 'search': search.trim(),
          if (type != 'all') 'type': type,
          'lat': 23.025,
          'lng': 72.570,
        },
      );
      final list = data as List<dynamic>;
      return list
          .map((e) => Organization.fromJson(e as Map<String, dynamic>))
          .toList();
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        demoMode = true;
        return _demo.getOrganizations(search: search, type: type);
      }
      rethrow;
    }
  }

  Future<List<ServiceItem>> getServicesForOrg(int orgId) async {
    if (demoMode) {
      return _demo.getServicesForOrg(orgId);
    }
    final data = await _api.get('/organizations/$orgId/services');
    final list = data as List<dynamic>;
    return list
        .map((e) => ServiceItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<QueueToken> bookToken({
    required int serviceId,
    String? scheduledSlot,
  }) async {
    if (demoMode) {
      return _demo.bookToken(serviceId: serviceId, scheduledSlot: scheduledSlot);
    }
      final data = await _api.post(
        '/tokens',
        data: {
          'service_id': serviceId,
          'scheduled_slot': ?scheduledSlot,
        },
      );
    return QueueToken.fromJson(data as Map<String, dynamic>);
  }

  Future<List<QueueToken>> getMyTokens({String filter = 'all'}) async {
    if (demoMode) {
      return _demo.getMyTokens(filter: filter);
    }
    final data = await _api.get(
      '/tokens/my',
      queryParameters: {'status': filter},
    );
    final list = data as List<dynamic>;
    return list
        .map((e) => QueueToken.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<QueueToken> getTokenDetails(int tokenId) async {
    if (demoMode) {
      return _demo.getTokenDetails(tokenId);
    }
    final data = await _api.get('/tokens/$tokenId');
    return QueueToken.fromJson(data as Map<String, dynamic>);
  }

  Future<void> cancelToken(int tokenId) async {
    if (demoMode) {
      _demo.cancelToken(tokenId);
      return;
    }
    await _api.patch('/tokens/$tokenId/cancel');
  }

  Future<QueueToken> rescheduleToken(
    int tokenId, {
    String? scheduledSlot,
    bool requeue = false,
  }) async {
    if (demoMode) {
      return _demo.rescheduleToken(
        tokenId,
        scheduledSlot: scheduledSlot,
        requeue: requeue,
      );
    }
    await _api.patch(
      '/tokens/$tokenId/reschedule',
      data: {
        'scheduled_slot': ?scheduledSlot,
        'requeue': requeue,
      },
    );
    return getTokenDetails(tokenId);
  }

  // --- Admin endpoints ---

  Future<AdminDashboardStats> getAdminDashboard() async {
    if (demoMode) return _demo.getAdminDashboard();
    final data = await _api.get('/admin/dashboard');
    return AdminDashboardStats.fromJson(data as Map<String, dynamic>);
  }

  Future<ServiceQueueState> getAdminServiceQueue(int serviceId) async {
    if (demoMode) return _demo.getAdminServiceQueue(serviceId);
    final data = await _api.get('/admin/queue/$serviceId');
    return ServiceQueueState.fromJson(data as Map<String, dynamic>);
  }

  Future<WaitingQueueEntry?> callNext(int serviceId) async {
    if (demoMode) return _demo.callNext(serviceId);
    final data = await _api.post('/admin/queue/$serviceId/call-next');
    final map = data as Map<String, dynamic>;
    if (map['called_token'] == null) return null;
    return WaitingQueueEntry.fromJson(
      map['called_token'] as Map<String, dynamic>,
    );
  }

  Future<void> completeToken(int tokenId) async {
    if (demoMode) {
      _demo.completeToken(tokenId);
      return;
    }
    await _api.patch('/admin/tokens/$tokenId/complete');
  }

  Future<void> skipToken(int tokenId) async {
    if (demoMode) {
      _demo.skipToken(tokenId);
      return;
    }
    await _api.patch('/admin/tokens/$tokenId/skip');
  }

  Future<List<ServiceItem>> getAdminServices() async {
    if (demoMode) return _demo.getAllServices();
    final data = await _api.get('/admin/services');
    final list = data as List<dynamic>;
    return list
        .map((e) => ServiceItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ServiceItem> createService({
    required int orgId,
    required String name,
    required String codePrefix,
    required int avgServiceTimeMin,
    required String openTime,
    required String closeTime,
  }) async {
    if (demoMode) {
      return _demo.createService(
        orgId: orgId,
        name: name,
        codePrefix: codePrefix,
        avgServiceTimeMin: avgServiceTimeMin,
        openTime: openTime,
        closeTime: closeTime,
      );
    }
    final data = await _api.post(
      '/admin/services',
      data: {
        'org_id': orgId,
        'name': name,
        'code_prefix': codePrefix,
        'avg_service_time_min': avgServiceTimeMin,
        'open_time': openTime,
        'close_time': closeTime,
      },
    );
    return ServiceItem.fromJson(data as Map<String, dynamic>);
  }

  Future<ServiceItem> toggleServiceActive(int serviceId, bool isActive) async {
    if (demoMode) {
      return _demo.toggleServiceActive(serviceId, isActive);
    }
    final data = await _api.put(
      '/admin/services/$serviceId',
      data: {'is_active': isActive},
    );
    return ServiceItem.fromJson(data as Map<String, dynamic>);
  }

  Future<ReportsData> getReports({String? from, String? to}) async {
    if (demoMode) return _demo.getReports(from: from, to: to);
    final data = await _api.get(
      '/admin/reports',
      queryParameters: {
        'from': ?from,
        'to': ?to,
      },
    );
    return ReportsData.fromJson(data as Map<String, dynamic>);
  }

  Future<QrPreviewData> verifyQr(String qrValue) async {
    if (demoMode) return _demo.verifyQr(qrValue);
    final data = await _api.post(
      '/tokens/verify-qr',
      data: {'qr_code_value': qrValue},
    );
    return QrPreviewData.fromJson(data as Map<String, dynamic>);
  }

  Future<void> confirmQrCheckin(String qrValue) async {
    if (demoMode) {
      _demo.confirmQrCheckin(qrValue);
      return;
    }
    await _api.post(
      '/tokens/checkin',
      data: {'qr_code_value': qrValue},
    );
  }
}

class _DemoStore {
  _DemoStore() {
    reset();
  }

  late List<Organization> _orgs;
  late List<ServiceItem> _services;
  late List<QueueToken> _userTokens;
  late List<WaitingQueueEntry> _waitingList;
  WaitingQueueEntry? _nowServing;
  int _nextTokenNum = 46;
  int _nextServiceId = 10;

  void reset() {
    _orgs = [
      const Organization(
        id: 1,
        name: 'City Hospital',
        type: 'hospital',
        address: '142 Healthcare Blvd, Sector 4',
        phone: '+91-11-2654-8800',
        openTime: '00:00',
        closeTime: '23:59',
        isOpenNow: true,
        distanceKm: 1.2,
        currentQueueLength: 14,
        serviceCount: 3,
      ),
      const Organization(
        id: 2,
        name: 'State National Bank',
        type: 'bank',
        address: '22 Financial Plaza, MG Road',
        phone: '+91-11-2345-6700',
        openTime: '09:30',
        closeTime: '17:30',
        isOpenNow: true,
        distanceKm: 2.4,
        currentQueueLength: 8,
        serviceCount: 3,
      ),
      const Organization(
        id: 3,
        name: 'CarePlus Dental & Eye Clinic',
        type: 'clinic',
        address: '88 Green Park Avenue',
        phone: '+91-11-4100-9911',
        openTime: '09:00',
        closeTime: '21:00',
        isOpenNow: true,
        distanceKm: 0.8,
        currentQueueLength: 5,
        serviceCount: 2,
      ),
      const Organization(
        id: 4,
        name: 'Civic Passport & RTO Office',
        type: 'government',
        address: '10 Central Secretariat Road',
        phone: '+91-11-2200-4455',
        openTime: '09:00',
        closeTime: '17:30',
        isOpenNow: false,
        distanceKm: 4.1,
        currentQueueLength: 19,
        serviceCount: 2,
      ),
      const Organization(
        id: 5,
        name: 'Metro Telecom Service Hub',
        type: 'other',
        address: '55 Tech Square, Ground Floor',
        phone: '+91-11-4900-1200',
        openTime: '10:00',
        closeTime: '20:00',
        isOpenNow: true,
        distanceKm: 1.9,
        currentQueueLength: 3,
        serviceCount: 1,
      ),
    ];

    _services = [
      const ServiceItem(
        id: 1,
        orgId: 1,
        orgName: 'City Hospital',
        name: 'OPD',
        description: 'General outpatient consultation',
        codePrefix: 'A',
        avgServiceTimeMin: 5,
        effectiveAvgServiceTimeMin: 5,
        openTime: '08:00',
        closeTime: '20:00',
        isActive: true,
        isOpenNow: true,
        currentQueueCount: 5,
        estimatedWaitMin: 25,
        nowServingCode: 'A-039',
        timeSlots: ['10:00 AM', '10:30 AM', '11:00 AM', '11:30 AM', '12:00 PM'],
      ),
      const ServiceItem(
        id: 2,
        orgId: 1,
        orgName: 'City Hospital',
        name: 'Lab',
        description: 'Blood tests and pathology diagnostics',
        codePrefix: 'L',
        avgServiceTimeMin: 8,
        effectiveAvgServiceTimeMin: 8,
        openTime: '07:00',
        closeTime: '19:00',
        isActive: true,
        isOpenNow: true,
        currentQueueCount: 4,
        estimatedWaitMin: 32,
        nowServingCode: 'L-012',
        timeSlots: ['10:00 AM', '10:30 AM', '11:00 AM', '11:30 AM'],
      ),
      const ServiceItem(
        id: 3,
        orgId: 1,
        orgName: 'City Hospital',
        name: 'Pharmacy',
        description: 'Prescription medication pickup',
        codePrefix: 'P',
        avgServiceTimeMin: 4,
        effectiveAvgServiceTimeMin: 4,
        openTime: '00:00',
        closeTime: '23:59',
        isActive: true,
        isOpenNow: true,
        currentQueueCount: 5,
        estimatedWaitMin: 20,
        nowServingCode: 'P-021',
        timeSlots: ['10:00 AM', '10:30 AM', '11:00 AM'],
      ),
      const ServiceItem(
        id: 4,
        orgId: 2,
        orgName: 'State National Bank',
        name: 'Cash Deposit',
        description: 'Cash & cheque counter transactions',
        codePrefix: 'C',
        avgServiceTimeMin: 4,
        effectiveAvgServiceTimeMin: 4,
        openTime: '09:30',
        closeTime: '17:00',
        isActive: true,
        isOpenNow: true,
        currentQueueCount: 3,
        estimatedWaitMin: 12,
        nowServingCode: 'C-014',
        timeSlots: ['10:00 AM', '10:30 AM', '11:00 AM', '11:30 AM'],
      ),
      const ServiceItem(
        id: 5,
        orgId: 2,
        orgName: 'State National Bank',
        name: 'Loan Desk',
        description: 'Personal & home loan advisory',
        codePrefix: 'N',
        avgServiceTimeMin: 12,
        effectiveAvgServiceTimeMin: 12,
        openTime: '10:00',
        closeTime: '17:00',
        isActive: true,
        isOpenNow: true,
        currentQueueCount: 2,
        estimatedWaitMin: 24,
        nowServingCode: 'N-004',
        timeSlots: ['10:30 AM', '11:00 AM', '12:00 PM'],
      ),
      const ServiceItem(
        id: 6,
        orgId: 3,
        orgName: 'CarePlus Dental & Eye Clinic',
        name: 'Dental Consultation',
        description: 'Routine checkup and scaling',
        codePrefix: 'D',
        avgServiceTimeMin: 15,
        effectiveAvgServiceTimeMin: 15,
        openTime: '09:00',
        closeTime: '21:00',
        isActive: true,
        isOpenNow: true,
        currentQueueCount: 2,
        estimatedWaitMin: 30,
        nowServingCode: 'D-008',
        timeSlots: ['11:00 AM', '11:30 AM', '12:00 PM'],
      ),
      const ServiceItem(
        id: 7,
        orgId: 4,
        orgName: 'Civic Passport & RTO Office',
        name: 'Document Verification',
        description: 'Biometrics and identity verification',
        codePrefix: 'G',
        avgServiceTimeMin: 6,
        effectiveAvgServiceTimeMin: 6,
        openTime: '09:00',
        closeTime: '17:30',
        isActive: false,
        isOpenNow: false,
        currentQueueCount: 0,
        estimatedWaitMin: 0,
        nowServingCode: 'G-019',
        timeSlots: ['09:30 AM', '10:00 AM', '10:30 AM'],
      ),
      const ServiceItem(
        id: 8,
        orgId: 5,
        orgName: 'Metro Telecom Service Hub',
        name: 'SIM & Support Desk',
        description: 'eSIM activation and billing help',
        codePrefix: 'M',
        avgServiceTimeMin: 5,
        effectiveAvgServiceTimeMin: 5,
        openTime: '10:00',
        closeTime: '20:00',
        isActive: true,
        isOpenNow: true,
        currentQueueCount: 3,
        estimatedWaitMin: 15,
        nowServingCode: 'M-009',
        timeSlots: ['10:30 AM', '11:00 AM', '11:30 AM'],
      ),
    ];

    _userTokens = [
      QueueToken(
        id: 101,
        serviceId: 1,
        userId: 1,
        tokenNumber: 45,
        tokenCode: 'A-045',
        date: '2026-12-07',
        status: 'waiting',
        qrCodeValue: 'QE1:101:1:2026-12-07:demo-signature',
        scheduledSlot: '10:30 AM',
        peopleAhead: 5,
        position: 6,
        estimatedWaitMin: 25,
        progress: 0.62,
        nowServingCode: 'A-039',
        counterName: 'Counter 2',
        serviceName: 'OPD',
        orgName: 'City Hospital',
        orgAddress: '142 Healthcare Blvd, Sector 4',
        userName: 'Gautam Vaja',
        turnStatusLabel: 'Waiting',
        bookedAt: DateTime.now().subtract(const Duration(minutes: 14)),
      ),
      QueueToken(
        id: 98,
        serviceId: 4,
        userId: 1,
        tokenNumber: 14,
        tokenCode: 'C-014',
        date: '2026-12-04',
        status: 'completed',
        qrCodeValue: 'QE1:98:4:2026-12-04:demo-signature',
        scheduledSlot: '11:00 AM',
        peopleAhead: 0,
        position: 0,
        estimatedWaitMin: 0,
        progress: 1.0,
        counterName: 'Counter 1',
        serviceName: 'Cash Deposit',
        orgName: 'State National Bank',
        orgAddress: '22 Financial Plaza, MG Road',
        userName: 'Gautam Vaja',
        turnStatusLabel: 'Completed',
        bookedAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      QueueToken(
        id: 94,
        serviceId: 6,
        userId: 1,
        tokenNumber: 9,
        tokenCode: 'D-009',
        date: '2026-12-01',
        status: 'cancelled',
        qrCodeValue: 'QE1:94:6:2026-12-01:demo-signature',
        scheduledSlot: '04:00 PM',
        peopleAhead: 0,
        position: 0,
        estimatedWaitMin: 0,
        progress: 0.0,
        counterName: 'Counter 1',
        serviceName: 'Dental Consultation',
        orgName: 'CarePlus Dental & Eye Clinic',
        orgAddress: '88 Green Park Avenue',
        userName: 'Gautam Vaja',
        turnStatusLabel: 'Cancelled',
        bookedAt: DateTime.now().subtract(const Duration(days: 6)),
      ),
    ];

    _nowServing = const WaitingQueueEntry(
      id: 100,
      tokenNumber: 39,
      tokenCode: 'A-039',
      status: 'serving',
      userName: 'Ananya Patel',
      userPhone: '+91 98250 11223',
      waitingMinutes: 18,
      counterName: 'Counter 2',
    );

    _waitingList = [
      const WaitingQueueEntry(
        id: 102,
        tokenNumber: 40,
        tokenCode: 'A-040',
        status: 'waiting',
        userName: 'Aarav Mehta',
        userPhone: '+91 98111 12233',
        waitingMinutes: 22,
      ),
      const WaitingQueueEntry(
        id: 103,
        tokenNumber: 41,
        tokenCode: 'A-041',
        status: 'waiting',
        userName: 'Priya Nair',
        userPhone: '+91 98222 33445',
        waitingMinutes: 19,
      ),
      const WaitingQueueEntry(
        id: 104,
        tokenNumber: 42,
        tokenCode: 'A-042',
        status: 'waiting',
        userName: 'Rohan Desai',
        userPhone: '+91 98333 44556',
        waitingMinutes: 15,
      ),
      const WaitingQueueEntry(
        id: 101,
        tokenNumber: 45,
        tokenCode: 'A-045',
        status: 'waiting',
        userName: 'Gautam Vaja',
        userPhone: '+91 98765 43210',
        waitingMinutes: 11,
      ),
    ];
  }

  AppUser login({
    required String role,
    required String name,
    required String phone,
    required String email,
  }) {
    return AppUser(
      id: role == 'admin' ? 2 : 1,
      firebaseUid: role == 'admin' ? 'admin-demo-uid' : 'user-gautam-uid',
      name: name,
      phone: phone,
      email: email,
      role: role,
    );
  }

  List<Organization> getOrganizations({
    String search = '',
    String type = 'all',
  }) {
    return _orgs.where((o) {
      final matchType = type == 'all' || o.type == type;
      final q = search.trim().toLowerCase();
      final matchSearch = q.isEmpty ||
          o.name.toLowerCase().contains(q) ||
          o.address.toLowerCase().contains(q) ||
          o.type.toLowerCase().contains(q);
      return matchType && matchSearch;
    }).toList();
  }

  List<ServiceItem> getServicesForOrg(int orgId) {
    return _services.where((s) => s.orgId == orgId).toList();
  }

  List<ServiceItem> getAllServices() => List<ServiceItem>.from(_services);

  QueueToken bookToken({required int serviceId, String? scheduledSlot}) {
    final svcIdx = _services.indexWhere((s) => s.id == serviceId);
    final svc = _services[svcIdx];
    final num = _nextTokenNum++;
    final code = '${svc.codePrefix}-${num.toString().padLeft(3, '0')}';
    final id = 200 + num;
    final ahead = svc.currentQueueCount;
    final wait = ahead * svc.effectiveAvgServiceTimeMin;

    final token = QueueToken(
      id: id,
      serviceId: serviceId,
      userId: 1,
      tokenNumber: num,
      tokenCode: code,
      date: '2026-12-07',
      status: 'waiting',
      qrCodeValue: 'QE1:$id:$serviceId:2026-12-07:demo-signature',
      scheduledSlot: scheduledSlot ?? '10:30 AM',
      peopleAhead: ahead,
      position: ahead + 1,
      estimatedWaitMin: wait,
      progress: 0.25,
      nowServingCode: svc.nowServingCode,
      counterName: 'Counter 1',
      serviceName: svc.name,
      orgName: svc.orgName,
      orgAddress: _orgs.firstWhere((o) => o.id == svc.orgId).address,
      userName: 'Gautam Vaja',
      turnStatusLabel: ahead <= 2 ? 'Almost your turn' : 'Waiting',
      bookedAt: DateTime.now(),
    );

    _userTokens.insert(0, token);
    _services[svcIdx] = svc.copyWith(
      currentQueueCount: svc.currentQueueCount + 1,
      estimatedWaitMin: (svc.currentQueueCount + 1) * svc.avgServiceTimeMin,
    );
    _waitingList.add(
      WaitingQueueEntry(
        id: id,
        tokenNumber: num,
        tokenCode: code,
        status: 'waiting',
        userName: 'Gautam Vaja',
        userPhone: '+91 98765 43210',
        waitingMinutes: 0,
      ),
    );
    return token;
  }

  List<QueueToken> getMyTokens({String filter = 'all'}) {
    return _userTokens.where((t) {
      if (filter == 'active') return t.isActive;
      if (filter == 'completed') return t.status == 'completed';
      if (filter == 'cancelled') {
        return t.status == 'cancelled' ||
            t.status == 'skipped' ||
            t.status == 'no_show';
      }
      return true;
    }).toList();
  }

  QueueToken getTokenDetails(int tokenId) {
    return _userTokens.firstWhere(
      (t) => t.id == tokenId,
      orElse: () => _userTokens.first,
    );
  }

  void cancelToken(int tokenId) {
    final idx = _userTokens.indexWhere((t) => t.id == tokenId);
    if (idx != -1) {
      _userTokens[idx] = _userTokens[idx].copyWith(
        status: 'cancelled',
        turnStatusLabel: 'Cancelled',
        progress: 0.0,
      );
    }
    _waitingList.removeWhere((w) => w.id == tokenId);
  }

  QueueToken rescheduleToken(
    int tokenId, {
    String? scheduledSlot,
    bool requeue = false,
  }) {
    final idx = _userTokens.indexWhere((t) => t.id == tokenId);
    if (idx != -1) {
      _userTokens[idx] = _userTokens[idx].copyWith(
        scheduledSlot: scheduledSlot ?? _userTokens[idx].scheduledSlot,
      );
      return _userTokens[idx];
    }
    return _userTokens.first;
  }

  AdminDashboardStats getAdminDashboard() {
    return AdminDashboardStats(
      totalTokensToday: 42 + _waitingList.length,
      waitingCount: _waitingList.length,
      servedCount: 38,
      avgWaitTimeMin: 12,
      hourlyTokens: const [
        HourlyCount(hour: 9, count: 6),
        HourlyCount(hour: 10, count: 14),
        HourlyCount(hour: 11, count: 19),
        HourlyCount(hour: 12, count: 11),
        HourlyCount(hour: 13, count: 8),
        HourlyCount(hour: 14, count: 15),
        HourlyCount(hour: 15, count: 12),
      ],
      services: List<ServiceItem>.from(_services),
    );
  }

  ServiceQueueState getAdminServiceQueue(int serviceId) {
    final svc = _services.firstWhere(
      (s) => s.id == serviceId,
      orElse: () => _services.first,
    );
    return ServiceQueueState(
      service: svc,
      nowServing: _nowServing,
      waitingList: List<WaitingQueueEntry>.from(_waitingList),
    );
  }

  WaitingQueueEntry? callNext(int serviceId) {
    if (_waitingList.isEmpty) return null;
    final next = _waitingList.removeAt(0);
    _nowServing = WaitingQueueEntry(
      id: next.id,
      tokenNumber: next.tokenNumber,
      tokenCode: next.tokenCode,
      status: 'called',
      userName: next.userName,
      userPhone: next.userPhone,
      waitingMinutes: next.waitingMinutes,
      counterName: 'Counter 2',
    );
    final idx = _userTokens.indexWhere((t) => t.id == next.id);
    if (idx != -1) {
      _userTokens[idx] = _userTokens[idx].copyWith(
        status: 'called',
        peopleAhead: 0,
        estimatedWaitMin: 0,
        progress: 1.0,
        turnStatusLabel: 'Called',
        nowServingCode: next.tokenCode,
      );
    } else {
      // Advance user's active tokens slightly in demo mode
      for (int i = 0; i < _userTokens.length; i++) {
        if (_userTokens[i].status == 'waiting' &&
            _userTokens[i].peopleAhead > 0) {
          final newAhead = _userTokens[i].peopleAhead - 1;
          _userTokens[i] = _userTokens[i].copyWith(
            peopleAhead: newAhead,
            estimatedWaitMin: newAhead * 5,
            progress: newAhead == 0 ? 0.95 : (1 - newAhead / 8).clamp(0.2, 0.9),
            nowServingCode: next.tokenCode,
            turnStatusLabel: newAhead <= 2 ? 'Almost your turn' : 'Waiting',
          );
        }
      }
    }
    return _nowServing;
  }

  void completeToken(int tokenId) {
    if (_nowServing?.id == tokenId) {
      _nowServing = null;
    }
    _waitingList.removeWhere((w) => w.id == tokenId);
    final idx = _userTokens.indexWhere((t) => t.id == tokenId);
    if (idx != -1) {
      _userTokens[idx] = _userTokens[idx].copyWith(
        status: 'completed',
        turnStatusLabel: 'Completed',
        progress: 1.0,
      );
    }
  }

  void skipToken(int tokenId) {
    if (_nowServing?.id == tokenId) {
      _nowServing = null;
    }
    _waitingList.removeWhere((w) => w.id == tokenId);
    final idx = _userTokens.indexWhere((t) => t.id == tokenId);
    if (idx != -1) {
      _userTokens[idx] = _userTokens[idx].copyWith(
        status: 'skipped',
        turnStatusLabel: 'Skipped',
        progress: 0.0,
      );
    }
  }

  ServiceItem createService({
    required int orgId,
    required String name,
    required String codePrefix,
    required int avgServiceTimeMin,
    required String openTime,
    required String closeTime,
  }) {
    final org = _orgs.firstWhere(
      (o) => o.id == orgId,
      orElse: () => _orgs.first,
    );
    final item = ServiceItem(
      id: _nextServiceId++,
      orgId: org.id,
      orgName: org.name,
      name: name,
      codePrefix: codePrefix.toUpperCase(),
      avgServiceTimeMin: avgServiceTimeMin,
      effectiveAvgServiceTimeMin: avgServiceTimeMin,
      openTime: openTime,
      closeTime: closeTime,
      isActive: true,
      isOpenNow: true,
      timeSlots: const ['10:00 AM', '10:30 AM', '11:00 AM'],
    );
    _services.add(item);
    return item;
  }

  ServiceItem toggleServiceActive(int serviceId, bool isActive) {
    final idx = _services.indexWhere((s) => s.id == serviceId);
    final updated = _services[idx].copyWith(
      isActive: isActive,
      isOpenNow: isActive,
    );
    _services[idx] = updated;
    return updated;
  }

  ReportsData getReports({String? from, String? to}) {
    return ReportsData(
      from: from ?? '2026-12-01',
      to: to ?? '2026-12-07',
      totalTokens: 284,
      completedTokens: 259,
      avgWaitingTimeMin: 14,
      noShowRate: 4.9,
      dailyTokens: const [
        DailyTokenReport(date: 'Mon', total: 36, completed: 33),
        DailyTokenReport(date: 'Tue', total: 42, completed: 39),
        DailyTokenReport(date: 'Wed', total: 38, completed: 35),
        DailyTokenReport(date: 'Thu', total: 47, completed: 43),
        DailyTokenReport(date: 'Fri', total: 51, completed: 46),
        DailyTokenReport(date: 'Sat', total: 44, completed: 40),
        DailyTokenReport(date: 'Sun', total: 26, completed: 23),
      ],
      peakHours: const [
        HourlyCount(hour: 9, count: 18),
        HourlyCount(hour: 10, count: 44),
        HourlyCount(hour: 11, count: 52),
        HourlyCount(hour: 12, count: 31),
        HourlyCount(hour: 14, count: 39),
        HourlyCount(hour: 15, count: 29),
        HourlyCount(hour: 16, count: 22),
      ],
    );
  }

  QrPreviewData verifyQr(String qrValue) {
    if (!qrValue.startsWith('QE1:')) {
      throw const ApiException('Invalid QueueEase QR code');
    }
    final matching = _userTokens.isNotEmpty ? _userTokens.first : null;
    return QrPreviewData(
      id: matching?.id ?? 101,
      tokenCode: matching?.tokenCode ?? 'A-045',
      userName: 'Gautam Vaja',
      serviceName: matching?.serviceName ?? 'OPD',
      orgName: matching?.orgName ?? 'City Hospital',
      status: matching?.status ?? 'waiting',
    );
  }

  void confirmQrCheckin(String qrValue) {
    final preview = verifyQr(qrValue);
    _waitingList.removeWhere((w) => w.id == preview.id);
    _nowServing = WaitingQueueEntry(
      id: preview.id,
      tokenNumber: 45,
      tokenCode: preview.tokenCode,
      status: 'serving',
      userName: preview.userName,
      waitingMinutes: 12,
      counterName: 'Counter 1',
    );
    final idx = _userTokens.indexWhere((t) => t.id == preview.id);
    if (idx != -1) {
      _userTokens[idx] = _userTokens[idx].copyWith(
        status: 'serving',
        peopleAhead: 0,
        estimatedWaitMin: 0,
        progress: 1.0,
        turnStatusLabel: 'Called',
      );
    }
  }
}
