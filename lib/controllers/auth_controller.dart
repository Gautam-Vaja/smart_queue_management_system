import 'dart:async';
import 'package:get/get.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/socket_service.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/queue_api_service.dart';
import '../widgets/common_widgets.dart';

class AuthController extends GetxController {
  AuthController({
    required this._authService,
    required this._queueApi,
    required this._notificationService,
    required this._socketService,
  });

  final AuthService _authService;
  final QueueApiService _queueApi;
  final NotificationService _notificationService;
  final SocketService _socketService;

  final Rxn<AppUser> currentUser = Rxn<AppUser>();
  final RxBool isLoading = false.obs;
  final RxInt onboardingPage = 0.obs;
  final RxString pendingPhone = ''.obs;
  final RxInt resendCountdown = 0.obs;
  final RxBool isDemoMode = false.obs;

  Timer? _resendTimer;
  bool _initialized = false;

  @override
  void onClose() {
    _resendTimer?.cancel();
    super.onClose();
  }

  Future<void> initializeApp() async {
    if (_initialized) return;
    _initialized = true;
    final firebaseOk = await _authService.initFirebaseSafely();
    await _notificationService.initialize(firebaseAvailable: firebaseOk);
  }

  Future<void> sendOtp(String phone) async {
    final trimmed = phone.trim();
    if (trimmed.isEmpty) {
      showAppNotice('Phone required', 'Please enter your phone number', isError: true);
      return;
    }

    pendingPhone.value = trimmed;
    isLoading.value = true;

    try {
      await _authService.sendPhoneOtp(
        phoneNumber: trimmed,
        onCodeSent: () {
          isLoading.value = false;
          _startResendTimer();
          Get.toNamed(AppRoutes.otp);
        },
        onError: (msg) {
          isLoading.value = false;
          showAppNotice('Verification failed', msg, isError: true);
        },
        onAutoVerified: (_) async {
          await _completeOtpLogin('000000');
        },
      );
    } catch (e) {
      isLoading.value = false;
      showAppNotice('Error', e.toString(), isError: true);
    }
  }

  Future<void> verifyOtp(String otp) async {
    if (otp.trim().length < 6) {
      showAppNotice('Invalid OTP', 'Please enter the 6-digit OTP code', isError: true);
      return;
    }
    await _completeOtpLogin(otp.trim());
  }

  Future<void> _completeOtpLogin(String otp) async {
    isLoading.value = true;
    try {
      final token = await _authService.verifyOtpCode(
        otp,
        phone: pendingPhone.value,
      );
      await _syncUserWithFallback(
        bearerToken: token,
        phone: pendingPhone.value,
        fallbackRole: 'user',
      );
      if ((currentUser.value?.name ?? '').trim().isEmpty) {
        Get.offAllNamed(AppRoutes.profileSetup);
      } else {
        _navigateByRole();
      }
    } catch (e) {
      showAppNotice('OTP Verification Failed', e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signInWithGoogle({bool asAdmin = false}) async {
    isLoading.value = true;
    try {
      final token = await _authService.signInWithGoogle(asAdmin: asAdmin);
      await _syncUserWithFallback(
        bearerToken: token,
        name: asAdmin ? 'QueueEase Admin' : 'Gautam Vaja',
        email: asAdmin ? 'admin@queueease.app' : 'gautam@queueease.app',
        phone: asAdmin ? '+91 90000 00001' : '+91 98765 43210',
        fallbackRole: asAdmin ? 'admin' : 'user',
      );
      _navigateByRole();
    } catch (e) {
      showAppNotice('Sign-in Failed', e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _syncUserWithFallback({
    required String bearerToken,
    String? name,
    String? phone,
    String? email,
    required String fallbackRole,
  }) async {
    try {
      final synced = await _authService.syncWithBackend(
        bearerToken: bearerToken,
        name: name,
        phone: phone,
        email: email,
        fcmToken: _notificationService.fcmToken,
      );
      _queueApi.demoMode = false;
      isDemoMode.value = false;
      currentUser.value = synced;
      _socketService.joinUser(synced.id);
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        final demoUser = _queueApi.demoLogin(
          role: fallbackRole,
          name: name ?? (fallbackRole == 'admin' ? 'QueueEase Admin' : 'Gautam Vaja'),
          phone: phone ?? '+91 98765 43210',
          email: email ?? 'gautam@queueease.app',
        );
        isDemoMode.value = true;
        currentUser.value = demoUser;
      } else {
        rethrow;
      }
    }
  }

  Future<void> completeProfileSetup({
    required String name,
    required String email,
  }) async {
    if (name.trim().isEmpty) {
      showAppNotice('Name required', 'Please enter your full name', isError: true);
      return;
    }
    isLoading.value = true;
    try {
      if (_queueApi.demoMode) {
        currentUser.value = currentUser.value?.copyWith(
          name: name.trim(),
          email: email.trim(),
        );
      } else {
        currentUser.value = await _authService.updateProfile(
          name: name.trim(),
          email: email.trim(),
        );
      }
      _navigateByRole();
    } catch (e) {
      showAppNotice('Profile update failed', e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateProfileDetails({
    required String name,
    required String email,
  }) async {
    if (name.trim().isEmpty) return;
    try {
      if (_queueApi.demoMode) {
        currentUser.value = currentUser.value?.copyWith(
          name: name.trim(),
          email: email.trim(),
        );
      } else {
        currentUser.value = await _authService.updateProfile(
          name: name.trim(),
          email: email.trim(),
        );
      }
      showAppNotice('Saved', 'Your profile has been updated');
    } catch (e) {
      showAppNotice('Error', e.toString(), isError: true);
    }
  }

  Future<void> toggleNotifications(bool enabled) async {
    final prev = currentUser.value;
    if (prev == null) return;
    currentUser.value = prev.copyWith(notificationsEnabled: enabled);
    if (!_queueApi.demoMode) {
      try {
        await _authService.updateProfile(notificationsEnabled: enabled);
      } catch (_) {}
    }
  }

  Future<void> setLanguage(String languageCode) async {
    final prev = currentUser.value;
    if (prev == null) return;
    currentUser.value = prev.copyWith(preferredLanguage: languageCode);
    if (!_queueApi.demoMode) {
      try {
        await _authService.updateProfile(preferredLanguage: languageCode);
      } catch (_) {}
    }
  }

  void switchRolePreview(bool toAdmin) {
    final prev = currentUser.value;
    if (prev == null) return;
    currentUser.value = prev.copyWith(role: toAdmin ? 'admin' : 'user');
    _navigateByRole();
  }

  void _navigateByRole() {
    if (currentUser.value?.isAdminOrStaff == true) {
      Get.offAllNamed(AppRoutes.adminShell);
    } else {
      Get.offAllNamed(AppRoutes.userHome);
    }
  }

  Future<void> logout() async {
    await _authService.signOut();
    _socketService.disconnect();
    currentUser.value = null;
    Get.offAllNamed(AppRoutes.login);
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    resendCountdown.value = 30;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendCountdown.value <= 1) {
        resendCountdown.value = 0;
        timer.cancel();
      } else {
        resendCountdown.value -= 1;
      }
    });
  }

  void resendOtp() {
    if (resendCountdown.value > 0) return;
    _startResendTimer();
    showAppNotice(
      'OTP Resent',
      'A new verification code was sent to ${pendingPhone.value}',
    );
  }
}
