import 'package:pola_flutter/models/company_choice.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class CompanyChoiceRepository {
  CompanyChoice? load(String company);
  Future<bool> save(String company, CompanyChoice? choice);
}

class SharedPreferencesCompanyChoiceRepository
    implements CompanyChoiceRepository {
  final SharedPreferences _prefs;
  final _unconfirmed = <String, CompanyChoice?>{};

  SharedPreferencesCompanyChoiceRepository(this._prefs);

  static Future<SharedPreferencesCompanyChoiceRepository> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SharedPreferencesCompanyChoiceRepository(prefs);
  }

  String _key(String company) => 'company_choice.${companyKey(company)}';

  @override
  CompanyChoice? load(String company) => _read(_key(company));

  CompanyChoice? _read(String key) {
    if (_unconfirmed.containsKey(key)) return _unconfirmed[key];
    final value = _prefs.get(key);
    for (final choice in CompanyChoice.values) {
      if (value == choice.name) return choice;
    }
    return null;
  }

  @override
  Future<bool> save(String company, CompanyChoice? choice) async {
    final key = _key(company);
    _unconfirmed[key] = _read(key);
    try {
      final saved = choice == null
          ? await _prefs.remove(key)
          : await _prefs.setString(key, choice.name);
      if (saved) _unconfirmed.remove(key);
      return saved;
    } on Exception {
      return false;
    }
  }
}
