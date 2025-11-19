import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/get_started_screen.dart';
import 'screens/sign_in_screen.dart';

void main() => runApp(const SafeNetApp());

class SafeNetApp extends StatelessWidget {
  const SafeNetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SafeNet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0D122B),
      ),
      home: const GetStartedScreen(),
      routes: {
        '/signin': (_) => const SignInScreen(),
      },
    );
  }
}
