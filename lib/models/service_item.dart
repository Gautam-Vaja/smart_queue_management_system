class ServiceItem {
  final int id;
  final int orgId;
  final String orgName;
  final String name;
  final String description;
  final String codePrefix;
  final int avgServiceTimeMin;
  final int effectiveAvgServiceTimeMin;
  final String openTime;
  final String closeTime;
  final bool isActive;
  final bool isOpenNow;
  final int currentQueueCount;
  final int estimatedWaitMin;
  final String? nowServingCode;
  final List<String> timeSlots;

  const ServiceItem({
    required this.id,
    required this.orgId,
    this.orgName = '',
    required this.name,
    this.description = '',
    this.codePrefix = 'A',
    this.avgServiceTimeMin = 5,
    this.effectiveAvgServiceTimeMin = 5,
    this.openTime = '09:00',
    this.closeTime = '17:00',
    this.isActive = true,
    this.isOpenNow = true,
    this.currentQueueCount = 0,
    this.estimatedWaitMin = 0,
    this.nowServingCode,
    this.timeSlots = const [],
  });

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    final slotsRaw = json['time_slots'] as List<dynamic>? ?? const [];
    return ServiceItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      orgId: (json['org_id'] as num?)?.toInt() ?? 0,
      orgName: (json['org_name'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      codePrefix: (json['code_prefix'] ?? 'A').toString(),
      avgServiceTimeMin: (json['avg_service_time_min'] as num?)?.toInt() ?? 5,
      effectiveAvgServiceTimeMin:
          (json['effective_avg_service_time_min'] as num?)?.toInt() ??
              (json['avg_service_time_min'] as num?)?.toInt() ??
              5,
      openTime: (json['open_time'] ?? '09:00').toString(),
      closeTime: (json['close_time'] ?? '17:00').toString(),
      isActive: json['is_active'] as bool? ?? true,
      isOpenNow: json['is_open_now'] as bool? ?? (json['is_active'] as bool? ?? true),
      currentQueueCount: (json['current_queue_count'] as num?)?.toInt() ?? 0,
      estimatedWaitMin: (json['estimated_wait_min'] as num?)?.toInt() ?? 0,
      nowServingCode: json['now_serving_code']?.toString(),
      timeSlots: slotsRaw.map((e) => e.toString()).toList(),
    );
  }

  ServiceItem copyWith({
    String? name,
    String? description,
    String? codePrefix,
    int? avgServiceTimeMin,
    String? openTime,
    String? closeTime,
    bool? isActive,
    bool? isOpenNow,
    int? currentQueueCount,
    int? estimatedWaitMin,
  }) {
    return ServiceItem(
      id: id,
      orgId: orgId,
      orgName: orgName,
      name: name ?? this.name,
      description: description ?? this.description,
      codePrefix: codePrefix ?? this.codePrefix,
      avgServiceTimeMin: avgServiceTimeMin ?? this.avgServiceTimeMin,
      effectiveAvgServiceTimeMin:
          effectiveAvgServiceTimeMin,
      openTime: openTime ?? this.openTime,
      closeTime: closeTime ?? this.closeTime,
      isActive: isActive ?? this.isActive,
      isOpenNow: isOpenNow ?? this.isOpenNow,
      currentQueueCount: currentQueueCount ?? this.currentQueueCount,
      estimatedWaitMin: estimatedWaitMin ?? this.estimatedWaitMin,
      nowServingCode: nowServingCode,
      timeSlots: timeSlots,
    );
  }
}
