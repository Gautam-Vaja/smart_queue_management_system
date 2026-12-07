import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'controllers/admin_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/home_controller.dart';
import 'controllers/token_controller.dart';
import 'core/api_client.dart';
import 'core/app_theme.dart';
import 'core/constants.dart';
import 'core/socket_service.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/admin/qr_scanner_screen.dart';
import 'screens/admin/queue_manager_screen.dart';
import 'screens/admin/reports_screen.dart';
import 'screens/admin/service_management_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/onboarding_screen.dart';
import 'screens/auth/otp_screen.dart';
import 'screens/auth/profile_setup_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/user/book_token_screen.dart';
import 'screens/user/my_token_screen.dart';
import 'screens/user/service_selection_screen.dart';
import 'screens/user/user_shell.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/queue_api_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QueueEaseApp());
}

void registerAppDependencies() {
  if (!Get.isRegistered<ApiClient>()) {
    Get.put<ApiClient>(ApiClient(), permanent: true);
  }
  if (!Get.isRegistered<SocketService>()) {
    Get.put<SocketService>(SocketService(), permanent: true);
  }
  if (!Get.isRegistered<NotificationService>()) {
    Get.put<NotificationService>(NotificationService(), permanent: true);
  }
  if (!Get.isRegistered<AuthService>()) {
    Get.put<AuthService>(
      AuthService(apiClient: Get.find<ApiClient>()),
      permanent: true,
    );
  }
  if (!Get.isRegistered<QueueApiService>()) {
    Get.put<QueueApiService>(
      QueueApiService(apiClient: Get.find<ApiClient>()),
      permanent: true,
    );
  }
  if (!Get.isRegistered<AuthController>()) {
    Get.put<AuthController>(
      AuthController(
        authService: Get.find<AuthService>(),
        queueApi: Get.find<QueueApiService>(),
        notificationService: Get.find<NotificationService>(),
        socketService: Get.find<SocketService>(),
      ),
      permanent: true,
    );
  }
  if (!Get.isRegistered<HomeController>()) {
    Get.put<HomeController>(
      HomeController(queueApi: Get.find<QueueApiService>()),
      permanent: true,
    );
  }
  if (!Get.isRegistered<TokenController>()) {
    Get.put<TokenController>(
      TokenController(
        queueApi: Get.find<QueueApiService>(),
        socketService: Get.find<SocketService>(),
        notificationService: Get.find<NotificationService>(),
      ),
      permanent: true,
    );
  }
  if (!Get.isRegistered<AdminController>()) {
    Get.put<AdminController>(
      AdminController(queueApi: Get.find<QueueApiService>()),
      permanent: true,
    );
  }
}

class QueueEaseApp extends StatelessWidget {
  const QueueEaseApp({
    super.key,
    this.initialRoute = AppRoutes.splash,
    this.useGoogleFonts = true,
  });

  final String initialRoute;
  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    registerAppDependencies();

    final routes = <String, WidgetBuilder>{
      AppRoutes.splash: (_) => const SplashScreen(),
      AppRoutes.onboarding: (_) => const OnboardingScreen(),
      AppRoutes.login: (_) => const LoginScreen(),
      AppRoutes.otp: (_) => const OtpScreen(),
      AppRoutes.profileSetup: (_) => const ProfileSetupScreen(),
      AppRoutes.userHome: (_) => const UserShell(),
      AppRoutes.services: (_) => const ServiceSelectionScreen(),
      AppRoutes.bookToken: (_) => const BookTokenScreen(),
      AppRoutes.myToken: (_) => const MyTokenScreen(),
      AppRoutes.adminShell: (_) => const AdminShell(),
      AppRoutes.queueManager: (_) => const QueueManagerScreen(),
      AppRoutes.serviceManagement: (_) => const ServiceManagementScreen(),
      AppRoutes.reports: (_) => const ReportsScreen(),
      AppRoutes.qrScanner: (_) => const QrScannerScreen(),
    };

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: Get.key,
      navigatorObservers: [GetObserver()],
      theme: AppTheme.light(useGoogleFonts: useGoogleFonts),
      initialRoute: initialRoute,
      routes: routes,
    );
  }
}
