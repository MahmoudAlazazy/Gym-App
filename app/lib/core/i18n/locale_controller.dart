import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's language, stored on the device the first time it is decided.
///
/// - A stored choice is read on every launch and always wins. Nothing resets it,
///   not a sign out, not an update.
/// - Only an explicit [set] moves it.
/// - With nothing stored yet the device locale decides once (Arabic if the
///   phone is Arabic, English otherwise) and that decision is written down, so
///   from then on it no longer depends on the device.
class LocaleController extends ChangeNotifier {
  LocaleController({SharedPreferences? preferences}) : _prefs = preferences;

  static const String storageKey = 'app_locale';
  static const Locale english = Locale('en');
  static const Locale arabic = Locale('ar');
  static const List<Locale> supported = [english, arabic];

  SharedPreferences? _prefs;
  Locale _locale = english;
  bool _loaded = false;

  Locale get locale => _locale;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final stored = _prefs!.getString(storageKey);
    if (stored != null && stored.isNotEmpty) {
      _locale = _fromCode(stored);
      _loaded = true;
      notifyListeners();
      return;
    }
    final device = PlatformDispatcher.instance.locale;
    _locale = device.languageCode == 'ar' ? arabic : english;
    await _prefs!.setString(storageKey, _locale.languageCode);
    _loaded = true;
    notifyListeners();
  }

  Future<void> set(Locale locale) async {
    final next = _fromCode(locale.languageCode);
    if (next == _locale) return;
    _locale = next;
    notifyListeners();
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(storageKey, next.languageCode);
  }

  static Locale _fromCode(String code) => code == 'ar' ? arabic : english;
}
