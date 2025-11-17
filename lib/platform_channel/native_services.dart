import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class NativeService {
  static const _dbChannel = MethodChannel('com.if24.jejakas_app/db');
  static const _ocrChannel = MethodChannel('com.if24.jejakas_app/ocr');

  Future<Map<String, dynamic>?> getUserData() async {
    try {
      final result = await _dbChannel.invokeMethod('getUserData');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return null;
    } on PlatformException catch (e) {
      debugPrint("Gagal mengambil data: ${e.message}");
      return null;
    }
  }

  Future<void> saveTransaction(Map<String, dynamic> data) async {
    try {
      await _dbChannel.invokeMethod('saveTransaction', {'data': data});
    } on PlatformException {
      rethrow;
    }
  }

  Future<void> updateUserData(Map<String, dynamic> data) async {
    try {
      await _dbChannel.invokeMethod('updateUserData', {'data': data});
    } on PlatformException catch (e) {
      throw Exception("Gagal mengupdate data: ${e.message}");
    }
  }

  Future<List<Map<String, dynamic>>> getTransactions(
    int year,
    int month,
  ) async {
    try {
      final result = await _dbChannel.invokeMethod('getTransactions', {
        'year': year,
        'month': month,
      });

      if (result is List) {
        return result.map((item) => Map<String, dynamic>.from(item)).toList();
      }
      return [];
    } on PlatformException catch (e) {
      debugPrint("Gagal mengambil transaksi: ${e.message}");
      return [];
    }
  }

  Future<Map<String, dynamic>?> scanReceipt(String imagePath) async {
    try {
      final result = await _ocrChannel.invokeMethod('scanReceipt', {
        'imagePath': imagePath,
      });
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return null;
    } on PlatformException catch (e) {
      debugPrint("Gagal memindai nota: ${e.message}");
      return null;
    }
  }

  Future<void> updateTransaction(Map<String, dynamic> data) async {
    try {
      // Validasi penting: pastikan ID ada sebelum mengirim
      if (data['id'] == null) {
        throw Exception("ID Transaksi tidak ada saat mencoba update.");
      }
      await _dbChannel.invokeMethod('updateTransaction', {'data': data});
    } on PlatformException catch (e) {
      throw Exception("Gagal mengupdate transaksi: ${e.message}");
    }
  }
}
