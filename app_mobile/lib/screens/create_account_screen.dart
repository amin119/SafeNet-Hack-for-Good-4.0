import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/settings_service.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _agree = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  InputDecoration _input(String hint, {IconData? leading, Widget? trailing}) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(color: const Color(0xFF7E8EA0)),
        filled: true,
        fillColor: const Color(0x1A122033),
        prefixIcon: leading != null ? Icon(leading, color: const Color(0xFF7E8EA0)) : null,
        suffixIcon: trailing,
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  Future<void> _submit() async {
    final auth = context.read<AuthService>();
    if (!_formKey.currentState!.validate()) return;
    if (!_agree) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You must accept the terms to continue.')));
      return;
    }

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    // Use provider-managed AuthService
    final ok = await auth.register(email: email, password: password);

    if (ok) {
      if (!mounted) return;
      // persist user info into SettingsService for immediate display in Settings
      try {
        final s = context.read<SettingsService>();
        s.setEmail(email);
        s.setName(email.split('@').first);
      } catch (_) {}
      Navigator.of(context).pushReplacementNamed('/profile');
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Registration failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFF0D122B),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: 8),
              // icon
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.shield, color: Colors.white, size: 36),
              ),
              const SizedBox(height: 18),
              Text('Create Account', style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: w * 0.86),
                child: Text('Join SafeNet and contribute to a safer road for everyone.', textAlign: TextAlign.center, style: GoogleFonts.inter(color: const Color(0xFF94A0B6), fontSize: 15)),
              ),

              const SizedBox(height: 22),

              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Email', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: GoogleFonts.inter(color: Colors.white),
                      decoration: _input('you@example.com', leading: Icons.mail_outline),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Email required';
                        if (!RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$").hasMatch(v.trim())) return 'Enter a valid email';
                        return null;
                      },
                    ),

                    const SizedBox(height: 14),
                    Text('Password', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscure1,
                      style: GoogleFonts.inter(color: Colors.white),
                      decoration: _input('Enter your password', leading: Icons.lock_outline, trailing: IconButton(icon: Icon(_obscure1 ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF7E8EA0)), onPressed: () => setState(() => _obscure1 = !_obscure1))),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Password required';
                        if (v.length < 8) return 'Password must be at least 8 characters';
                        return null;
                      },
                    ),

                    const SizedBox(height: 14),
                    Text('Confirm Password', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: _obscure2,
                      style: GoogleFonts.inter(color: Colors.white),
                      decoration: _input('Confirm your password', leading: Icons.lock_outline, trailing: IconButton(icon: Icon(_obscure2 ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF7E8EA0)), onPressed: () => setState(() => _obscure2 = !_obscure2))),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Please confirm your password';
                        if (v != _passwordCtrl.text) return 'Passwords do not match';
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _agree,
                          onChanged: (v) => setState(() => _agree = v ?? false),
                          fillColor: WidgetStateProperty.all(const Color(0xFFEF4444)),
                        ),
                        Expanded(
                          child: RichText(
                            text: TextSpan(children: [
                              TextSpan(text: 'I agree to the ', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                              TextSpan(text: 'Terms of Service ', style: GoogleFonts.inter(color: const Color(0xFFEF4444), fontWeight: FontWeight.w700), recognizer: TapGestureRecognizer()..onTap = () {
                                // TODO: open terms
                              }),
                              TextSpan(text: 'and ', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                              TextSpan(text: 'Privacy Policy.', style: GoogleFonts.inter(color: const Color(0xFFEF4444), fontWeight: FontWeight.w700), recognizer: TapGestureRecognizer()..onTap = () {
                                // TODO: open privacy
                              }),
                            ]),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // CTA
                    Center(
                      child: SizedBox(
                        width: double.infinity,
                        height: 64,
                        child: ElevatedButton(
                          onPressed: context.watch<AuthService>().isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 12,
                          ),
                          child: context.watch<AuthService>().isLoading
                              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Text('Create Account', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacementNamed('/signin');
                        },
                        child: Text.rich(TextSpan(text: 'Already have an account? ', style: GoogleFonts.inter(color: const Color(0xFF94A0B6)), children: [TextSpan(text: 'Log in', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700))])),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
