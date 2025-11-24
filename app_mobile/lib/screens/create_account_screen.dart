import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/settings_service.dart';
import '../services/localization.dart';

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

  InputDecoration _input(BuildContext context, String hint, {IconData? leading, Widget? trailing}) => InputDecoration(
        hintText: hint,
  hintStyle: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
        filled: true,
  fillColor: Theme.of(context).cardColor.withAlpha(15),
  prefixIcon: leading != null ? Icon(leading, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)) : null,
        suffixIcon: trailing,
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  Future<void> _submit() async {
    final auth = context.read<AuthService>();
    if (!_formKey.currentState!.validate()) return;
    if (!_agree) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'accept_terms') )));
      return;
    }

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    // additional validations (email format already checked by validator; ensure password strength)
    if (password.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'password_length'))));
      return;
    }

    // Use provider-managed AuthService
  final ok = await auth.register(email: email, password: password, confirmPassword: _confirmCtrl.text);

    if (ok) {
      if (!mounted) return;
      // persist user info into SettingsService for immediate display in Settings
      try {
        final s = context.read<SettingsService>();
        s.setEmail(email);
        s.setName(email.split('@').first);
      } catch (_) {}
      // Clear any auto-login token so the user must explicitly sign in after completing profile setup
      try {
        await auth.signOut();
      } catch (_) {}
  Navigator.of(context).pushReplacementNamed('/profile/edit');
    } else {
      if (!mounted) return;
      final err = context.read<AuthService>().lastError;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err == null || err.isEmpty ? t(context, 'registration_failed') : err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: 8),
              // icon
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(14)),
                child: Icon(Icons.shield, color: Theme.of(context).colorScheme.onPrimary, size: 36),
              ),
              const SizedBox(height: 18),
              Text(t(context, 'create_account'), style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: w * 0.86),
                child: Text(t(context, 'join_safenet'), textAlign: TextAlign.center, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179), fontSize: 15)),
              ),

              const SizedBox(height: 22),

              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t(context, 'email_hint'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface),
                      decoration: _input(context, t(context, 'email_hint'), leading: Icons.mail_outline),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return t(context, 'email_required');
                        if (!RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$").hasMatch(v.trim())) return t(context, 'enter_valid_email');
                        return null;
                      },
                    ),

                    const SizedBox(height: 14),
                    Text(t(context, 'password_hint'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscure1,
                      style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface),
                      decoration: _input(context, t(context, 'password_hint'), leading: Icons.lock_outline, trailing: IconButton(icon: Icon(_obscure1 ? Icons.visibility_off : Icons.visibility, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)), onPressed: () => setState(() => _obscure1 = !_obscure1))),
                      validator: (v) {
                        if (v == null || v.isEmpty) return t(context, 'password_required');
                        if (v.length < 8) return t(context, 'password_length');
                        return null;
                      },
                    ),

                    const SizedBox(height: 14),
                    Text(t(context, 'password_hint'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _confirmCtrl,
                      obscureText: _obscure2,
                      style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface),
                      decoration: _input(context, t(context, 'password_hint'), leading: Icons.lock_outline, trailing: IconButton(icon: Icon(_obscure2 ? Icons.visibility_off : Icons.visibility, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)), onPressed: () => setState(() => _obscure2 = !_obscure2))),
                      validator: (v) {
                        if (v == null || v.isEmpty) return t(context, 'password_required');
                        if (v != _passwordCtrl.text) return t(context, 'passwords_no_match');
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
                          fillColor: WidgetStateProperty.all(Theme.of(context).primaryColor),
                        ),
                        Expanded(
                          child: RichText(
                            text: TextSpan(children: [
                              TextSpan(text: t(context, 'i_agree_prefix'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179))),
                              TextSpan(text: t(context, 'terms_of_service'), style: GoogleFonts.inter(color: Theme.of(context).primaryColor, fontWeight: FontWeight.w700), recognizer: TapGestureRecognizer()..onTap = () {
                                // TODO: open terms
                              }),
                              TextSpan(text: t(context, 'and_word'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179))),
                              TextSpan(text: t(context, 'privacy_policy'), style: GoogleFonts.inter(color: Theme.of(context).primaryColor, fontWeight: FontWeight.w700), recognizer: TapGestureRecognizer()..onTap = () {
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
                            backgroundColor: Theme.of(context).primaryColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 12,
                          ),
                          child: context.watch<AuthService>().isLoading
                              ? SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Theme.of(context).colorScheme.onPrimary, strokeWidth: 2))
                              : Text(t(context, 'create_account'), style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacementNamed('/signin');
                        },
                        child: Text.rich(TextSpan(text: t(context, 'already_have_account'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179)), children: [TextSpan(text: t(context, 'login'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w700))])),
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
