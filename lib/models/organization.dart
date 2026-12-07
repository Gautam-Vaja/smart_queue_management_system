class Organization {
  final int id;
  final String name;
  final String type;
  final String address;
  final String phone;
  final String openTime;
  final String closeTime;
  final bool isOpenNow;
  final double? distanceKm;
  final int currentQueueLength;
  final int serviceCount;

  const Organization({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    this.phone = '',
    this.openTime = '09:00',
    this.closeTime = '18:00',
    this.isOpenNow = true,
    this.distanceKm,
    this.currentQueueLength = 0,
    this.serviceCount = 0,
  });

  String get hoursLabel => '${_fmt(openTime)} - ${_fmt(closeTime)}';

  static String _fmt(String raw) {
    final parts = raw.split(':');
    if (parts.length < 2) return raw;
    final h = int.tryParse(parts[0]) ?? 9;
    final m = int.tryParse(parts[1]) ?? 0;
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '${h12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  factory Organization.fromJson(Map<String, dynamic> json) {
    return Organization(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? 'other').toString(),
      address: (json['address'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      openTime: (json['open_time'] ?? '09:00').toString(),
      closeTime: (json['close_time'] ?? '18:00').toString(),
      isOpenNow: json['is_open_now'] as bool? ?? true,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      currentQueueLength: (json['current_queue_length'] as num?)?.toInt() ?? 0,
      serviceCount: (json['service_count'] as num?)?.toInt() ?? 0,
    );
  }
}
