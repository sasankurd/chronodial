import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../models/hardware_skin.dart';
import '../theme/chrono_theme.dart';

/// Shared radii so every dial face (rotary, breath orb, clock) lines up.
class DialGeometry {
  DialGeometry(Size size)
      : center = size.center(Offset.zero),
        radius = math.min(size.width, size.height) / 2;

  final Offset center;
  final double radius;

  double get tickOuter => radius * 0.92;
  double get numeralRadius => radius * 0.785;
  double get arcRadius => radius * 0.715;
  double get knobRadius => radius * 0.655;

  /// Stroke scale relative to a 160px-radius reference dial.
  double get scale => (radius / 160).clamp(0.8, 1.7).toDouble();
}

/// Paints the machined outer bezel shared by every face.
void paintBezel(Canvas canvas, DialGeometry g) {
  final c = g.center;
  final r = g.radius;
  final rect = Rect.fromCircle(center: c, radius: r);
  final p = ChronoColors.palette;

  // Drop shadow so the instrument floats off the matte background.
  canvas.drawCircle(
    c.translate(0, r * 0.03),
    r * 0.97,
    Paint()
      ..color = Colors.black.withValues(alpha: p.shadowAlpha)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.06),
  );

  // Face.
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.4),
        radius: 1.1,
        colors: p.face,
        stops: const [0.0, 0.6, 1.0],
      ).createShader(rect),
  );

  // Brushed metal rim: a sweep gradient reads as light catching a bevel.
  canvas.drawCircle(
    c,
    r - 1,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = SweepGradient(
        colors: [p.rimLight, p.rimDark, p.rimLight, p.rimDark, p.rimLight],
      ).createShader(rect),
  );

  // Inner hairline.
  canvas.drawCircle(
    c,
    r - 4,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ChronoColors.hairline,
  );
}

/// A tactile rotary dial.
///
/// Drag in a circle to change [value]. The dial tracks the continuous angular
/// delta from its centre (handling the ±π seam), converts it to units via
/// [unitsPerTurn], snaps to [step] detents and clamps to [minValue]..[maxValue].
/// Pass a null [onChanged] for a display-only dial.
class RotaryDial extends StatefulWidget {
  const RotaryDial({
    super.key,
    required this.skin,
    required this.accent,
    required this.tickCount,
    required this.majorTickEvery,
    required this.progress,
    this.value = 0,
    this.minValue = 0,
    this.maxValue = 0,
    this.step = 1,
    this.unitsPerTurn = 60,
    this.onChanged,
    this.onDetent,
    this.cycleDots = 0,
    this.cycleFilled = 0,
    this.flash = 0,
    this.numerals = const [],
    this.semanticLabel,
    this.semanticValue,
    this.valueFormatter,
    this.marker,
    this.child,
  });

  final HardwareSkin skin;
  final Color accent;
  final int tickCount;
  final int majorTickEvery;

  /// Arc fill and knob rotation, in turns. Values above 1 show a second lap.
  final double progress;

  final int value;
  final int minValue;
  final int maxValue;
  final int step;
  final int unitsPerTurn;

  final ValueChanged<int>? onChanged;

  /// Called once per detent crossed while dragging (for haptics / clicks).
  final VoidCallback? onDetent;

  final int cycleDots;
  final int cycleFilled;

  /// 0..1 phase-transition flash intensity.
  final double flash;
  final List<String> numerals;
  final String? semanticLabel;
  final String? semanticValue;

  /// Formats a dial value for screen readers (used for the value it would
  /// change to on increase/decrease). Defaults to the raw number.
  final String Function(int value)? valueFormatter;

  /// Optional target position (in turns) drawn as a marker outside the arc.
  final double? marker;

  /// Usually the central readout.
  final Widget? child;

  @override
  State<RotaryDial> createState() => _RotaryDialState();
}

class _RotaryDialState extends State<RotaryDial> {
  double? _lastAngle;
  double _raw = 0;
  int _lastEmitted = 0;
  bool _dragging = false;

  bool get _interactive => widget.onChanged != null;

