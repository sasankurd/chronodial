import 'package:flutter/material.dart';

import '../theme/chrono_theme.dart';

/// Bottom sheet for choosing the app theme. Applies the choice instantly.
class ThemeSheet extends StatefulWidget {
  const ThemeSheet({super.key, required this.accent, required this.onSelected});

  final Color accent;
  final ValueChanged<ChronoTheme> onSelected;

  @override
  State<ThemeSheet> createState() => _ThemeSheetState();
}

class _ThemeSheetState extends State<ThemeSheet> {
  void _select(ChronoTheme theme) {
    widget.onSelected(theme);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final current = ChronoColors.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ChronoColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: ChronoColors.hairline),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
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
              Text('THEME', style: ChronoType.caption.copyWith(color: widget.accent)),
              const SizedBox(height: 4),
              Text(
                'Choose your finish.',
                style: ChronoType.label.copyWith(fontSize: 20, fontWeight: FontWeight.w300),
              ),
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  for (final t in ChronoTheme.values)
                    _ThemeCard(
                      theme: t,
                      selected: t == current,
                      accent: widget.accent,
                      onTap: () => _select(t),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.theme,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final ChronoTheme theme;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = theme.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '${p.name} theme',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? accent : p.hairline,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: ExcludeSemantics(
            child: Row(
              children: [
                // Miniature dial in this theme's finish.
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.4),
                      colors: p.face,
                    ),
                    border: Border.all(color: p.rimLight, width: 1.5),
                  ),
                  child: Center(
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.isLight ? 'LIGHT' : 'DARK',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 9,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
