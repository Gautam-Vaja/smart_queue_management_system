class AppUser {
  final int id;
  final String firebaseUid;
  final String name;
  final String phone;
  final String email;
  final String role;
  final bool notificationsEnabled;
  final String preferredLanguage;

  const AppUser({
    required this.id,
    required this.firebaseUid,
    required this.name,
    required this.phone,
    required this.email,
    required this.role,
    this.notificationsEnabled = true,
    this.preferredLanguage = 'en',
  });

  bool get isAdminOrStaff => role == 'admin' || role == 'staff';

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'User';
    return trimmed.split(' ').first;
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      firebaseUid: (json['firebase_uid'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      notificationsEnabled: json['notifications_enabled'] as bool? ?? true,
      preferredLanguage: (json['preferred_language'] ?? 'en').toString(),
    );
  }

  AppUser copyWith({
    String? name,
    String? phone,
    String? email,
    String? role,
    bool? notificationsEnabled,
    String? preferredLanguage,
  }) {
    return AppUser(
      id: id,
      firebaseUid: firebaseUid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
    );
  }
}
