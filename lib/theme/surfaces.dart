import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'vault_theme.dart';

class Atmosphere extends StatefulWidget {
  final Widget child;

  const Atmosphere({required this.child, super.key});

  @override
  State<Atmosphere> createState() => _AtmosphereState();
}

class _AtmosphereState extends State<Atmosphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 19),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (MediaQuery.disableAnimationsOf(context)) {
      clock.stop();
    } else if (!clock.isAnimating) {
      clock.repeat();
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _Lights(clock, context.palette)),
        ),
        widget.child,
      ],
    );
  }
}

class _Lights extends CustomPainter {
  final Animation<double> clock;
  final VaultPalette p;

  _Lights(this.clock, this.p) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value * math.pi * 2;
    final area = Offset.zero & size;

    canvas.drawColor(p.base, BlendMode.src);

    void glow(double x, double y, Color color, double strength) {
      final center = Offset(size.width * x, size.height * y);

      final radius = size.longestSide * 0.68;

      canvas.drawRect(
        area,
        Paint()
          ..shader = ui.Gradient.radial(center, radius, [
            color.withValues(alpha: strength),
            color.withValues(alpha: 0),
          ]),
      );
    }

    glow(0.1 + 0.22 * math.sin(t), 0.18 + 0.09 * math.cos(t), p.flare, 0.62);

    glow(0.96 + 0.14 * math.cos(t), 0.76 + 0.16 * math.sin(t), p.mist, 0.55);

    glow(0.84 + 0.14 * math.sin(t), 0.02, p.mist, 0.21);
  }

  @override
  bool shouldRepaint(_Lights old) {
    return p != old.p || clock != old.clock;
  }
}

class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  const Glass({
    required this.child,
    this.radius = VaultTheme.radius,
    this.padding = const EdgeInsets.all(18),
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final border = BorderRadius.circular(radius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: border,
        boxShadow: const [
          BoxShadow(
            color: Color(0x18040923),
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: border,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: p.panel,
              border: Border.all(color: p.line),
              borderRadius: border,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class Skeleton extends StatelessWidget {
  final double height;

  const Skeleton({this.height = 250, super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Semantics(
      label: 'Загрузка',
      child: Shimmer.fromColors(
        enabled: !MediaQuery.disableAnimationsOf(context),
        baseColor: p.panel,
        highlightColor: p.ink.withValues(alpha: 0.25),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: p.ink,
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
    );
  }
}

class PressScale extends StatefulWidget {
  final Widget child;

  const PressScale({required this.child, super.key});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool down = false;

  void update(bool next) {
    if (mounted && down != next) {
      setState(() {
        down = next;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => update(true),
      onPointerCancel: (_) => update(false),
      onPointerUp: (_) => update(false),
      child: AnimatedScale(
        scale: down && !MediaQuery.disableAnimationsOf(context) ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 130),
        child: widget.child,
      ),
    );
  }
}
