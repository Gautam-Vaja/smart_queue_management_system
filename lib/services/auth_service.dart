import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../models/app_user.dart';

class AuthService {
  AuthService({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;
  bool _firebaseReady = false;
  String? _verificationId;

  bool get isFirebaseReady => _firebaseReady;

  Future<bool> initFirebaseSafely() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = Firebase.apps.isNotEmpty;
    } catch (e) {
      debugPrint('Firebase not configured locally, using dev/demo auth: $e');
      _firebaseReady = false;
    }
    return _firebaseReady;
  }

  Future<void> sendPhoneOtp({
    required String phoneNumber,
    required VoidCallback onCodeSent,
    required void Function(String message) onError,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
  }) async {
    if (!_firebaseReady) {
      _verificationId = 'dev-verification-id';
      onCodeSent();
      return;
    }

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: onAutoVerified,
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Phone verification failed');
      },
      codeSent: (String verificationId, int? resendToken) {
        _verificationId = verificationId;
        onCodeSent();
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
      },
    );
  }

  Future<String> verifyOtpCode(String smsCode, {String? phone}) async {
    if (!_firebaseReady) {
      final cleanPhone = (phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
      return 'dev:user-${cleanPhone.isEmpty ? 'gautam' : cleanPhone}-uid:user';
    }

    final credential = PhoneAuthProvider.credential(
      verificationId: _verificationId ?? '',
      smsCode: smsCode,
    );
    final userCred =
        await FirebaseAuth.instance.signInWithCredential(credential);
    final idToken = await userCred.user?.getIdToken();
    if (idToken == null) {
      throw const ApiException('Failed to get Firebase ID token');
    }
    return idToken;
  }

  Future<String> signInWithGoogle({bool asAdmin = false}) async {
    if (!_firebaseReady) {
      return asAdmin
          ? 'dev:admin-demo-uid:admin'
          : 'dev:user-gautam-uid:user';
    }

    final provider = GoogleAuthProvider();
    final userCred =
        await FirebaseAuth.instance.signInWithProvider(provider);
    final idToken = await userCred.user?.getIdToken();
    if (idToken == null) {
      throw const ApiException('Failed to sign in with Google');
    }
    return idToken;
  }

  Future<AppUser> syncWithBackend({
    required String bearerToken,
    String? name,
    String? phone,
    String? email,
    String? fcmToken,
  }) async {
    _api.setAuthToken(bearerToken);
    final data = await _api.post(
      '/auth/login',
      data: {
        'name': ?name,
        'phone': ?phone,
        'email': ?email,
        'fcm_token': ?fcmToken,
      },
    );
    return AppUser.fromJson(data as Map<String, dynamic>);
  }

  Future<AppUser> updateProfile({
    String? name,
    String? email,
    String? phone,
    bool? notificationsEnabled,
    String? preferredLanguage,
  }) async {
    final data = await _api.patch(
      '/auth/me',
      data: {
        'name': ?name,
        'email': ?email,
        'phone': ?phone,
        'notifications_enabled': ?notificationsEnabled,
        'preferred_language': ?preferredLanguage,
      },
    );
    return AppUser.fromJson(data as Map<String, dynamic>);
  }

  Future<void> signOut() async {
    _api.setAuthToken(null);
    if (_firebaseReady) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
  }
}
