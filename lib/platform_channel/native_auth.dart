import 'package:flutter/services.dart';

class NativeAuth {
  static const _channel = MethodChannel('com.if24.jejakas_app/auth');

  static Future<String> signIn(String email, String password) async {
    try {
      final result = await _channel.invokeMethod('signIn', {
        'email': email,
        'password': password,
      });
      return result;
    } on PlatformException catch (e) {
      return "Login failed: ${e.message}";
    }
  }

  Future<Map<String, dynamic>?> signInWithGoogle() async {
    try {
      final result = await _channel.invokeMethod('signInWithGoogle');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return null;
    } on PlatformException catch (e) {
      if (e.code != 'USER_CANCELED') {
        print("PlatformException during sign-in: ${e.message}");
      }
      return null;
    }
  }

  Future<Map<String, dynamic>?> signInWithEmail(
    String email,
    String password,
  ) async {
    try {
      final result = await _channel.invokeMethod('signInWithEmail', {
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
      await _channel.invokeMethod('signUpWithEmail', {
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
}
