import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LanguageOption {
  const LanguageOption(this.tag, this.label);
  final String tag;
  final String label;
}

const supportedLanguages = <LanguageOption>[
  LanguageOption('en', 'English'),
  LanguageOption('es', 'Español'),
  LanguageOption('fr', 'Français'),
  LanguageOption('de', 'Deutsch'),
  LanguageOption('pt', 'Português'),
  LanguageOption('it', 'Italiano'),
  LanguageOption('nl', 'Nederlands'),
  LanguageOption('sv', 'Svenska'),
  LanguageOption('no', 'Norsk'),
  LanguageOption('da', 'Dansk'),
  LanguageOption('fi', 'Suomi'),
  LanguageOption('pl', 'Polski'),
  LanguageOption('cs', 'Čeština'),
  LanguageOption('ro', 'Română'),
  LanguageOption('hu', 'Magyar'),
  LanguageOption('el', 'Ελληνικά'),
  LanguageOption('hr', 'Hrvatski'),
  LanguageOption('bg', 'Български'),
  LanguageOption('ru', 'Русский'),
  LanguageOption('uk', 'Українська'),
  LanguageOption('tr', 'Türkçe'),
  LanguageOption('zh-Hans', '简体中文'),
  LanguageOption('zh-Hant', '繁體中文'),
  LanguageOption('ja', '日本語'),
  LanguageOption('ko', '한국어'),
  LanguageOption('hi', 'हिन्दी'),
  LanguageOption('bn', 'বাংলা'),
  LanguageOption('id', 'Bahasa Indonesia'),
  LanguageOption('ms', 'Bahasa Melayu'),
  LanguageOption('vi', 'Tiếng Việt'),
  LanguageOption('th', 'ไทย'),
  LanguageOption('fil', 'Filipino'),
  LanguageOption('ar', 'العربية'),
  LanguageOption('fa', 'فارسی'),
  LanguageOption('ur', 'اردو'),
  LanguageOption('az', 'Azərbaycan dili'),
  LanguageOption('uz', 'Oʻzbekcha'),
  LanguageOption('kk', 'Қазақша'),
  LanguageOption('ky', 'Кыргызча'),
  LanguageOption('tk', 'Türkmençe'),
  LanguageOption('ta', 'தமிழ்'),
  LanguageOption('te', 'తెలుగు'),
  LanguageOption('mr', 'मराठी'),
  LanguageOption('pa', 'ਪੰਜਾਬੀ'),
  LanguageOption('he', 'עברית'),
  LanguageOption('sr', 'Српски'),
  LanguageOption('sw', 'Kiswahili'),
  LanguageOption('gu', 'ગુજરાતી'),
  LanguageOption('kn', 'ಕನ್ನಡ'),
  LanguageOption('ml', 'മലയാളം'),
  LanguageOption('sk', 'Slovenčina'),
  LanguageOption('sl', 'Slovenščina'),
  LanguageOption('sq', 'Shqip'),
  LanguageOption('lt', 'Lietuvių'),
  LanguageOption('lv', 'Latviešu'),
];

const _rtlTags = {'ar', 'fa', 'ur', 'he'};

class AppTranslations {
  AppTranslations._(this._data);
  final Map<String, Map<String, String>> _data;

  static late AppTranslations instance;

  static Future<void> load() async {
    try {
      final raw = await rootBundle.loadString('assets/i18n/translations.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final data = <String, Map<String, String>>{};
      for (final entry in decoded.entries) {
        data[entry.key] = Map<String, String>.from(entry.value as Map);
      }
      instance = AppTranslations._(data);
    } catch (error, stackTrace) {
      debugPrint('Translation bootstrap fallback: $error');
      debugPrintStack(stackTrace: stackTrace);
      instance = AppTranslations._(<String, Map<String, String>>{
        'en': <String, String>{},
      });
    }
  }

  String text(String tag, String key, [Map<String, String> vars = const {}]) {
    var value = _data[tag]?[key] ?? _data['en']?[key] ?? key;
    for (final entry in vars.entries) {
      value = value.replaceAll('{${entry.key}}', entry.value);
    }
    return value;
  }
}

class L10nScope extends InheritedWidget {
  const L10nScope({super.key, required this.tag, required super.child});

  final String tag;

  static String tagOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<L10nScope>()?.tag ?? 'en';

  @override
  bool updateShouldNotify(L10nScope oldWidget) => oldWidget.tag != tag;
}

extension PinlogL10n on BuildContext {
  String tr(String key, [Map<String, String> vars = const {}]) =>
      AppTranslations.instance.text(L10nScope.tagOf(this), key, vars);
}

String resolveSupportedLocale(Locale locale) {
  var language = locale.languageCode.toLowerCase();
  if (language == 'nb' || language == 'nn') language = 'no';
  if (language == 'iw') language = 'he';
  if (language == 'in') language = 'id';

  if (language == 'zh') {
    final script = locale.scriptCode?.toLowerCase();
    if (script == 'hant') return 'zh-Hant';
    if (script == 'hans') return 'zh-Hans';
    final region = (locale.countryCode ?? '').toUpperCase();
    return const {'TW', 'HK', 'MO'}.contains(region) ? 'zh-Hant' : 'zh-Hans';
  }

  final tags = supportedLanguages.map((item) => item.tag).toSet();
  return tags.contains(language) ? language : 'en';
}

Locale localeForTag(String tag) {
  if (tag == 'zh-Hans')
    return const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');
  if (tag == 'zh-Hant')
    return const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
  return Locale(tag);
}

bool isRtlTag(String tag) => _rtlTags.contains(tag);

String languageLabel(String? tag, String systemLabel) {
  if (tag == null) return systemLabel;
  return supportedLanguages
      .firstWhere(
        (item) => item.tag == tag,
        orElse: () => supportedLanguages.first,
      )
      .label;
}
