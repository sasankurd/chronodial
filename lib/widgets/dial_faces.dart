import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/hardware_skin.dart';
import '../theme/chrono_theme.dart';
import 'rotary_dial.dart';

void _paintText(Canvas canvas, String text, Offset center, TextStyle style) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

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

    final tick = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = style.minorTickWidth * k
      ..color = ChronoColors.ink(style.minorTickColor).withValues(alpha: 0.6);
    for (var i = 0; i < 24; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 24;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * g.tickOuter, c + d * (g.tickOuter - r * 0.03), tick);
    }

    final minR = g.knobRadius * 0.34;
    final maxR = g.knobRadius * 1.02;
    final orbR = minR + (maxR - minR) * expansion;

    final guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ChronoColors.hairline;
    canvas.drawCircle(c, maxR, guide);
    canvas.drawCircle(c, minR, guide);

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

void _drawHand(
  Canvas canvas,
  Offset c,
  double turns,
  double length,
  double width,
  Color color, {
  double tail = 0,
  double shadowAlpha = 0.5,
}) {
  final a = turns * 2 * math.pi - math.pi / 2;
  final d = Offset(math.cos(a), math.sin(a));
  final from = c - d * tail;
  final to = c + d * length;
  canvas.drawLine(
    from.translate(1, 2),
    to.translate(1, 2),
    Paint()
      ..color = Colors.black.withValues(alpha: shadowAlpha)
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

/// Hours/minutes/seconds as fractional turns for smooth hand sweep.
({double hours, double minutes, double seconds}) _handTurns(DateTime t) {
  final sec = t.second + t.millisecond / 1000 + t.microsecond / 1e6;
  final min = t.minute + sec / 60;
  final hr = (t.hour % 12) + min / 60;
  return (hours: hr / 12, minutes: min / 60, seconds: sec / 60);
}

/// Classic face: minute track, 12/6/9 numerals, date window, sweeping seconds.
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

    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 60; i++) {
      final major = i % 5 == 0;
      final quarter = i % 15 == 0;
      final a = -math.pi / 2 + i * 2 * math.pi / 60;
      final d = Offset(math.cos(a), math.sin(a));
      final len = r *
          (quarter
              ? style.majorTickLength * 1.4
              : major
                  ? style.majorTickLength
                  : style.minorTickLength);
      var color = ChronoColors.ink(major ? style.majorTickColor : style.minorTickColor);
      final zero = style.zeroMarkerColor;
      if (i == 0 && zero != null) color = zero;
      tick
        ..color = color
        ..strokeWidth = (major ? style.majorTickWidth : style.minorTickWidth) * k;
      canvas.drawLine(c + d * g.tickOuter, c + d * (g.tickOuter - len), tick);
    }

    // Arabic numerals at 12, 6 and 9 (3 o'clock holds the date window).
    final numeral = TextStyle(
      color: ChronoColors.ink(style.numeralColor),
      fontSize: r * 0.11,
      fontWeight: style.numeralWeight,
      fontFeatures: ChronoType.tabular,
    );
    final nr = g.numeralRadius - r * 0.02;
    _paintText(canvas, '12', c + Offset(0, -nr), numeral);
    _paintText(canvas, '6', c + Offset(0, nr), numeral);
    _paintText(canvas, '9', c + Offset(-nr, 0), numeral);

    _paintText(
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

    final windowCenter = c + Offset(kr * 0.72, 0);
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
    _paintText(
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

    final t = _handTurns(time);
    final secondColor = style.needleColor ?? accent;
    final shadow = ChronoColors.palette.shadowAlpha;

    _drawHand(canvas, c, t.hours, kr * 0.52, 4.4 * k, ChronoColors.textPrimary,
        shadowAlpha: shadow);
    _drawHand(canvas, c, t.minutes, kr * 0.82, 2.6 * k, ChronoColors.textPrimary,
        shadowAlpha: shadow);
    _drawHand(canvas, c, t.seconds, kr * 0.94, 1.1 * k, secondColor,
        tail: kr * 0.2, shadowAlpha: shadow);

    canvas.drawCircle(c, 4.5 * k, Paint()..color = secondColor);
    canvas.drawCircle(c, 1.8 * k, Paint()..color = ChronoColors.background);
  }

  @override
  bool shouldRepaint(AnalogClockPainter old) =>
      old.time != time || old.style != style || old.accent != accent;
}

/// Digital face: a ring of 60 dots fills with the seconds. The digits
/// themselves are a [FlipClockReadout] placed in the centre.
class DigitalClockPainter extends CustomPainter {
  DigitalClockPainter({required this.time, required this.accent});

  final DateTime time;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final g = DialGeometry(size);
    final c = g.center;
    final r = g.radius;
    final k = g.scale;

    paintBezel(canvas, g);

    final sec = time.second + time.millisecond / 1000;
    final ringR = g.tickOuter - r * 0.04;
    for (var i = 0; i < 60; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 60;
      final p = c + Offset(math.cos(a), math.sin(a)) * ringR;
      final major = i % 5 == 0;
      final passed = i < time.second;
      final current = i == time.second;
      final dotR = (major ? 2.6 : 1.8) * k;
      if (current) {
        // Current second pulses in during the second.
        final pulse = 0.5 + 0.5 * math.sin((sec % 1) * math.pi);
        canvas.drawCircle(
          p,
          dotR * 2.6,
          Paint()
            ..color = accent.withValues(alpha: 0.35 * pulse)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * k),
        );
        canvas.drawCircle(p, dotR * 1.4, Paint()..color = accent);
      } else {
        canvas.drawCircle(
          p,
          dotR,
          Paint()
            ..color = passed
                ? accent.withValues(alpha: 0.85)
                : ChronoColors.palette.dotEmpty,
        );
      }
    }

    // Inner track.
    canvas.drawCircle(
      c,
      g.arcRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ChronoColors.hairline,
    );
  }

  @override
  bool shouldRepaint(DigitalClockPainter old) => old.time != time || old.accent != accent;
}

