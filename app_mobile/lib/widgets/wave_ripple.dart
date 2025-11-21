import 'dart:ui';
import 'package:flutter/material.dart';

/// Reusable wave/ripple animation used on GetStarted and Home screens.
class WaveRipple extends StatefulWidget {
  final bool animate;
  final Color? color;
  final Duration duration;

  const WaveRipple({Key? key, this.animate = true, this.color, this.duration = const Duration(seconds: 6)}) : super(key: key);

  @override
  State<WaveRipple> createState() => _WaveRippleState();
}

class _WaveRippleState extends State<WaveRipple> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    if (widget.animate) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant WaveRipple oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.animate && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).primaryColor;
    final width = MediaQuery.of(context).size.width;
    return IgnorePointer(
      child: Center(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) {
            final List<double> offsets = [0.0, 0.33, 0.66];
            return Stack(
              alignment: Alignment.center,
              children: offsets.map((offset) {
                final raw = (_ctrl.value + offset) % 1.0;
                final t = Curves.easeOut.transform(raw);
                final size = lerpDouble(0, width * 1.2, t)!;
                final opacity = (1 - t).clamp(0.0, 1.0) * 0.18;
                return Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withAlpha((opacity * 255).round()), width: 2),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }
}
