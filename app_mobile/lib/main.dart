import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/get_started_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/create_account_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/permissions_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/driving_report_screen.dart';
import 'screens/reports_list_screen.dart';
import 'screens/data_management_screen.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/terms_of_service_screen.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'services/permissions_service.dart';
import 'services/device_service.dart';
import 'services/settings_service.dart';
import 'screens/connect_device_screen.dart';
import 'services/alert_settings_service.dart';
import 'screens/alert_customization_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthService();
  await auth.load();
  final perms = PermissionsService();
  await perms.load();
  final deviceSvc = DeviceService();
  await deviceSvc.load();
  final alerts = AlertSettingsService();
  await alerts.load();
  final settings = SettingsService();
  await settings.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: auth),
        ChangeNotifierProvider<PermissionsService>.value(value: perms),
        ChangeNotifierProvider<DeviceService>.value(value: deviceSvc),
        ChangeNotifierProvider<AlertSettingsService>.value(value: alerts),
        ChangeNotifierProvider<SettingsService>.value(value: settings),
      ],
      child: const SafeNetApp(),
    ),
  );
}

class SafeNetApp extends StatelessWidget {
  const SafeNetApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final theme = settings.isDark ? ThemeData.dark().copyWith(
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      scaffoldBackgroundColor: const Color(0xFF0D122B),
    ) : ThemeData.light().copyWith(
      textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme),
      scaffoldBackgroundColor: Colors.white,
    );

    return MaterialApp(
      title: 'SafeNet',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: const GetStartedScreen(),
      routes: {
        '/getstarted': (_) => const GetStartedScreen(),
        '/signin': (_) => const SignInScreen(),
        '/create': (_) => const CreateAccountScreen(),
        '/forgot': (_) => const ForgotPasswordScreen(),
        '/permissions': (_) => const PermissionsScreen(),
        '/profile': (_) => const ProfileSetupScreen(),
        '/home': (_) => const HomeScreen(),
        '/connect': (_) => const ConnectDeviceScreen(),
        '/history': (_) => const HistoryScreen(),
        '/settings': (_) => const SettingsScreen(),
  '/reports': (ctx) => const DrivingReportScreen(),
  '/reports_list': (ctx) => const ReportsListScreen(),
        '/alerts': (_) => const AlertCustomizationScreen(),
        '/data': (_) => const DataManagementScreen(),
        '/privacy': (_) => const PrivacyPolicyScreen(),
        '/terms': (_) => const TermsOfServiceScreen(),
        '/manual_connect': (_) => const Scaffold(body: Center(child: Text('Manual connect flow (TODO)'))),
      },
    );
  }
}
