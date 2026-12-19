import 'package:flutter/widgets.dart';

import 'lang/ar.dart';
import 'lang/bn.dart';
import 'lang/ckb.dart';
import 'lang/de.dart';
import 'lang/en.dart';
import 'lang/es.dart';
import 'lang/fa.dart';
import 'lang/fr.dart';
import 'lang/hi.dart';
import 'lang/id.dart';
import 'lang/it.dart';
import 'lang/ja.dart';
import 'lang/kmr.dart';
import 'lang/ko.dart';
import 'lang/pt.dart';
import 'lang/ru.dart';
import 'lang/tr.dart';
import 'lang/ur.dart';
import 'lang/vi.dart';
import 'lang/zh.dart';

/// Languages the app ships with. [nativeName] is shown in the picker.
enum AppLanguage {
  en('English', 'English', false, enStrings),
  ckb('کوردی (سۆرانی)', 'Kurdish (Sorani)', true, ckbStrings),
  kmr('Kurdî (Kurmancî)', 'Kurdish (Kurmanji)', false, kmrStrings),
  ar('العربية', 'Arabic', true, arStrings),
  fa('فارسی', 'Persian', true, faStrings),
  tr('Türkçe', 'Turkish', false, trStrings),
  zh('中文（简体）', 'Chinese (Simplified)', false, zhStrings),
  hi('हिन्दी', 'Hindi', false, hiStrings),
  es('Español', 'Spanish', false, esStrings),
  fr('Français', 'French', false, frStrings),
  bn('বাংলা', 'Bengali', false, bnStrings),
  pt('Português', 'Portuguese', false, ptStrings),
  ru('Русский', 'Russian', false, ruStrings),
  ur('اردو', 'Urdu', true, urStrings),
  id('Bahasa Indonesia', 'Indonesian', false, idStrings),
  de('Deutsch', 'German', false, deStrings),
  ja('日本語', 'Japanese', false, jaStrings),
  ko('한국어', 'Korean', false, koStrings),
  vi('Tiếng Việt', 'Vietnamese', false, viStrings),
  it('Italiano', 'Italian', false, itStrings);

  const AppLanguage(this.nativeName, this.englishName, this.rtl, this.strings);

  final String nativeName;
  final String englishName;

  /// Right-to-left script (Arabic, Kurdish Sorani, Persian, Urdu).
  final bool rtl;
  final Map<String, String> strings;

  static AppLanguage fromCode(String? code) => AppLanguage.values.firstWhere(
        (l) => l.name == code,
        orElse: () => AppLanguage.en,
      );
}

/// Translation lookup. Missing keys fall back to English, so a partially
/// translated language never shows a blank label.
abstract final class L {
  static AppLanguage _lang = AppLanguage.en;

  /// Notifies the app shell when the language changes.
  static final ValueNotifier<AppLanguage> notifier = ValueNotifier(AppLanguage.en);

  static AppLanguage get language => _lang;

  static TextDirection get direction => _lang.rtl ? TextDirection.rtl : TextDirection.ltr;

  static void apply(AppLanguage lang) {
    _lang = lang;
    notifier.value = lang;
  }

  /// Translated string for [key], with `{name}` placeholders filled from [args].
  static String t(String key, [Map<String, Object> args = const {}]) {
    var s = _lang.strings[key] ?? enStrings[key] ?? key;
    args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    return s;
  }

  /// A comma-separated list entry (weekdays, months) split into items.
  static List<String> list(String key) => t(key).split(',');
}
