import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization.dart';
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
          // Ripple circles
          Positioned.fill(
            child: Stack(
              children: const [
                _Ripple(delay: Duration(seconds: 0)),
                _Ripple(delay: Duration(seconds: 1)),
                _Ripple(delay: Duration(seconds: 2)),
                _Ripple(delay: Duration(seconds: 3)),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                children: [
                  // header
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(6),
                        child: Icon(Icons.report, color: Theme.of(context).colorScheme.onPrimary, size: 22),
                      ),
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

class _Ripple extends StatefulWidget {
  final Duration delay;
  const _Ripple({required this.delay});

  @override
  State<_Ripple> createState() => _RippleState();
}

class _RippleState extends State<_Ripple> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 6));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    Future.delayed(widget.delay, () {
      if (mounted) _ctrl.repeat();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        final t = _anim.value;
        final size = lerpDouble(0, screen.width * 1.15, t)!;
        final opacity = (1.0 - t).clamp(0.0, 1.0) * 0.18;
        return Center(
          child: IgnorePointer(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Color.fromRGBO(239, 68, 68, opacity), width: 2),
              ),
            ),
          ),
        );
      },
    );
  }
}