import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UnitMode { automatic, metric, imperial }

enum UnitSystem { metric, imperial }

enum AppThemeMode { system, light, dark }

class AppPreferences extends ChangeNotifier {
  static const _localeKey = 'pinlog_locale_v3';
  static const _unitKey = 'pinlog_units_v3';
  static const _themeKey = 'pinlog_theme_v3';
  static const _channel = MethodChannel('app.pinlog/system');

  String? _localeTag;
  UnitMode _unitMode = UnitMode.automatic;
  AppThemeMode _themeMode = AppThemeMode.system;
  UnitSystem _systemUnits = UnitSystem.metric;

  String? get localeTag => _localeTag;
  UnitMode get unitMode => _unitMode;
  AppThemeMode get themeMode => _themeMode;
  UnitSystem get systemUnits => _systemUnits;
  UnitSystem get resolvedUnits => _unitMode == UnitMode.metric
      ? UnitSystem.metric
      : _unitMode == UnitMode.imperial
      ? UnitSystem.imperial
      : _systemUnits;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _localeTag = prefs.getString(_localeKey);
      _unitMode = UnitMode.values.firstWhere(
        (value) => value.name == prefs.getString(_unitKey),
        orElse: () => UnitMode.automatic,
      );
      _themeMode = AppThemeMode.values.firstWhere(
        (value) => value.name == prefs.getString(_themeKey),
        orElse: () => AppThemeMode.system,
      );
    } catch (error, stackTrace) {
      debugPrint('Preferences bootstrap fallback: $error');
      debugPrintStack(stackTrace: stackTrace);
      _localeTag = null;
      _unitMode = UnitMode.automatic;
      _themeMode = AppThemeMode.system;
    }
    await refreshSystemUnits();
  }

  Future<void> refreshSystemUnits() async {
    UnitSystem detected = _fallbackUnitSystem(
      PlatformDispatcher.instance.locale,
    );
    try {
      final value = await _channel.invokeMethod<String>('measurementSystem');
      if (value == 'imperial') detected = UnitSystem.imperial;
      if (value == 'metric') detected = UnitSystem.metric;
    } catch (_) {
      // The locale-based fallback is deterministic and offline.
    }
    if (_systemUnits != detected) {
      _systemUnits = detected;
      notifyListeners();
    }
  }

  Future<void> setLocaleTag(String? value) async {
    if (_localeTag == value) return;
    _localeTag = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_localeKey);
    } else {
      await prefs.setString(_localeKey, value);
    }
    notifyListeners();
  }

  Future<void> setUnitMode(UnitMode value) async {
    if (_unitMode == value) return;
    _unitMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_unitKey, value.name);
    notifyListeners();
  }

  Future<void> setThemeMode(AppThemeMode value) async {
    if (_themeMode == value) return;
    _themeMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, value.name);
    notifyListeners();
  }

  static UnitSystem _fallbackUnitSystem(Locale locale) {
    final region = (locale.countryCode ?? '').toUpperCase();
    return const {'US', 'LR', 'MM'}.contains(region)
        ? UnitSystem.imperial
        : UnitSystem.metric;
  }
}
