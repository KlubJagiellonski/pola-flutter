import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  system(null),
  polish(AppLocale.pl),
  english(AppLocale.en);

  const AppLanguage(this.locale);

  final AppLocale? locale;
}

class LanguageCubit extends Cubit<AppLanguage> {
  LanguageCubit._(this._preferences, super.initialState);

  static const _key = 'app_language';
  final SharedPreferences _preferences;
  bool _saving = false;

  static Future<LanguageCubit> create() async {
    final preferences = await SharedPreferences.getInstance();
    final code = preferences.get(_key);
    final language =
        AppLanguage.values
            .where((language) => language.locale?.languageCode == code)
            .firstOrNull ??
        AppLanguage.system;
    await _apply(language);
    return LanguageCubit._(preferences, language);
  }

  Future<void> select(AppLanguage language) async {
    if (_saving || language == state) return;

    _saving = true;
    try {
      final locale = language.locale;
      final saved = locale == null
          ? await _preferences.remove(_key)
          : await _preferences.setString(_key, locale.languageCode);
      if (!saved) throw Exception('Failed to save language preference');
      await _apply(language);
      emit(language);
    } finally {
      _saving = false;
    }
  }

  static Future<AppLocale> _apply(AppLanguage language) {
    final locale = language.locale;
    return locale == null
        ? LocaleSettings.useDeviceLocale()
        : LocaleSettings.setLocale(locale);
  }
}
