import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_queue_management_system/controllers/auth_controller.dart';
import 'package:smart_queue_management_system/core/constants.dart';
import 'package:smart_queue_management_system/main.dart';
import 'package:smart_queue_management_system/services/queue_api_service.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  void useAndroidViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('Onboarding renders slides and Skip navigates to Login', (
    WidgetTester tester,
  ) async {
    useAndroidViewport(tester);

    await tester.pumpWidget(
      const QueueEaseApp(
        initialRoute: AppRoutes.onboarding,
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Book a token online'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Track your queue live'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to QueueEase'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('User home, service selection, and token booking flow work', (
    WidgetTester tester,
  ) async {
    useAndroidViewport(tester);

    registerAppDependencies();
    final api = Get.find<QueueApiService>();
    final auth = Get.find<AuthController>();
    auth.currentUser.value = api.demoLogin(role: 'user');
    auth.isDemoMode.value = true;

    await tester.pumpWidget(
      const QueueEaseApp(
        initialRoute: AppRoutes.userHome,
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello, Gautam'), findsOneWidget);
    expect(find.text('City Hospital'), findsOneWidget);

    await tester.tap(find.text('City Hospital'));
    await tester.pumpAndSettle();

    expect(find.text('Available Services'), findsOneWidget);
    expect(find.text('OPD'), findsOneWidget);

    await tester.tap(find.text('Book Token').first);
    await tester.pumpAndSettle();

    expect(find.text('Get Token'), findsOneWidget);
    await tester.tap(find.text('Get Token'));
    await tester.pumpAndSettle();

    expect(find.text('Token Booked!'), findsOneWidget);
    await tester.tap(find.text('Track Live Queue'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Check-in QR Code'), 200);
    expect(find.text('Check-in QR Code'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Cancel Token'), 200);
    expect(find.text('Cancel Token'), findsOneWidget);
  });

  testWidgets('Admin dashboard and Queue Manager Call Next work', (
    WidgetTester tester,
  ) async {
    useAndroidViewport(tester);

    registerAppDependencies();
    final api = Get.find<QueueApiService>();
    final auth = Get.find<AuthController>();
    auth.currentUser.value = api.demoLogin(
      role: 'admin',
      name: 'QueueEase Admin',
    );
    auth.isDemoMode.value = true;

    await tester.pumpWidget(
      const QueueEaseApp(
        initialRoute: AppRoutes.adminShell,
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin Dashboard'), findsOneWidget);
    expect(find.text('Total Tokens Today'), findsOneWidget);
    expect(find.text('Tokens per Hour'), findsOneWidget);

    await tester.tap(find.text('Queue').last);
    await tester.pumpAndSettle();

    expect(find.text('NOW SERVING'), findsOneWidget);
    expect(find.text('A-039'), findsOneWidget);

    await tester.tap(find.text('Call Next'));
    await tester.pumpAndSettle();

    expect(find.text('A-040'), findsOneWidget);

    await tester.tap(find.text('Services').last);
    await tester.pumpAndSettle();
    expect(find.text('Service Management'), findsOneWidget);

    await tester.tap(find.text('Reports').last);
    await tester.pumpAndSettle();
    expect(find.text('Reports & Analytics'), findsOneWidget);
    expect(find.text('Avg Waiting Time'), findsOneWidget);
  });

  testWidgets('History and Profile tabs render cleanly', (
    WidgetTester tester,
  ) async {
    useAndroidViewport(tester);

    registerAppDependencies();
    final api = Get.find<QueueApiService>();
    final auth = Get.find<AuthController>();
    auth.currentUser.value = api.demoLogin(role: 'user');
    auth.isDemoMode.value = true;

    await tester.pumpWidget(
      const QueueEaseApp(
        initialRoute: AppRoutes.userHome,
        useGoogleFonts: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsAtLeastNWidgets(2));
    expect(find.text('Cancelled'), findsAtLeastNWidgets(2));
    expect(find.text('State National Bank'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });
}