/// "Old money" dress watch: cream enamel dial, gold case, Roman numerals,
/// dauphine hands and a small-seconds sub-dial with a blued hand.
class OldMoneyClockPainter extends CustomPainter {
  OldMoneyClockPainter({required this.time});

  final DateTime time;

  static const _ink = Color(0xFF2A2217);
  static const _gold = Color(0xFFB8913F);
  static const _blued = Color(0xFF1F3F8A);
  static const _serif = 'serif';
  static const _serifFallback = ['Georgia', 'Times New Roman', 'Noto Serif'];
  static const _romans = ['XII', 'I', 'II', 'III', 'IIII', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI'];

  @override
  void paint(Canvas canvas, Size size) {
    final g = DialGeometry(size);
    final c = g.center;
    final r = g.radius;
    final k = g.scale;
    final rect = Rect.fromCircle(center: c, radius: r);

    // Case shadow.
    canvas.drawCircle(
      c.translate(0, r * 0.03),
      r * 0.97,
      Paint()
        ..color = Colors.black.withValues(alpha: ChronoColors.palette.shadowAlpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.06),
    );

    // Polished gold case.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const SweepGradient(
          colors: [
            Color(0xFFE9CF8A),
            Color(0xFF8C6A2C),
            Color(0xFFF3DFA2),
            Color(0xFF9A7634),
            Color(0xFFE9CF8A),
          ],
        ).createShader(rect),
    );
    // Cream enamel dial.
    final dialR = r * 0.9;
    canvas.drawCircle(
      c,
      dialR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.3),
          colors: [Color(0xFFFBF6EA), Color(0xFFF1E8D2), Color(0xFFE3D6B8)],
          stops: [0.0, 0.7, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: dialR)),
    );
    canvas.drawCircle(
      c,
      dialR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * k
        ..color = _gold,
    );

    // Railway minute track.
    final outer = dialR * 0.95;
    final inner = dialR * 0.89;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8 * k
      ..color = _ink;
    canvas.drawCircle(c, outer, track);
    canvas.drawCircle(c, inner, track);
    for (var i = 0; i < 60; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 60;
      final d = Offset(math.cos(a), math.sin(a));
      final major = i % 5 == 0;
      canvas.drawLine(
        c + d * outer,
        c + d * (major ? inner - dialR * 0.025 : inner),
        Paint()
          ..color = _ink
          ..strokeWidth = (major ? 1.6 : 0.7) * k,
      );
    }

    // Roman numerals, upright.
    final romanR = dialR * 0.74;
    for (var i = 0; i < 12; i++) {
      if (i == 6) continue; // VI sits under the small-seconds dial
      final a = -math.pi / 2 + i * 2 * math.pi / 12;
      _paintText(
        canvas,
        _romans[i],
        c + Offset(math.cos(a), math.sin(a)) * romanR,
        TextStyle(
          color: _ink,
          fontSize: r * 0.1,
          fontFamily: _serif,
          fontFamilyFallback: _serifFallback,
          fontWeight: FontWeight.w400,
          letterSpacing: -0.5,
        ),
      );
    }

    // Maker's name.
    _paintText(
      canvas,
      'CHRONODIAL',
      c + Offset(0, -dialR * 0.38),
      TextStyle(
        color: _ink,
        fontSize: r * 0.05,
        fontFamily: _serif,
        fontFamilyFallback: _serifFallback,
        letterSpacing: r * 0.012,
      ),
    );
    _paintText(
      canvas,
      'Automatic',
      c + Offset(0, -dialR * 0.27),
      TextStyle(
        color: _ink.withValues(alpha: 0.7),
        fontSize: r * 0.04,
        fontFamily: _serif,
        fontFamilyFallback: _serifFallback,
        fontStyle: FontStyle.italic,
      ),
    );

    // Small-seconds sub-dial at 6 o'clock.
    final subC = c + Offset(0, dialR * 0.46);
    final subR = dialR * 0.2;
    canvas.drawCircle(
      subC,
      subR,
      Paint()..color = const Color(0xFFEDE2C6),
    );
    canvas.drawCircle(subC, subR, track);
    for (var i = 0; i < 60; i += 5) {
      final a = -math.pi / 2 + i * 2 * math.pi / 60;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        subC + d * subR,
        subC + d * (subR * (i % 15 == 0 ? 0.72 : 0.82)),
        Paint()
          ..color = _ink
          ..strokeWidth = 0.9 * k,
      );
    }

    final t = _handTurns(time);
    // Small-seconds hand ticks once per second, like a real movement.
    _drawHand(canvas, subC, time.second / 60, subR * 0.86, 1.0 * k, _blued,
        tail: subR * 0.2, shadowAlpha: 0.2);
    canvas.drawCircle(subC, 2.2 * k, Paint()..color = _blued);

    // Dauphine hands.
    _dauphine(canvas, c, t.hours, dialR * 0.5, r * 0.045);
    _dauphine(canvas, c, t.minutes, dialR * 0.8, r * 0.035);

    canvas.drawCircle(c, 4.2 * k, Paint()..color = _gold);
    canvas.drawCircle(c, 1.8 * k, Paint()..color = _ink);
  }

  /// A faceted, two-tone dauphine hand.
  void _dauphine(Canvas canvas, Offset c, double turns, double length, double width) {
    final a = turns * 2 * math.pi - math.pi / 2;
    final d = Offset(math.cos(a), math.sin(a));
    final n = Offset(-d.dy, d.dx);
    final tip = c + d * length;
    final mid = c + d * (length * 0.22);
    final tail = c - d * (length * 0.12);
    final left = mid + n * (width / 2);
    final right = mid - n * (width / 2);

    final shadow = Path()
      ..moveTo(tip.dx + 1, tip.dy + 2)
      ..lineTo(left.dx + 1, left.dy + 2)
      ..lineTo(tail.dx + 1, tail.dy + 2)
      ..lineTo(right.dx + 1, right.dy + 2)
      ..close();
    canvas.drawPath(
      shadow,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    final lightHalf = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(left.dx, left.dy)
      ..lineTo(tail.dx, tail.dy)
      ..close();
    final darkHalf = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(tail.dx, tail.dy)
      ..close();
    canvas.drawPath(lightHalf, Paint()..color = const Color(0xFFD9B866));
    canvas.drawPath(darkHalf, Paint()..color = const Color(0xFF8E6B28));
  }

  @override
  bool shouldRepaint(OldMoneyClockPainter old) => old.time != time;
}

/// Flip-style HH:MM digital readout.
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
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ChronoColors.surfaceHigh, ChronoColors.surface],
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
          Container(height: 1, color: ChronoColors.background.withValues(alpha: 0.9)),
        ],
      ),
    );
  }
}
