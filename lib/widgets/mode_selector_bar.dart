import 'package:flutter/material.dart';

import '../models/timer_mode.dart';
import '../theme/chrono_theme.dart';

/// Minimal bottom bezel switcher. A glowing indicator slides between the six
/// modes and takes on the active accent colour.
class ModeSelectorBar extends StatelessWidget {
  const ModeSelectorBar({
    super.key,
    required this.selected,
    required this.accent,
    required this.onSelected,
  });

  final TimerMode selected;
  final Color accent;
  final ValueChanged<TimerMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final modes = TimerMode.values;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 50,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: ChronoColors.surface,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: ChronoColors.hairline),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final segment = constraints.maxWidth / modes.length;
            final index = modes.indexOf(selected);
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  left: index * segment,
                  top: 0,
                  bottom: 0,
                  width: segment,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(21),
                      border: Border.all(color: accent.withValues(alpha: 0.55)),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.18),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final mode in modes)
                      Expanded(
                        child: _Segment(
                          mode: mode,
                          selected: mode == selected,
                          accent: accent,
                          onTap: () => onSelected(mode),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.mode,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final TimerMode mode;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cfg = mode.config;
    return Semantics(
      button: true,
      selected: selected,
      label: cfg.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: ChronoType.caption.copyWith(
              fontSize: 9.5,
              letterSpacing: 1.4,
              color: selected ? accent : ChronoColors.textSecondary,
            ),
            child: ExcludeSemantics(child: Text(cfg.shortLabel, maxLines: 1)),
          ),
        ),
      ),
    );
  }
}
