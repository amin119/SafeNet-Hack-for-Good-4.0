import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization.dart';
import '../widgets/wave_ripple.dart';
import '../widgets/app_logo.dart';
// Uses named routes defined in main.dart

class GetStartedScreen extends StatelessWidget {
  const GetStartedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    return Scaffold(
      body: Stack(
        children: [
          // Gradient background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Theme.of(context).scaffoldBackgroundColor,
                  Theme.of(context).scaffoldBackgroundColor,
                  Theme.of(context).cardColor.withAlpha(5),
                ],
                stops: const [0.0, 0.6, 1.0],
              ),
            ),
          ),
          // Ripple circles (shared widget)
          Positioned.fill(
            child: WaveRipple(),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                children: [
                  // header
                  Row(
                    children: [
                      // App logo (uses asset when available)
                      const AppLogo(size: 34),
                      const SizedBox(width: 12),
            Text('SafeNet',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700, fontSize: 18, color: Theme.of(context).colorScheme.onSurface)),
                    ],
                  ),

                  const SizedBox(height: 12),
                  const Spacer(),
                  // main content
                  Column(
                    children: [
                      Text(
                        'Collective\nAwareness\nfor Safer Roads.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: w < 360 ? 34 : 44,
                          height: 1.02,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: w * 0.82),
                        child: Text(
                          t(context, 'join_safenet'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            color: Theme.of(context).colorScheme.onSurface.withAlpha(179),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      // CTA
                      SizedBox(
                        width: double.infinity,
                        child: Center(
                          child: SizedBox(
                            width: w * 0.78,
                            height: 64,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(context).pushNamed('/permissions');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                elevation: 18,
                                shadowColor: Theme.of(context).primaryColor.withAlpha(115),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(t(context, 'get_started'),
                                      style: GoogleFonts.inter(
                                          fontSize: 18, fontWeight: FontWeight.w800)),
                                  const SizedBox(width: 12),
                                  const Icon(Icons.arrow_forward, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pushNamed('/signin');
                        },
                        child: Text.rich(
                          TextSpan(
                            text: t(context, 'already_have_account'),
                            style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
                            children: [
                              TextSpan(
                                text: t(context, 'login'),
                                style: GoogleFonts.inter(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}