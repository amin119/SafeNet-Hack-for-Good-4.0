import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/get_started_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/create_account_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/permissions_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/emergency_contacts_screen.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/driving_report_screen.dart';
import 'screens/reports_list_screen.dart';
import 'screens/data_management_screen.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/terms_of_service_screen.dart';
import 'package:provider/provider.dart';
import 'services/notification_service.dart';
import 'services/auth_service.dart';
import 'services/permissions_service.dart';
import 'services/device_service.dart';
import 'services/settings_service.dart';
import 'screens/connect_device_screen.dart';
import 'services/alert_settings_service.dart';
import 'screens/alert_customization_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final navigatorKey = GlobalKey<NavigatorState>();
  // Initialize local notification service (uses navigatorKey to handle taps)
  await NotificationService().init(navigatorKey);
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
        // Use create with already-initialized instances to ensure Provider lifecycle
        ChangeNotifierProvider<AuthService>(create: (_) => auth),
        ChangeNotifierProvider<PermissionsService>(create: (_) => perms),
        ChangeNotifierProvider<DeviceService>(create: (_) => deviceSvc),
        ChangeNotifierProvider<AlertSettingsService>(create: (_) => alerts),
        ChangeNotifierProvider<SettingsService>(create: (_) => settings),
      ],
      child: SafeNetApp(navigatorKey: navigatorKey),
    ),
  );
}

class SafeNetApp extends StatelessWidget {
  final GlobalKey<NavigatorState>? navigatorKey;
  const SafeNetApp({super.key, this.navigatorKey});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    // SafeNet color palette
  const darkPrimary = Color(0xFF0A0E2A);
  const darkCard = Color(0xFF1A1F4C);
  const accentRed = Color(0xFFE53935);
  const textPrimaryLight = Color(0xFFFFFFFF);

  const lightPrimary = Color(0xFFF5F5F5);
  const lightCard = Color(0xFFFFFFFF);
  const textPrimaryDark = Color(0xFF1A1F4C);

    final ThemeData darkTheme = ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: accentRed,
        surface: darkCard,
        onPrimary: textPrimaryLight,
        onSurface: textPrimaryLight,
      ),
      scaffoldBackgroundColor: darkPrimary,
      cardColor: darkCard,
      primaryColor: accentRed,
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: textPrimaryLight,
        displayColor: textPrimaryLight,
      ),
      // Buttons should have strong contrast when using accent (red) background
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentRed,
          foregroundColor: accentRed.computeLuminance() > 0.5 ? Colors.black : textPrimaryLight,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      // Iconography in dark mode should be visible (white)
      iconTheme: IconThemeData(color: textPrimaryLight),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textPrimaryLight),
        centerTitle: true,
        titleTextStyle: TextStyle(color: textPrimaryLight, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: GoogleFonts.inter().fontFamily),
      ),
      // Bottom navigation should use accentRed for the selected state
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkPrimary,
        selectedItemColor: accentRed,
  unselectedItemColor: textPrimaryLight.withAlpha((0.75 * 255).round()),
        selectedIconTheme: IconThemeData(color: accentRed),
  unselectedIconTheme: IconThemeData(color: textPrimaryLight.withAlpha((0.75 * 255).round())),
      ),
  switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.all(textPrimaryLight), trackColor: WidgetStateProperty.all(accentRed.withAlpha((0.4 * 255).round()))),
    );

    final ThemeData lightTheme = ThemeData(
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: accentRed,
        surface: lightCard,
        onPrimary: Colors.white,
        onSurface: textPrimaryDark,
      ),
      scaffoldBackgroundColor: lightPrimary,
      cardColor: lightCard,
      primaryColor: accentRed,
      textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).apply(
        bodyColor: textPrimaryDark,
        displayColor: textPrimaryDark,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentRed,
          foregroundColor: accentRed.computeLuminance() > 0.5 ? Colors.black : Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      // Icons in light mode should be dark colored by default
      iconTheme: IconThemeData(color: textPrimaryDark),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textPrimaryDark),
        centerTitle: true,
        titleTextStyle: TextStyle(color: textPrimaryDark, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: GoogleFonts.inter().fontFamily),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: lightPrimary,
        selectedItemColor: accentRed,
  unselectedItemColor: textPrimaryDark.withAlpha((0.75 * 255).round()),
        selectedIconTheme: IconThemeData(color: accentRed),
  unselectedIconTheme: IconThemeData(color: textPrimaryDark.withAlpha((0.75 * 255).round())),
      ),
  switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.all(Colors.white), trackColor: WidgetStateProperty.all(accentRed.withAlpha((0.4 * 255).round()))),
    );

    final theme = settings.isDark ? darkTheme : lightTheme;

    return MaterialApp(
      title: 'SafeNet',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: theme,
      home: const GetStartedScreen(),
      routes: {
        '/getstarted': (_) => const GetStartedScreen(),
        '/signin': (_) => const SignInScreen(),
        '/create': (_) => const CreateAccountScreen(),
        '/forgot': (_) => const ForgotPasswordScreen(),
        '/permissions': (_) => const PermissionsScreen(),
  '/profile': (_) => const ProfileScreen(),
  '/profile/edit': (_) => const ProfileSetupScreen(),
  '/emergency': (_) => const EmergencyContactsScreen(),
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
