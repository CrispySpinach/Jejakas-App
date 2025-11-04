import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:jejakas_app/notification_service.dart';
import 'package:jejakas_app/firebase_options.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final NotificationService notificationService = NotificationService();
    await notificationService.initialize();

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return Future.value(true);
      }

      final now = DateTime.now();
      final startTime = DateTime(now.year, now.month, 1).millisecondsSinceEpoch;
      final endTime = DateTime(
        now.year,
        now.month + 1,
        1,
      ).millisecondsSinceEpoch;

      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .where('createdAt', isGreaterThanOrEqualTo: startTime)
          .where('createdAt', isLessThan: endTime)
          .get();

      double totalIncome = 0.0;
      double totalExpense = 0.0;

      for (var doc in querySnapshot.docs) {
        final trx = doc.data();
        if (trx['type'] == 'income') {
          totalIncome += (trx['total'] as num?)?.toDouble() ?? 0.0;
        } else {
          totalExpense += (trx['total'] as num?)?.toDouble() ?? 0.0;
        }
      }

      String title = "Laporan Keuangan Bulanan";
      String body = "Data Anda bulan ini sedang diproses.";

      if (totalIncome == 0 && totalExpense > 0) {
        title = "Kondisi Keuangan: BOROS 🔴";
        body =
            "Anda boros! Pengeluaran bulan ini sudah Rp $totalExpense tanpa ada pemasukan.";
      } else if (totalIncome > 0) {
        final ratio = totalExpense / totalIncome;
        if (ratio > 0.9) {
          title = "Kondisi Keuangan: BOROS 🔴";
          body =
              "Hati-hati! Pengeluaran Anda sudah 90% dari pemasukan bulan ini.";
        } else if (ratio > 0.6) {
          title = "Kondisi Keuangan: AMAN 🟡";
          body = "Cukup baik! Pengeluaran Anda di level 60-90% dari pemasukan.";
        } else {
          title = "Kondisi Keuangan: HEMAT 🟢";
          body = "Luar biasa! Anda sangat hemat bulan ini.";
        }
      } else {
        return Future.value(true);
      }

      await notificationService.showNotification(title, body);

      return Future.value(true);
    } catch (e) {
      debugPrint("Background task error: $e");
      return Future.value(false);
    }
  });
}
