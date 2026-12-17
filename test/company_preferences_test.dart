import 'package:flutter_test/flutter_test.dart';
import 'package:pola_flutter/data/company_preferences.dart';
import 'package:pola_flutter/data/product_history_repository.dart';
import 'package:pola_flutter/models/product_search_response.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  CompanyPreferences openPreferences() {
    final preferences = CompanyPreferences(prefs);
    addTearDown(preferences.close);
    return preferences;
  }

  test('restores choices by normalized company name after a reload', () async {
    final choices = openPreferences();
    await choices.toggle('  ŁÓDŹ\t  S.A. ', CompanyChoice.prefer);
    await choices.toggle('Lodz S.A.', CompanyChoice.avoid);

    await prefs.reload();
    final restored = openPreferences();
    expect(restored.choiceFor('Łódź S.A.'), CompanyChoice.prefer);
    expect(restored.choiceFor('LODZ S.A.'), CompanyChoice.avoid);
    expect(restored.choiceFor('Łódź SA'), isNull);
  });

  test('overlapping choices are applied in tap order per company', () async {
    final choices = openPreferences();
    await Future.wait([
      choices.toggle('Dairy', CompanyChoice.prefer),
      choices.toggle('Bakery', CompanyChoice.avoid),
      choices.toggle('dairy', CompanyChoice.avoid),
      choices.toggle('Bakery', CompanyChoice.avoid),
    ]);

    expect(choices.choiceFor('Dairy'), CompanyChoice.avoid);
    expect(choices.choiceFor('Bakery'), isNull);
    await prefs.reload();
    expect(openPreferences().state, choices.state);
  });

  test('tapping again or clearing removes the stored choice', () async {
    final choices = openPreferences();
    for (final action in [CompanyChoice.prefer, null]) {
      await choices.toggle('Dairy', CompanyChoice.prefer);
      expect(prefs.getString('company_choice.dairy'), 'prefer');
      await choices.toggle('Dairy', action);
      expect(choices.choiceFor('Dairy'), isNull);
      await prefs.reload();
      expect(prefs.containsKey('company_choice.dairy'), isFalse);
    }
  });

  test('unnamed companies cannot acquire a preference', () async {
    final choices = openPreferences();
    await choices.toggle('  \t ', CompanyChoice.avoid);
    expect(choices.choiceFor(null), isNull);
    expect(choices.choiceFor(''), isNull);
    expect(choices.state, isEmpty);
    expect(prefs.getKeys(), isEmpty);
  });

  test('invalid stored values leave valid companies intact', () async {
    await prefs.setInt('company_choice.dairy', 3);
    await prefs.setString('company_choice.bakery', 'unknown');
    await prefs.setString('company_choice.orchard', 'avoid');
    final choices = openPreferences();

    expect(choices.choiceFor('Dairy'), isNull);
    expect(choices.choiceFor('Bakery'), isNull);
    expect(choices.choiceFor('Orchard'), CompanyChoice.avoid);
    await choices.toggle('Dairy', CompanyChoice.prefer);
    await prefs.reload();
    expect(openPreferences().choiceFor('Dairy'), CompanyChoice.prefer);
  });

  test('clearing product history preserves company preferences', () async {
    final history = SharedPreferencesProductHistoryRepository(prefs);
    addTearDown(history.dispose);
    const product = ProductSearchItem(name: 'Milk', code: '5901234567890');
    await history.addProduct(product);
    await openPreferences().toggle('Dairy', CompanyChoice.avoid);
    expect(await history.loadHistory(), [product]);

    await history.clearHistory();
    await prefs.reload();
    expect(openPreferences().choiceFor('Dairy'), CompanyChoice.avoid);
  });
}
