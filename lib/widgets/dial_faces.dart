import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/hardware_skin.dart';
import '../theme/chrono_theme.dart';
import 'rotary_dial.dart';

/// Breathwork face: the dial becomes an expanding/contracting geometric orb.
class BreathOrbPainter extends CustomPainter {
  BreathOrbPainter({
    required this.style,
    required this.accent,
    required this.expansion,
    required this.spin,
    required this.flash,
  });

  final SkinStyle style;
  final Color accent;

  /// 0 = fully contracted, 1 = fully expanded.
  final double expansion;

  /// Slow rotation in radians for the polygon layers.
  final double spin;
  final double flash;

  @override
  void paint(Canvas canvas, Size size) {
    final g = DialGeometry(size);
    final c = g.center;
    final r = g.radius;
    final k = g.scale;

    paintBezel(canvas, g);

    // Sparse guide ticks.
    final tick = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = style.minorTickWidth * k
      ..color = style.minorTickColor.withValues(alpha: 0.6);
    for (var i = 0; i < 24; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 24;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * g.tickOuter, c + d * (g.tickOuter - r * 0.03), tick);
    }

    final minR = g.knobRadius * 0.34;
    final maxR = g.knobRadius * 1.02;
    final orbR = minR + (maxR - minR) * expansion;

    // Guide rings for the breath range.
    final guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ChronoColors.hairline;
    canvas.drawCircle(c, maxR, guide);
    canvas.drawCircle(c, minR, guide);

    // Soft luminous body.
    canvas.drawCircle(
      c,
      orbR * 1.25,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.30 + 0.15 * expansion),
            accent.withValues(alpha: 0.07),
            accent.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.7, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: orbR * 1.25)),
    );

    // Three counter-rotating hexagonal layers.
    for (var layer = 0; layer < 3; layer++) {
      final rr = orbR * (1 - layer * 0.17);
      final dir = layer.isEven ? 1.0 : -1.0;
      final rot = spin * dir * (1 + layer * 0.35) + layer * math.pi / 6;
      final path = Path();
      for (var i = 0; i <= 6; i++) {
        final a = rot + i * math.pi / 3;
        final p = c + Offset(math.cos(a), math.sin(a)) * rr;
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = (1.6 - layer * 0.3) * k
          ..color = accent.withValues(alpha: 0.9 - layer * 0.25),
      );
    }

    // Crisp outer orb line.
    canvas.drawCircle(
      c,
      orbR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * k
        ..color = accent.withValues(alpha: 0.55),
    );

    if (flash > 0) {
      canvas.drawCircle(
        c,
        r - 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = accent.withValues(alpha: 0.8 * flash),
      );
    }
  }

  @override
  bool shouldRepaint(BreathOrbPainter old) =>
      old.expansion != expansion ||
      old.spin != spin ||
      old.accent != accent ||
      old.style != style ||
      old.flash != flash;
}

/// Desk clock face: minimalist analog with a smooth sweeping second hand.
class AnalogClockPainter extends CustomPainter {
  AnalogClockPainter({
    required this.time,
    required this.style,
    required this.accent,
  });

  final DateTime time;
  final SkinStyle style;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final g = DialGeometry(size);
    final c = g.center;
    final r = g.radius;
    final k = g.scale;
    final kr = g.knobRadius;

    paintBezel(canvas, g);

