import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/storage_service.dart';
import '../theme/chrono_theme.dart';

/// Modal sheet with total focus hours, the current streak and a compact
/// 7-column (Mon–Sun) contribution heatmap.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.storage, required this.accent});

  final StorageService storage;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final total = storage.totalFocusSeconds;
    final streak = storage.currentStreak();
    final today = storage.secondsOn(DateTime.now());
    final intents = storage.intentSeconds.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ChronoColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: ChronoColors.hairline),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ChronoColors.hairline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(L.t('stats.log'), style: ChronoType.caption.copyWith(color: accent)),
                const SizedBox(height: 4),
                Text(
                  L.t('stats.title'),
                  style: ChronoType.label.copyWith(fontSize: 20, fontWeight: FontWeight.w300),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: L.t('stats.total'),
                        value: (total / 3600).toStringAsFixed(1),
                        unit: L.t('stats.hrs'),
                        accent: accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: L.t('stats.streak'),
                        value: '$streak',
                        unit: streak == 1 ? L.t('stats.day') : L.t('stats.days'),
                        accent: accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: L.t('stats.today'),
                        value: '${today ~/ 60}',
                        unit: L.t('stats.min'),
                        accent: accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Text(L.t('stats.weeks'), style: ChronoType.caption),
                const SizedBox(height: 12),
                _FocusHeatmap(daily: storage.dailySeconds, accent: accent, weeks: 12),
                const SizedBox(height: 10),
                _Legend(accent: accent),
                const SizedBox(height: 26),
                Text(L.t('stats.byIntent'), style: ChronoType.caption),
                const SizedBox(height: 12),
                if (intents.isEmpty)
                  Text(
                    L.t('stats.empty'),
                    style: ChronoType.label.copyWith(color: ChronoColors.textSecondary),
                  )
                else
                  for (final e in intents.take(5))
                    _IntentBar(
                      label: L.t('intent.${e.key.toLowerCase()}'),
                      seconds: e.value,
                      fraction: e.value / intents.first.value,
                      accent: accent,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.accent,
  });

  final String label;
  final String value;
  final String unit;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: ChronoColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ChronoColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ChronoType.caption.copyWith(fontSize: 9.5)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: ChronoType.readout.copyWith(fontSize: 30, fontWeight: FontWeight.w300),
            ),
          ),
          const SizedBox(height: 2),
          Text(unit, style: ChronoType.caption.copyWith(fontSize: 9.5, color: accent)),
        ],
      ),
    );
  }
}

Color _heatColor(int seconds, Color accent) {
  final minutes = seconds / 60;
  if (minutes <= 0) return ChronoColors.hairlineSoft;
  if (minutes < 25) return accent.withValues(alpha: 0.25);
  if (minutes < 60) return accent.withValues(alpha: 0.45);
  if (minutes < 120) return accent.withValues(alpha: 0.7);
  return accent;
}

class _FocusHeatmap extends StatelessWidget {
  const _FocusHeatmap({required this.daily, required this.accent, required this.weeks});

  final Map<String, int> daily;
  final Color accent;
  final int weeks;


  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 5.0;
        final cell = math.min(22.0, (constraints.maxWidth - gap * 6) / 7);
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final monday = DateTime(today.year, today.month, today.day - (today.weekday - 1));
        final start = DateTime(monday.year, monday.month, monday.day - 7 * (weeks - 1));

        Widget row(List<Widget> children) => Padding(
              padding: const EdgeInsets.only(bottom: gap),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    children[i],
                  ],
                ],
              ),
            );

        return Semantics(
          label: 'Focus heatmap for the last $weeks weeks',
          child: ExcludeSemantics(
            child: Column(
              children: [
                row([
                  for (final d in L.list('weekdaysShort'))
                    SizedBox(
                      width: cell,
                      child: Text(
                        d,
                        textAlign: TextAlign.center,
                        style: ChronoType.caption.copyWith(fontSize: 9, letterSpacing: ChronoType.track(0)),
                      ),
                    ),
                ]),
                for (var w = 0; w < weeks; w++)
                  row([
                    for (var d = 0; d < 7; d++)
                      _cellFor(
                        DateTime(start.year, start.month, start.day + w * 7 + d),
                        today,
                        cell,
                      ),
                  ]),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _cellFor(DateTime date, DateTime today, double size) {
    final future = date.isAfter(today);
    final isToday = date == today;
    final seconds = daily[StorageService.dayKey(date)] ?? 0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: future ? Colors.transparent : _heatColor(seconds, accent),
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(
          color: isToday
              ? ChronoColors.textSecondary
              : future
                  ? ChronoColors.hairlineSoft
                  : Colors.transparent,
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    const samples = [0, 10 * 60, 40 * 60, 90 * 60, 150 * 60];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(L.t('stats.less'), style: ChronoType.caption.copyWith(fontSize: 9)),
        const SizedBox(width: 8),
        for (final s in samples) ...[
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: _heatColor(s, accent),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 4),
        ],
        const SizedBox(width: 4),
        Text(L.t('stats.more'), style: ChronoType.caption.copyWith(fontSize: 9)),
      ],
    );
  }
}

class _IntentBar extends StatelessWidget {
  const _IntentBar({
    required this.label,
    required this.seconds,
    required this.fraction,
    required this.accent,
  });

  final String label;
  final int seconds;
  final double fraction;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final minutes = seconds ~/ 60;
    final readable = minutes >= 60
        ? '${minutes ~/ 60}h ${(minutes % 60).toString().padLeft(2, '0')}m'
        : '${minutes}m';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ChronoType.label),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Stack(
                children: [
                  Container(height: 6, color: ChronoColors.hairlineSoft),
                  FractionallySizedBox(
                    widthFactor: fraction.clamp(0.02, 1.0).toDouble(),
                    child: Container(height: 6, color: accent),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              readable,
              textAlign: TextAlign.end,
              style: ChronoType.label.copyWith(color: ChronoColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
