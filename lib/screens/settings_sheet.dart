import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/account_service.dart';
import '../services/haptic_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../theme/chrono_theme.dart';
import '../widgets/account_section.dart';
import '../widgets/widget_settings.dart';

/// Settings: theme, language and haptics. Every choice applies instantly
/// and is saved on the device.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.storage,
    required this.accent,
    required this.onChanged,
  });

  final StorageService storage;
  final Color accent;

  /// Lets the home screen rebuild after a theme or language change.
  final VoidCallback onChanged;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  void _setTheme(ChronoTheme theme) {
    if (theme == ChronoColors.theme) return;
    ChronoColors.apply(theme);
    widget.storage.setLastTheme(theme.name);
    HapticService.tap();
    widget.onChanged();
    setState(() {});
  }

  void _setLanguage(AppLanguage lang) {
    if (lang == L.language) return;
    L.apply(lang);
    widget.storage.setLanguage(lang.name);
    HapticService.tap();
    widget.onChanged();
    setState(() {});
  }

  void _setHaptics(bool on) {
    HapticService.enabled = on;
    widget.storage.setHapticsEnabled(on);
    HapticService.tap();
    setState(() {});
  }

  void _setSounds(bool on) {
    SoundService.enabled = on;
    widget.storage.setSoundsEnabled(on);
    if (on) SoundService.play(Sfx.click);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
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
                Text(
                  L.t('settings.label'),
                  style: ChronoType.caption.copyWith(color: widget.accent),
                ),
                const SizedBox(height: 4),
                Text(
                  L.t('settings.title'),
                  style: ChronoType.label.copyWith(fontSize: 20, fontWeight: FontWeight.w300),
                ),

                // ---- Account ----------------------------------------------
                const SizedBox(height: 24),
                _SectionLabel(L.t('account.label')),
                const SizedBox(height: 10),
                AccountSection(account: AccountService.instance, accent: widget.accent),

                // ---- Calendar and home screen widgets ---------------------
                const SizedBox(height: 24),
                WidgetSettings(
                  storage: widget.storage,
                  accent: widget.accent,
                  onChanged: widget.onChanged,
                ),

                // ---- Theme ------------------------------------------------
                const SizedBox(height: 24),
                _SectionLabel(L.t('settings.theme')),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.9,
                  children: [
                    for (final t in ChronoTheme.values)
                      _ThemeCard(
                        theme: t,
                        selected: t == ChronoColors.theme,
                        accent: widget.accent,
                        onTap: () => _setTheme(t),
                      ),
                  ],
                ),

                // ---- Sounds -----------------------------------------------
                const SizedBox(height: 24),
                _SectionLabel(L.t('settings.sounds')),
                const SizedBox(height: 10),
                _Tile(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(L.t('settings.soundsDesc'), style: ChronoType.label),
                      ),
                      Switch.adaptive(
                        value: SoundService.enabled,
                        activeTrackColor: widget.accent,
                        onChanged: _setSounds,
                      ),
                    ],
                  ),
                ),

                // ---- Haptics ----------------------------------------------
                const SizedBox(height: 24),
                _SectionLabel(L.t('settings.haptics')),
                const SizedBox(height: 10),
                _Tile(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(L.t('settings.hapticsDesc'), style: ChronoType.label),
                      ),
                      Switch.adaptive(
                        value: HapticService.enabled,
                        activeTrackColor: widget.accent,
                        onChanged: _setHaptics,
                      ),
                    ],
                  ),
                ),

                // ---- Language ---------------------------------------------
                const SizedBox(height: 24),
                _SectionLabel(L.t('settings.language')),
                const SizedBox(height: 10),
                _Tile(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final lang in AppLanguage.values) ...[
                        if (lang != AppLanguage.values.first)
                          Divider(height: 1, thickness: 1, color: ChronoColors.hairlineSoft),
                        _LanguageRow(
                          language: lang,
                          selected: lang == L.language,
                          accent: widget.accent,
                          onTap: () => _setLanguage(lang),
                        ),
                      ],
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: ChronoType.caption);
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.child,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: ChronoColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ChronoColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.language,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${language.nativeName}, ${language.englishName}',
      child: InkWell(
        onTap: onTap,
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        language.nativeName,
                        // Each name renders in its own script direction.
                        textDirection: language.rtl ? TextDirection.rtl : TextDirection.ltr,
                        style: ChronoType.label.copyWith(
                          fontSize: 15,
                          color: selected ? accent : ChronoColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        language.englishName,
                        textDirection: TextDirection.ltr,
                        style: ChronoType.caption.copyWith(fontSize: 10, letterSpacing: ChronoType.track(0.6)),
                      ),
                    ],
                  ),
                ),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: selected ? 1 : 0,
                  child: Icon(Icons.check_rounded, color: accent, size: 20),
                ),
              ],
            ),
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
    final name = L.t('theme.${theme.name}');
    return Semantics(
      button: true,
      selected: selected,
      label: name,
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
                Container(
                  width: 40,
                  height: 40,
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
                        name,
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
                        L.t(p.isLight ? 'theme.light' : 'theme.dark'),
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 9,
                          letterSpacing: ChronoType.track(1.6),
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
