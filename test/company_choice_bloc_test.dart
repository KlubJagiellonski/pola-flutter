import 'package:flutter_test/flutter_test.dart';
import 'package:pola_flutter/bloc/company_choice_bloc.dart';
import 'package:pola_flutter/data/company_choice_repository.dart';
import 'package:pola_flutter/models/company_choice.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  CompanyChoiceBloc createBloc(SharedPreferences prefs) {
    final bloc = CompanyChoiceBloc(
      SharedPreferencesCompanyChoiceRepository(prefs),
    );
    addTearDown(bloc.close);
    return bloc;
  }

  test('reads just the requested company, using its existing key', () {
    final prefs = _TestPreferences();
    final bloc = createBloc(prefs);

    expect(prefs.reads, isEmpty);
    expect(bloc.choiceFor('  Alfa   SA '), CompanyChoice.prefer);
    expect(prefs.reads, ['company_choice.alfa sa']);
    expect(bloc.choiceFor('Beta'), isNull);
  });

  test(
    'rapid taps toggle the same company in order and persist the result',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final bloc = createBloc(prefs);

      final updates = bloc.stream.take(3).toList();
      bloc
        ..add(const CompanyChoiceSelected('Alfa SA', CompanyChoice.prefer))
        ..add(const CompanyChoiceSelected('alfa  sa', CompanyChoice.prefer))
        ..add(const CompanyChoiceSelected('Beta', CompanyChoice.avoid));
      await updates;

      await prefs.reload();
      final restored = SharedPreferencesCompanyChoiceRepository(prefs);
      expect(restored.load('Alfa SA'), isNull);
      expect(restored.load('Beta'), CompanyChoice.avoid);
    },
  );

  test('a pending or failed first save leaves the company unmarked', () async {
    final repository = SharedPreferencesCompanyChoiceRepository(
      _TestPreferences(),
    );
    final saved = repository.save('Beta', CompanyChoice.avoid);
    expect(repository.load('Beta'), isNull);
    expect(await saved, isFalse);
    expect(repository.load('Beta'), isNull);
  });

  test('failed changes and clears preserve the choice until retry', () async {
    final prefs = _TestPreferences();
    final bloc = createBloc(prefs);

    Future<CompanyChoiceState> select(CompanyChoice? choice) {
      final update = bloc.stream.first;
      bloc.add(CompanyChoiceSelected('Alfa SA', choice));
      return update;
    }

    expect((await select(CompanyChoice.avoid)).saveFailed, isTrue);
    expect(bloc.choiceFor('Alfa SA'), CompanyChoice.prefer);
    expect((await select(null)).saveFailed, isTrue);
    expect(bloc.choiceFor('Alfa SA'), CompanyChoice.prefer);
    prefs.canSave = true;
    expect((await select(CompanyChoice.avoid)).saveFailed, isFalse);
    expect(bloc.choiceFor('Alfa SA'), CompanyChoice.avoid);
  });
}

class _TestPreferences extends Fake implements SharedPreferences {
  final reads = <String>[];
  final values = {'company_choice.alfa sa': 'prefer'};
  bool canSave = false;

  @override
  Object? get(String key) {
    reads.add(key);
    return values[key];
  }

  @override
  Future<bool> setString(String key, String value) async {
    values[key] = value;
    return canSave;
  }

  @override
  Future<bool> remove(String key) async {
    values.remove(key);
    throw Exception('Remove failed');
  }
}