  void _onPanStart(DragStartDetails details) {
    _raw = widget.value.toDouble();
    _lastEmitted = widget.value;
    _lastAngle = _angleAt(details.localPosition);
    setState(() => _dragging = true);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;

    final angle = _angleAt(details.localPosition);
    if (angle == null) {
      // Inside the dead zone the angle is unstable; re-anchor on exit.
      _lastAngle = null;
      return;
    }
    final last = _lastAngle;
    _lastAngle = angle;
    if (last == null) return;

    // Continuous delta across the atan2 seam: never jump a full turn.
    var delta = angle - last;
    if (delta > math.pi) {
      delta -= 2 * math.pi;
    } else if (delta < -math.pi) {
      delta += 2 * math.pi;
    }

    // Clamping the raw accumulator means reversing at a limit responds
    // immediately instead of "unwinding" invisible overshoot first.
    _raw = (_raw + delta / (2 * math.pi) * widget.unitsPerTurn)
        .clamp(widget.minValue.toDouble(), widget.maxValue.toDouble())
        .toDouble();

    final snapped = ((_raw / widget.step).round() * widget.step)
        .clamp(widget.minValue, widget.maxValue)
        .toInt();

    if (snapped != _lastEmitted) {
      _lastEmitted = snapped;
      onChanged(snapped);
      widget.onDetent?.call();
    }
  }

  void _endDrag() {
    _lastAngle = null;
    if (_dragging) setState(() => _dragging = false);
  }

  /// Angle of [local] around the dial centre, or null inside the dead zone.
  double? _angleAt(Offset local) {
    final size = context.size;
    if (size == null) return null;
    final v = local - size.center(Offset.zero);
    if (v.distance < size.shortestSide * 0.08) return null;
    return math.atan2(v.dy, v.dx);
  }

