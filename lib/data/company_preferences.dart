import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CompanyChoice { prefer, avoid }

class CompanyPreferences extends Cubit<Map<String, CompanyChoice>> {
  CompanyPreferences(this._prefs) : super(_load(_prefs));

  static const _prefix = 'company_choice.';
  final SharedPreferences _prefs;
  Future<bool> _pending = Future.value(true);

  // Pola v4 supplies a company name but no company ID. Product IDs and
  // barcodes change between products from the same company.
  static String _normalize(String? name) =>
      (name ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  static Map<String, CompanyChoice> _load(SharedPreferences prefs) {
    final choices = <String, CompanyChoice>{};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_prefix)) continue;
      final company = key.substring(_prefix.length);
      final value = prefs.get(key);
      if (company.isEmpty) continue;
      for (final choice in CompanyChoice.values) {
        if (value == choice.name) choices[company] = choice;
      }
    }
    return Map.unmodifiable(choices);
  }

  CompanyChoice? choiceFor(String? companyName) =>
      state[_normalize(companyName)];

  Future<bool> toggle(String companyName, CompanyChoice? choice) {
    final company = _normalize(companyName);
    if (company.isEmpty || isClosed) return Future.value(false);

    // Resolve each tap against the previous completed write, including
    // double taps that arrive before the first platform call returns.
    return _pending = _pending.then((_) async {
      final next = state[company] == choice ? null : choice;
      final key = '$_prefix$company';
      try {
        final saved = next == null
            ? await _prefs.remove(key)
            : await _prefs.setString(key, next.name);
        if (!saved) return false;
      } on Exception {
        return false;
      }

      final updated = Map.of(state);
      if (next == null) {
        updated.remove(company);
      } else {
        updated[company] = next;
      }
      emit(Map.unmodifiable(updated));
      return true;
    });
  }

  @override
  Future<void> close() async {
    await _pending;
    return super.close();
  }
}
