import 'package:pola_flutter/models/company_choice.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class CompanyChoiceRepository {
  Map<String, CompanyChoice> load();
  Future<bool> save(String company, CompanyChoice? choice);
}

class SharedPreferencesCompanyChoiceRepository
    implements CompanyChoiceRepository {
  static const _prefix = 'company_choice.';

  final SharedPreferences _prefs;

  SharedPreferencesCompanyChoiceRepository(this._prefs);

  static Future<SharedPreferencesCompanyChoiceRepository> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SharedPreferencesCompanyChoiceRepository(prefs);
  }

  @override
  Map<String, CompanyChoice> load() {
    final choices = <String, CompanyChoice>{};
    for (final key in _prefs.getKeys()) {
      if (!key.startsWith(_prefix)) continue;
      final company = key.substring(_prefix.length);
      if (company.isEmpty) continue;
      final value = _prefs.get(key);
      for (final choice in CompanyChoice.values) {
        if (value == choice.name) choices[company] = choice;
      }
    }
    return choices;
  }

  @override
  Future<bool> save(String company, CompanyChoice? choice) async {
    final key = '$_prefix$company';
    try {
      return choice == null
          ? await _prefs.remove(key)
          : await _prefs.setString(key, choice.name);
    } on Exception {
      return false;
    }
  }
}
