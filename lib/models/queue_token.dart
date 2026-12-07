class QueueToken {
  final int id;
  final int serviceId;
  final int userId;
  final int tokenNumber;
  final String tokenCode;
  final String date;
  final String status;
  final String qrCodeValue;
  final String? scheduledSlot;
  final int peopleAhead;
  final int position;
  final int estimatedWaitMin;
  final double progress;
  final String? nowServingCode;
  final String counterName;
  final String serviceName;
  final String orgName;
  final String orgAddress;
  final String userName;
  final String turnStatusLabel;
  final DateTime? bookedAt;

  const QueueToken({
    required this.id,
    required this.serviceId,
    required this.userId,
    required this.tokenNumber,
    required this.tokenCode,
    required this.date,
    required this.status,
    required this.qrCodeValue,
    this.scheduledSlot,
    this.peopleAhead = 0,
    this.position = 1,
    this.estimatedWaitMin = 0,
    this.progress = 0.25,
    this.nowServingCode,
    this.counterName = 'Counter 1',
    this.serviceName = '',
    this.orgName = '',
    this.orgAddress = '',
    this.userName = '',
    this.turnStatusLabel = 'Waiting',
    this.bookedAt,
  });

  bool get isActive =>
      status == 'waiting' || status == 'called' || status == 'serving';

  bool get isCalledOrServing => status == 'called' || status == 'serving';

  bool get isAlmostTurn => status == 'waiting' && peopleAhead <= 2;

  factory QueueToken.fromJson(Map<String, dynamic> json) {
    return QueueToken(
      id: (json['id'] as num?)?.toInt() ?? 0,
      serviceId: (json['service_id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      tokenNumber: (json['token_number'] as num?)?.toInt() ?? 0,
      tokenCode: (json['token_code'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      status: (json['status'] ?? 'waiting').toString(),
      qrCodeValue: (json['qr_code_value'] ?? '').toString(),
      scheduledSlot: json['scheduled_slot']?.toString(),
      peopleAhead: (json['people_ahead'] as num?)?.toInt() ?? 0,
      position: (json['position'] as num?)?.toInt() ?? 1,
      estimatedWaitMin: (json['estimated_wait_min'] as num?)?.toInt() ?? 0,
      progress: (json['progress'] as num?)?.toDouble() ?? 0.25,
      nowServingCode: json['now_serving_code']?.toString(),
      counterName: (json['counter_name'] ?? 'Counter 1').toString(),
      serviceName: (json['service_name'] ?? '').toString(),
      orgName: (json['org_name'] ?? '').toString(),
      orgAddress: (json['org_address'] ?? '').toString(),
      userName: (json['user_name'] ?? '').toString(),
      turnStatusLabel: (json['turn_status_label'] ?? 'Waiting').toString(),
      bookedAt: json['booked_at'] != null
          ? DateTime.tryParse(json['booked_at'].toString())
          : null,
    );
  }

  QueueToken copyWith({
    String? status,
    int? peopleAhead,
    int? position,
    int? estimatedWaitMin,
    double? progress,
    String? nowServingCode,
    String? counterName,
    String? scheduledSlot,
    String? turnStatusLabel,
  }) {
    return QueueToken(
      id: id,
      serviceId: serviceId,
      userId: userId,
      tokenNumber: tokenNumber,
      tokenCode: tokenCode,
      date: date,
      status: status ?? this.status,
      qrCodeValue: qrCodeValue,
      scheduledSlot: scheduledSlot ?? this.scheduledSlot,
      peopleAhead: peopleAhead ?? this.peopleAhead,
      position: position ?? this.position,
      estimatedWaitMin: estimatedWaitMin ?? this.estimatedWaitMin,
      progress: progress ?? this.progress,
      nowServingCode: nowServingCode ?? this.nowServingCode,
      counterName: counterName ?? this.counterName,
      serviceName: serviceName,
      orgName: orgName,
      orgAddress: orgAddress,
      userName: userName,
      turnStatusLabel: turnStatusLabel ?? this.turnStatusLabel,
      bookedAt: bookedAt,
    );
  }
}
