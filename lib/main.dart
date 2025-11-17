import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'firebase_options.dart';
import 'package:jejakas_app/pages/login_page.dart';
import 'package:jejakas_app/pages/main_page.dart';
import 'package:jejakas_app/pages/register_page.dart';
import 'package:jejakas_app/pages/maintenance_page.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:workmanager/workmanager.dart';
import 'package:jejakas_app/background_task.dart';
import 'package:jejakas_app/notification_service.dart';
import 'package:permission_handler/permission_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('id_ID', null);
  await NotificationService().initialize();
  if (await Permission.notification.isDenied) {
    await Permission.notification.request();
  }
  await Workmanager().initialize(callbackDispatcher);
  Workmanager().registerPeriodicTask(
    "1",
    "dailyFinancialReport",
    frequency: const Duration(days: 1),
    initialDelay: const Duration(minutes: 15),
  );
  final String initialRoute = await _resolveInitialRoute();
  runApp(MyApp(initialRoute: initialRoute));
}

Future<String> _resolveInitialRoute() async {
  final remoteConfig = FirebaseRemoteConfig.instance;

  try {
    await remoteConfig.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(minutes: 1),
      minimumFetchInterval: const Duration(seconds: 10),
    ));
    await remoteConfig.setDefaults(const {
      "kill_switch": false,
    });
    await remoteConfig.fetchAndActivate();
    if (remoteConfig.getBool("kill_switch")) {
      return '/maintenance';
    }
  } catch (e) {
    debugPrint("Error fetching Remote Config, proceeding normally: $e");
  }
  final prefs = await SharedPreferences.getInstance();
  final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

  if (isLoggedIn) {
    return '/main';
  } else {
    return '/';
  }
}

class MyApp extends StatelessWidget {
  final String initialRoute;
  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: true,
      initialRoute: initialRoute,
      routes: {
        '/': (context) => const LoginPage(),
        '/main': (context) => const MainPage(),
        '/register': (context) => const RegisterPage(),
        '/maintenance': (context) => const MaintenancePage(),
      },
    );
  }
}