  void _nudge(int direction) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    final next = (widget.value + direction * widget.step)
        .clamp(widget.minValue, widget.maxValue)
        .toInt();
    if (next != widget.value) {
      onChanged(next);
      widget.onDetent?.call();
    }
  }

  String _format(int v) => widget.valueFormatter?.call(v) ?? '$v';

  int _stepped(int direction) => (widget.value + direction * widget.step)
      .clamp(widget.minValue, widget.maxValue)
      .toInt();

  @override
  Widget build(BuildContext context) {
    final interactive = _interactive;
    final canIncrease = interactive && _stepped(1) != widget.value;
    final canDecrease = interactive && _stepped(-1) != widget.value;
    // Flutter requires a value plus increased/decreased values whenever the
    // node offers increase/decrease actions.
    final value = interactive ? _format(widget.value) : widget.semanticValue;
    return Semantics(
      slider: interactive,
      label: widget.semanticLabel,
      value: value,
      increasedValue: canIncrease ? _format(_stepped(1)) : null,
      decreasedValue: canDecrease ? _format(_stepped(-1)) : null,
      onIncrease: canIncrease ? () => _nudge(1) : null,
      onDecrease: canDecrease ? () => _nudge(-1) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: interactive ? _onPanStart : null,
        onPanUpdate: interactive ? _onPanUpdate : null,
        onPanEnd: interactive ? (_) => _endDrag() : null,
        onPanCancel: interactive ? _endDrag : null,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: DialPainter(
              style: widget.skin.style,
              accent: widget.accent,
              tickCount: widget.tickCount,
              majorTickEvery: widget.majorTickEvery,
              progress: widget.progress,
              numerals: widget.numerals,
              cycleDots: widget.cycleDots,
              cycleFilled: widget.cycleFilled,
              flash: widget.flash,
              active: _dragging,
              marker: widget.marker,
            ),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// Paints ticks, numerals, the glowing progress arc, the rotating knurled
/// knob with its needle, cycle dots and the phase flash.
class DialPainter extends CustomPainter {
  DialPainter({
    required this.style,
    required this.accent,
    required this.tickCount,
    required this.majorTickEvery,
    required this.progress,
    required this.numerals,
    required this.cycleDots,
    required this.cycleFilled,
    required this.flash,
    required this.active,
    this.marker,
  });

  final SkinStyle style;
  final Color accent;
  final int tickCount;
  final int majorTickEvery;
  final double progress;
  final List<String> numerals;
  final int cycleDots;
  final int cycleFilled;
  final double flash;
  final bool active;
  final double? marker;

  @override
  void paint(Canvas canvas, Size size) {
    final g = DialGeometry(size);
    final c = g.center;
    final r = g.radius;
    final k = g.scale;

    paintBezel(canvas, g);

    final lit = progress <= 0 ? 0.0 : math.min(progress, 1.0);

    // ---- Ticks -----------------------------------------------------------
    final tickPaint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < tickCount; i++) {
      final major = majorTickEvery > 0 && i % majorTickEvery == 0;
      final a = -math.pi / 2 + i * 2 * math.pi / tickCount;
      final dir = Offset(math.cos(a), math.sin(a));
      final len = r * (major ? style.majorTickLength : style.minorTickLength);

      var color = ChronoColors.ink(major ? style.majorTickColor : style.minorTickColor);
      if (lit > 0 && i / tickCount < lit) {
        color = Color.lerp(color, accent, 0.8)!;
      }
      final zero = style.zeroMarkerColor;
      if (i == 0 && zero != null) color = zero;

      tickPaint
        ..color = color
        ..strokeWidth = (major ? style.majorTickWidth : style.minorTickWidth) * k;
      canvas.drawLine(
        c + dir * g.tickOuter,
        c + dir * (g.tickOuter - len),
        tickPaint,
      );
    }

    // ---- Numerals --------------------------------------------------------
    for (var i = 0; i < numerals.length; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / numerals.length;
      final tp = TextPainter(
        text: TextSpan(
          text: numerals[i],
          style: TextStyle(
            color: ChronoColors.ink(style.numeralColor),
            fontSize: r * 0.062,
            fontWeight: style.numeralWeight,
            fontFeatures: ChronoType.tabular,
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + Offset(math.cos(a), math.sin(a)) * g.numeralRadius;
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }

    // ---- Progress arc ----------------------------------------------------
    final arcRect = Rect.fromCircle(center: c, radius: g.arcRadius);
    final arcW = r * style.arcWidth;
    canvas.drawCircle(
      c,
      g.arcRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = arcW
        ..color = ChronoColors.hairlineSoft,
    );
    if (lit > 0) {
      final sweep = lit * 2 * math.pi;
      // Glow underlay.
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = arcW * 2.4
          ..strokeCap = StrokeCap.round
          ..color = accent.withValues(alpha: 0.45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, style.glowSigma * k),
      );
      // Crisp arc, brightening toward its leading edge.
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = arcW
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            startAngle: 0,
            endAngle: math.max(sweep, 0.0001),
            colors: [accent.withValues(alpha: 0.55), accent],
            transform: const GradientRotation(-math.pi / 2),
          ).createShader(arcRect),
      );
    }

    // ---- Knob ------------------------------------------------------------
    final kr = g.knobRadius;
    final knobAngle = progress * 2 * math.pi;
    final knobRect = Rect.fromCircle(center: c, radius: kr);

    canvas.drawCircle(
      c.translate(0, kr * 0.04),
      kr,
      Paint()
        ..color = Colors.black.withValues(alpha: ChronoColors.palette.shadowAlpha * 0.9)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, kr * 0.08),
    );
    // Anisotropic metal: rotating the sweep makes the knob visibly turn.
    canvas.drawCircle(
      c,
      kr,
      Paint()
        ..shader = SweepGradient(
          colors: ChronoColors.palette.knob,
          transform: GradientRotation(knobAngle),
        ).createShader(knobRect),
    );
    // Darken the centre so the readout stays legible.
    canvas.drawCircle(
      c,
      kr,
      Paint()
        ..shader = RadialGradient(
          colors: [
            ChronoColors.palette.knobCenter.withValues(alpha: 0.94),
            ChronoColors.palette.knobCenter.withValues(alpha: 0.69),
            ChronoColors.palette.knobCenter.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.62, 1.0],
        ).createShader(knobRect),
    );
    canvas.drawCircle(
      c,
      kr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 1.5 : 1
        ..color = active ? accent.withValues(alpha: 0.6) : ChronoColors.hairline,
    );

    // Knurled grip edge.
    if (style.knurlCount > 0) {
      final knurl = Paint()
        ..strokeWidth = 1 * k
        ..color = (ChronoColors.palette.isLight ? Colors.black : Colors.white)
            .withValues(alpha: active ? 0.12 : 0.07);
      for (var i = 0; i < style.knurlCount; i++) {
        final a = knobAngle - math.pi / 2 + i * 2 * math.pi / style.knurlCount;
        final dir = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(c + dir * (kr - 1.5), c + dir * (kr - r * 0.035), knurl);
      }
    }

    // Needle.
    final na = knobAngle - math.pi / 2;
    final nd = Offset(math.cos(na), math.sin(na));
    final needleColor = style.needleColor ?? accent;
    switch (style.needle) {
      case NeedleStyle.bar:
        {
          final p1 = c + nd * (kr * 0.80);
          final p2 = c + nd * (kr * 0.95);
          canvas.drawLine(
            p1,
            p2,
            Paint()
              ..color = needleColor.withValues(alpha: 0.5)
              ..strokeWidth = r * 0.05
              ..strokeCap = StrokeCap.round
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * k),
          );
          canvas.drawLine(
            p1,
            p2,
            Paint()
              ..color = needleColor
              ..strokeWidth = r * 0.026
              ..strokeCap = StrokeCap.round,
          );
        }
      case NeedleStyle.slim:
        {
          final p1 = c + nd * (kr * 0.70);
          final p2 = c + nd * (kr * 0.97);
          final paint = Paint()
            ..color = needleColor
            ..strokeWidth = 1.4 * k
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(p1, p2, paint);
          canvas.drawCircle(p1, 2.2 * k, paint);
        }
      case NeedleStyle.triangle:
        {
          final tip = c + nd * (kr * 0.96);
          final base = c + nd * (kr * 0.82);
          final perp = Offset(-nd.dy, nd.dx) * (r * 0.028);
          final path = Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo(base.dx + perp.dx, base.dy + perp.dy)
            ..lineTo(base.dx - perp.dx, base.dy - perp.dy)
            ..close();
          canvas.drawPath(path, Paint()..color = needleColor);
        }
    }

    // Second-lap indicator for values beyond one full turn.
    if (progress > 1) {
      final lap = math.min(progress - 1, 1.0) * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: kr - 6 * k),
        -math.pi / 2,
        lap,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * k
          ..strokeCap = StrokeCap.round
          ..color = accent.withValues(alpha: 0.8),
      );
    }

    // ---- Cycle dots ------------------------------------------------------
    if (cycleDots > 0) {
      final spacing = r * 0.07;
      final dotR = r * 0.017;
      final y = c.dy + kr * 0.6;
      final startX = c.dx - spacing * (cycleDots - 1) / 2;
      for (var i = 0; i < cycleDots; i++) {
        final p = Offset(startX + i * spacing, y);
        if (i < cycleFilled) {
          canvas.drawCircle(
            p,
            dotR * 1.8,
            Paint()
              ..color = accent.withValues(alpha: 0.35)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * k),
          );
          canvas.drawCircle(p, dotR, Paint()..color = accent);
        } else {
          canvas.drawCircle(
            p,
            dotR,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = ChronoColors.palette.dotEmpty,
          );
        }
      }
    }

    // ---- Target marker ---------------------------------------------------
    final m = marker;
    if (m != null) {
      final a = -math.pi / 2 + (m % 1.0) * 2 * math.pi;
      final d = Offset(math.cos(a), math.sin(a));
      final pos = c + d * (g.arcRadius + math.max(arcW, 3.0 * k) * 2.2);
      canvas.drawCircle(
        pos,
        5 * k,
        Paint()
          ..color = accent.withValues(alpha: 0.4)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * k),
      );
      canvas.drawCircle(pos, 3.2 * k, Paint()..color = ChronoColors.textPrimary);
      canvas.drawCircle(
        pos,
        3.2 * k,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = accent,
      );
    }

    // ---- Phase flash -----------------------------------------------------
    if (flash > 0) {
      canvas.drawCircle(
        c,
        g.arcRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(arcW, 3.0) * 5
          ..color = accent.withValues(alpha: 0.5 * flash)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 14 * k),
      );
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
  bool shouldRepaint(DialPainter old) =>
      old.style != style ||
      old.accent != accent ||
      old.tickCount != tickCount ||
      old.majorTickEvery != majorTickEvery ||
      old.progress != progress ||
      old.cycleDots != cycleDots ||
      old.cycleFilled != cycleFilled ||
      old.flash != flash ||
      old.active != active ||
      old.marker != marker ||
      !listEquals(old.numerals, numerals);
}
