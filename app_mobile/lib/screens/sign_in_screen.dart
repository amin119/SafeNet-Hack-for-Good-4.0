import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/settings_service.dart';
import '../services/localization.dart';
import '../widgets/app_logo.dart';

// Navigation uses named routes defined in main.dart

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter email and password')));
      return;
    }
    // validate email format
    if (!RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$").hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'enter_valid_email'))));
      return;
    }
    // enforce password min length
    if (pass.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'password_length'))));
      return;
    }
    setState(() => _loading = true);
    final auth = context.read<AuthService>();
    final ok = await auth.signIn(email: email, password: pass);
    if (!mounted) return;
    // update settings service for display
    try {
      final s = context.read<SettingsService>();
      s.setEmail(email);
      s.setName(email.split('@').first);
    } catch (_) {}
    setState(() => _loading = false);
    if (ok) {
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
    } else {
      // show a helpful error message from AuthService if available
      final msg = auth.lastError ?? t(context, 'sign_in_failed');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // plain themed background (uses scaffoldBackgroundColor)
          Container(color: Theme.of(context).scaffoldBackgroundColor),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
              child: Column(
                children: [
                  // header (left)
                  Row(
                    children: [
                      const AppLogo(size: 34),
                      const SizedBox(width: 12),
            Text('SafeNet',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700, fontSize: 18, color: Theme.of(context).colorScheme.onSurface)),
                    ],
                  ),

                  // center the title and subtitle horizontally (placed visually near top-middle)
                  const SizedBox(height: 48),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          t(context, 'welcome_back'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                              fontSize: 40, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(height: 12),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: w * 0.88),
                          child: Text(
                            'Log in to access your safety network.',
                            textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface.withAlpha(204)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 36),

                  // Email field
                  _RoundedInput(
                    controller: _emailCtrl,
                    hint: t(context, 'email_hint'),
                    icon: Icons.person_outline,
                  ),
                  const SizedBox(height: 16),
                  // Password field
                  _RoundedInput(
                    controller: _passwordCtrl,
                    hint: t(context, 'password_hint'),
                    icon: Icons.lock_outline,
                    obscure: true,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed('/forgot');
                      },
            child: Text(t(context, 'forgot_password'),
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const Spacer(),
                  // Login button
                  Center(
                    child: SizedBox(
                      width: w * 0.86,
                      height: 64,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          elevation: 18,
                shadowColor: Theme.of(context).primaryColor.withAlpha(115),
                        ),
                        child: _loading
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(t(context, 'login'), style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)),
                                  const SizedBox(width: 12),
                                  const Icon(Icons.arrow_forward, size: 20),
                                ],
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed('/create');
                      },
                      child: Text.rich(
                        TextSpan(
                          text: t(context, 'already_have_account'),
                          style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204)),
                          children: [
                            TextSpan(
                              text: t(context, 'create_account'),
                              style: GoogleFonts.inter(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundedInput extends StatelessWidget {
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextEditingController? controller;
  const _RoundedInput({this.controller, required this.hint, required this.icon, this.obscure = false});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
  style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: hint,
  hintStyle: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
        filled: true,
  fillColor: Theme.of(context).cardColor.withAlpha(15),
  prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}