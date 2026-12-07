import 'service_item.dart';

class HourlyCount {
  final int hour;
  final int count;

  const HourlyCount({required this.hour, required this.count});

  factory HourlyCount.fromJson(Map<String, dynamic> json) {
    return HourlyCount(
      hour: (json['hour'] as num?)?.toInt() ?? 0,
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class DailyTokenReport {
  final String date;
  final int total;
  final int completed;

  const DailyTokenReport({
    required this.date,
    required this.total,
    required this.completed,
  });

  factory DailyTokenReport.fromJson(Map<String, dynamic> json) {
    return DailyTokenReport(
      date: (json['date'] ?? '').toString(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      completed: (json['completed'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminDashboardStats {
  final int totalTokensToday;
  final int waitingCount;
  final int servedCount;
  final int avgWaitTimeMin;
  final List<HourlyCount> hourlyTokens;
  final List<ServiceItem> services;

  const AdminDashboardStats({
    required this.totalTokensToday,
    required this.waitingCount,
    required this.servedCount,
    required this.avgWaitTimeMin,
    this.hourlyTokens = const [],
    this.services = const [],
  });

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) {
    final hourlyRaw = json['hourly_tokens'] as List<dynamic>? ?? const [];
    final servicesRaw = json['services'] as List<dynamic>? ?? const [];
    return AdminDashboardStats(
      totalTokensToday: (json['total_tokens_today'] as num?)?.toInt() ?? 0,
      waitingCount: (json['waiting_count'] as num?)?.toInt() ?? 0,
      servedCount: (json['served_count'] as num?)?.toInt() ?? 0,
      avgWaitTimeMin: (json['avg_wait_time_min'] as num?)?.toInt() ?? 0,
      hourlyTokens: hourlyRaw
          .map((e) => HourlyCount.fromJson(e as Map<String, dynamic>))
          .toList(),
      services: servicesRaw
          .map((e) => ServiceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class WaitingQueueEntry {
  final int id;
  final int tokenNumber;
  final String tokenCode;
  final String status;
  final String userName;
  final String userPhone;
  final int waitingMinutes;
  final String? counterName;

  const WaitingQueueEntry({
    required this.id,
    required this.tokenNumber,
    required this.tokenCode,
    required this.status,
    required this.userName,
    this.userPhone = '',
    this.waitingMinutes = 0,
    this.counterName,
  });

  factory WaitingQueueEntry.fromJson(Map<String, dynamic> json) {
    return WaitingQueueEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      tokenNumber: (json['token_number'] as num?)?.toInt() ?? 0,
      tokenCode: (json['token_code'] ?? '').toString(),
      status: (json['status'] ?? 'waiting').toString(),
      userName: (json['user_name'] ?? 'Guest').toString(),
      userPhone: (json['user_phone'] ?? '').toString(),
      waitingMinutes: (json['waiting_minutes'] as num?)?.toInt() ?? 0,
      counterName: json['counter_name']?.toString(),
    );
  }
}

class ServiceQueueState {
  final ServiceItem service;
  final WaitingQueueEntry? nowServing;
  final List<WaitingQueueEntry> waitingList;

  const ServiceQueueState({
    required this.service,
    this.nowServing,
    this.waitingList = const [],
  });

  factory ServiceQueueState.fromJson(Map<String, dynamic> json) {
    final waitingRaw = json['waiting_list'] as List<dynamic>? ?? const [];
    return ServiceQueueState(
      service: ServiceItem.fromJson(json['service'] as Map<String, dynamic>),
      nowServing: json['now_serving'] != null
          ? WaitingQueueEntry.fromJson(
              json['now_serving'] as Map<String, dynamic>,
            )
          : null,
      waitingList: waitingRaw
          .map((e) => WaitingQueueEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ReportsData {
  final String from;
  final String to;
  final int totalTokens;
  final int completedTokens;
  final int avgWaitingTimeMin;
  final double noShowRate;
  final List<DailyTokenReport> dailyTokens;
  final List<HourlyCount> peakHours;

  const ReportsData({
    required this.from,
    required this.to,
    required this.totalTokens,
    required this.completedTokens,
    required this.avgWaitingTimeMin,
    required this.noShowRate,
    this.dailyTokens = const [],
    this.peakHours = const [],
  });

  factory ReportsData.fromJson(Map<String, dynamic> json) {
    final dailyRaw = json['daily_tokens'] as List<dynamic>? ?? const [];
    final peakRaw = json['peak_hours'] as List<dynamic>? ?? const [];
    return ReportsData(
      from: (json['from'] ?? '').toString(),
      to: (json['to'] ?? '').toString(),
      totalTokens: (json['total_tokens'] as num?)?.toInt() ?? 0,
      completedTokens: (json['completed_tokens'] as num?)?.toInt() ?? 0,
      avgWaitingTimeMin: (json['avg_waiting_time_min'] as num?)?.toInt() ?? 0,
      noShowRate: (json['no_show_rate'] as num?)?.toDouble() ?? 0.0,
      dailyTokens: dailyRaw
          .map((e) => DailyTokenReport.fromJson(e as Map<String, dynamic>))
          .toList(),
      peakHours: peakRaw
          .map((e) => HourlyCount.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class QrPreviewData {
  final int id;
  final String tokenCode;
  final String userName;
  final String serviceName;
  final String orgName;
  final String status;

  const QrPreviewData({
    required this.id,
    required this.tokenCode,
    required this.userName,
    required this.serviceName,
    required this.orgName,
    required this.status,
  });

  factory QrPreviewData.fromJson(Map<String, dynamic> json) {
    return QrPreviewData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      tokenCode: (json['token_code'] ?? '').toString(),
      userName: (json['user_name'] ?? 'Customer').toString(),
      serviceName: (json['service_name'] ?? '').toString(),
      orgName: (json['org_name'] ?? '').toString(),
      status: (json['status'] ?? 'waiting').toString(),
    );
  }
}
