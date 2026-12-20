import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/l10n.dart';
import '../services/haptic_service.dart';
import '../services/storage_service.dart';
import '../services/widget_bridge.dart';
import '../theme/chrono_theme.dart';

/// Settings → Calendar (all platforms) and Home screen widgets (Android).
class WidgetSettings extends StatefulWidget {
  const WidgetSettings({
    super.key,
    required this.storage,
    required this.accent,
    required this.onChanged,
  });

  final StorageService storage;
  final Color accent;
  final VoidCallback onChanged;

  @override
  State<WidgetSettings> createState() => _WidgetSettingsState();
}

class _WidgetSettingsState extends State<WidgetSettings> {
  bool _hasPhoto = false;
  bool _picking = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    WidgetBridge.hasPhoto().then((v) {
      if (mounted) setState(() => _hasPhoto = v);
    });
  }

  Future<void> _setCalendar(String value) async {
    if (value == widget.storage.calendar) return;
    HapticService.tap();
    await widget.storage.setCalendar(value);
    await WidgetBridge.setPrefs(calendar: value);
    widget.onChanged();
    if (mounted) setState(() {});
  }

  Future<void> _setNumerals(String value) async {
    if (value == widget.storage.widgetNumerals) return;
    HapticService.tap();
    await widget.storage.setWidgetNumerals(value);
    await WidgetBridge.setPrefs(numerals: value);
    if (mounted) setState(() {});
  }

  Future<void> _choosePhoto() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (file != null) {
        final ok = await WidgetBridge.setPhoto(file.path);
        if (mounted) {
          setState(() {
            _hasPhoto = ok || _hasPhoto;
            _note = ok ? L.t('widgets.photoSet') : L.t('widgets.photoFailed');
          });
        }
      }
    } on Object catch (e) {
      debugPrint('Photo picker: $e');
      if (mounted) setState(() => _note = L.t('widgets.photoFailed'));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _removePhoto() async {
    HapticService.tap();
    await WidgetBridge.clearPhoto();
    if (mounted) {
      setState(() {
        _hasPhoto = false;
        _note = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final calendar = widget.storage.calendar;
    final numerals = widget.storage.widgetNumerals;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(L.t('cal.label'), style: ChronoType.caption),
        const SizedBox(height: 10),
        _Segmented(
          accent: widget.accent,
          options: [
            ('gregorian', L.t('cal.gregorian')),
            ('hijri', L.t('cal.hijri')),
          ],
          selected: calendar,
          onSelected: _setCalendar,
        ),
        if (WidgetBridge.supported) ...[
          const SizedBox(height: 24),
          Text(L.t('widgets.label'), style: ChronoType.caption),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ChronoColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ChronoColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  L.t('widgets.hint'),
                  style: ChronoType.label.copyWith(
                    color: ChronoColors.textSecondary,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Text(L.t('widgets.numerals'), style: ChronoType.label),
                const SizedBox(height: 8),
                _Segmented(
                  accent: widget.accent,
                  options: [
                    ('arabic', '${L.t('widgets.arabic')}  ١٢٣'),
                    ('latin', '${L.t('widgets.english')}  123'),
                  ],
                  selected: numerals,
                  onSelected: _setNumerals,
                ),
                const SizedBox(height: 16),
                Text(L.t('widgets.photo'), style: ChronoType.label),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _picking ? null : _choosePhoto,
                        icon: Icon(Icons.photo_outlined, size: 18, color: widget.accent),
                        label: Text(
                          _hasPhoto ? L.t('widgets.change') : L.t('widgets.choose'),
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: widget.accent,
                          side: BorderSide(color: widget.accent.withValues(alpha: 0.6)),
                          minimumSize: const Size.fromHeight(44),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    if (_hasPhoto) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _removePhoto,
                        style: TextButton.styleFrom(foregroundColor: ChronoColors.textSecondary),
                        child: Text(L.t('widgets.remove')),
                      ),
                    ],
                  ],
                ),
                if (_note != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _note!,
                    style: ChronoType.label.copyWith(fontSize: 12, color: ChronoColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Two-option switch in the instrument style.
class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.accent,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final Color accent;
  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (value, label) in options) ...[
          if (value != options.first.$1) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: value == selected,
              child: GestureDetector(
                onTap: () => onSelected(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == selected ? accent.withValues(alpha: 0.12) : ChronoColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: value == selected ? accent.withValues(alpha: 0.7) : ChronoColors.hairline,
                    ),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ChronoType.label.copyWith(
                      color: value == selected ? accent : ChronoColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
