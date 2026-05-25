import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Language Provider for managing app language state and persistence
class LanguageProvider extends ChangeNotifier {
  static final LanguageProvider _instance = LanguageProvider._internal();

  late SharedPreferences _prefs;
  Locale _locale = const Locale('en');
  bool _isInitialized = false;

  LanguageProvider._internal();

  factory LanguageProvider() => _instance;

  /// Initialize the language provider with saved preferences
  Future<void> initialize() async {
    if (_isInitialized) return;

    _prefs = await SharedPreferences.getInstance();
    final savedLanguage = _prefs.getString('selected_language') ?? 'en';
    _locale = Locale(savedLanguage);
    _isInitialized = true;
    notifyListeners();
  }

  /// Get current locale
  Locale get locale => _locale;

  /// Get current language code
  String get languageCode => _locale.languageCode;

  /// Check if current language is English
  bool get isEnglish => _locale.languageCode == 'en';

  /// Check if current language is Telugu
  bool get isTeluguSelected => _locale.languageCode == 'te';

  /// Set language to English
  Future<void> setEnglish() async {
    _locale = const Locale('en');
    await _prefs.setString('selected_language', 'en');
    notifyListeners();
  }

  /// Set language to Telugu
  Future<void> setTelugu() async {
    _locale = const Locale('te');
    await _prefs.setString('selected_language', 'te');
    notifyListeners();
  }

  /// Toggle between languages
  Future<void> toggleLanguage() async {
    if (isEnglish) {
      await setTelugu();
    } else {
      await setEnglish();
    }
  }
}