    // Minute track.
    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 60; i++) {
      final major = i % 5 == 0;
      final quarter = i % 15 == 0;
      final a = -math.pi / 2 + i * 2 * math.pi / 60;
      final d = Offset(math.cos(a), math.sin(a));
      final len = r * (quarter
          ? style.majorTickLength * 1.4
          : major
              ? style.majorTickLength
              : style.minorTickLength);
      var color = major ? style.majorTickColor : style.minorTickColor;
      final zero = style.zeroMarkerColor;
      if (i == 0 && zero != null) color = zero;
      tick
        ..color = color
        ..strokeWidth = (major ? style.majorTickWidth : style.minorTickWidth) * k;
      canvas.drawLine(c + d * g.tickOuter, c + d * (g.tickOuter - len), tick);
    }

    // Wordmark.
    _text(
      canvas,
      'CHRONODIAL',
      c + Offset(0, -kr * 0.42),
      TextStyle(
        color: ChronoColors.textTertiary,
        fontSize: r * 0.045,
        letterSpacing: r * 0.012,
        fontWeight: FontWeight.w600,
      ),
    );

    // Date window at 3 o'clock.
    final windowCenter = c + Offset(kr * 0.62, 0);
    final window = RRect.fromRectAndRadius(
      Rect.fromCenter(center: windowCenter, width: r * 0.17, height: r * 0.12),
      Radius.circular(r * 0.02),
    );
    canvas.drawRRect(window, Paint()..color = ChronoColors.surface);
    canvas.drawRRect(
      window,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ChronoColors.hairline,
    );
    _text(
      canvas,
      time.day.toString(),
      windowCenter,
      TextStyle(
        color: ChronoColors.textPrimary,
        fontSize: r * 0.065,
        fontWeight: FontWeight.w500,
        fontFeatures: ChronoType.tabular,
      ),
    );

    final sec = time.second + time.millisecond / 1000 + time.microsecond / 1e6;
    final minutes = time.minute + sec / 60;
    final hours = (time.hour % 12) + minutes / 60;
    final secondColor = style.needleColor ?? accent;

    _hand(canvas, c, hours / 12, kr * 0.52, 4.4 * k, ChronoColors.textPrimary);
    _hand(canvas, c, minutes / 60, kr * 0.82, 2.6 * k, ChronoColors.textPrimary);
    _hand(canvas, c, sec / 60, kr * 0.94, 1.1 * k, secondColor, tail: kr * 0.2);

    canvas.drawCircle(c, 4.5 * k, Paint()..color = secondColor);
    canvas.drawCircle(c, 1.8 * k, Paint()..color = ChronoColors.background);
  }

  void _hand(
    Canvas canvas,
    Offset c,
    double turns,
    double length,
    double width,
    Color color, {
    double tail = 0,
  }) {
    final a = turns * 2 * math.pi - math.pi / 2;
    final d = Offset(math.cos(a), math.sin(a));
    final from = c - d * tail;
    final to = c + d * length;
    canvas.drawLine(
      from.translate(1, 2),
      to.translate(1, 2),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawLine(
      from,
      to,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void _text(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(AnalogClockPainter old) =>
      old.time != time || old.style != style || old.accent != accent;
}

/// Flip-style HH:MM digital readout for the desk clock.
class FlipClockReadout extends StatelessWidget {
  const FlipClockReadout({
    super.key,
    required this.time,
    required this.accent,
    this.use24h = true,
  });

  final DateTime time;
  final Color accent;
  final bool use24h;

  @override
  Widget build(BuildContext context) {
    final h = use24h ? time.hour : (time.hour % 12 == 0 ? 12 : time.hour % 12);
    final hh = h.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return Semantics(
      label: 'Time $hh:$mm',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            FlipDigit(digit: hh[0]),
            const SizedBox(width: 4),
            FlipDigit(digit: hh[1]),
            _BlinkColon(on: time.second.isEven, accent: accent),
            FlipDigit(digit: mm[0]),
            const SizedBox(width: 4),
            FlipDigit(digit: mm[1]),
            if (!use24h) ...[
              const SizedBox(width: 8),
              Text(
                time.hour < 12 ? 'AM' : 'PM',
                style: ChronoType.caption.copyWith(color: accent),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BlinkColon extends StatelessWidget {
  const _BlinkColon({required this.on, required this.accent});

  final bool on;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: on ? 0.9 : 0.25,
      duration: const Duration(milliseconds: 300),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dot(),
            const SizedBox(height: 12),
            _dot(),
          ],
        ),
      ),
    );
  }

  Widget _dot() => Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
      );
}

/// A single split-flap digit card that flips when its value changes.
class FlipDigit extends StatelessWidget {
  const FlipDigit({super.key, required this.digit});

  final String digit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 58,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final rotate = Tween<double>(begin: math.pi / 2, end: 0).animate(animation);
          return AnimatedBuilder(
            animation: rotate,
            child: child,
            builder: (context, c) => Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002)
                ..rotateX(rotate.value),
              child: c,
            ),
          );
        },
        child: _DigitCard(key: ValueKey(digit), digit: digit),
      ),
    );
  }
}

class _DigitCard extends StatelessWidget {
  const _DigitCard({super.key, required this.digit});

  final String digit;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1A1F), Color(0xFF111114)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ChronoColors.hairline),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            digit,
            style: ChronoType.readout.copyWith(
              fontSize: 40,
              fontWeight: FontWeight.w300,
              letterSpacing: 0,
            ),
          ),
          // The split line of a flap display.
          Container(height: 1, color: ChronoColors.background.withValues(alpha: 0.9)),
        ],
      ),
    );
  }
}
