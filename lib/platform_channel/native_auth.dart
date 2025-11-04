import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class NativeAuth {
  final MethodChannel _authChannel = const MethodChannel(
    'com.if24.jejakas_app/auth',
  );

  Future<Map<String, dynamic>?> signInWithGoogle() async {
    try {
      final result = await _authChannel.invokeMethod('signInWithGoogle');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return null;
    } on PlatformException catch (e) {
      if (e.code != 'USER_CANCELED') {
        debugPrint("PlatformException during sign-in: ${e.message}");
      }
      return null;
    }
  }

  Future<Map<String, dynamic>?> signInWithEmail(
    String email,
    String password,
  ) async {
    try {
      final result = await _authChannel.invokeMethod('signInWithEmail', {
        'email': email,
        'password': password,
      });
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return null;
    } on PlatformException {
      rethrow;
    }
  }

  Future<void> signUpWithEmail({
    required String name,
    required int age,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      await _authChannel.invokeMethod('signUpWithEmail', {
        'name': name,
        'age': age,
        'email': email,
        'phone': phone,
        'password': password,
      });
    } on PlatformException {
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _authChannel.invokeMethod('signOut');
    } on PlatformException catch (e) {
      debugPrint("Gagal logout: ${e.message}");
    }
  }

  Future<void> updateCredentials({
    required String currentPassword,
    String? newEmail,
    String? newPassword,
  }) async {
    try {
      await _authChannel.invokeMethod('updateCredentials', {
        'currentPassword': currentPassword,
        'newEmail': newEmail,
        'newPassword': newPassword,
      });
    } on PlatformException {
      rethrow;
    }
  }
}
