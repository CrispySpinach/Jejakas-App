import 'package:flutter/services.dart';

class NativeService {
  static const _dbChannel = MethodChannel('com.if24.jejakas_app/db');

  Future<Map<String, dynamic>?> getUserData() async {
    try {
      final result = await _dbChannel.invokeMethod('getUserData');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return null;
    } on PlatformException catch (e) {
      print("Gagal mengambil data: ${e.message}");
      return null;
    }
  }

  Future<void> updateUserData(Map<String, dynamic> data) async {
    try {
      await _dbChannel.invokeMethod('updateUserData', {'data': data});
    } on PlatformException catch (e) {
      throw Exception("Gagal mengupdate data: ${e.message}");
    }
  }
}
