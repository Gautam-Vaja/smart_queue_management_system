import 'package:flutter/foundation.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'QueueEase';

  /// Override at runtime or build time with:
  /// flutter run --dart-define=API_BASE_URL=http://192.168.1.10:4000/api
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get defaultApiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4000/api';
    }
    return 'http://localhost:4000/api';
  }

  static String get defaultSocketUrl {
    final base = defaultApiBaseUrl;
    return base.endsWith('/api') ? base.substring(0, base.length - 4) : base;
  }

  static const List<Map<String, String>> orgCategories = [
    {'id': 'all', 'label': 'All'},
    {'id': 'hospital', 'label': 'Hospital'},
    {'id': 'bank', 'label': 'Bank'},
    {'id': 'clinic', 'label': 'Clinic'},
    {'id': 'government', 'label': 'Government'},
    {'id': 'other', 'label': 'Others'},
  ];

  static const double pagePadding = 16.0;
  static const double gridUnit = 8.0;
  static const double cardRadius = 16.0;
  static const double controlRadius = 12.0;
  static const double buttonHeight = 52.0;
}

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String profileSetup = '/profile-setup';
  static const String userHome = '/user';
  static const String services = '/services';
  static const String bookToken = '/book-token';
  static const String myToken = '/my-token';
  static const String adminShell = '/admin';
  static const String queueManager = '/admin/queue';
  static const String serviceManagement = '/admin/services';
  static const String reports = '/admin/reports';
  static const String qrScanner = '/admin/scan-qr';
}
