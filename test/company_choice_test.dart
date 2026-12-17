import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/data/company_preferences.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/pages/detail/detail.dart';
import 'package:pola_flutter/ui/company_choice.dart';
import 'package:pola_flutter/ui/list_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late CompanyPreferences choices;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget app(Widget child) => BlocProvider(
    create: (_) => choices = CompanyPreferences(prefs),
    child: TranslationProvider(
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );

  SearchResult scan(String code, String? company) => SearchResult.fromJson({
    'name': 'Product $code',
    'code': code,
    'companies': [
      {'name': company, 'plScore': 67},
    ],
  });

  testWidgets('a selection can be changed and removed with either action', (
    tester,
  ) async {
    await tester.pumpWidget(app(const ChoiceSection('Dairy')));

    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.text('Usuń oznaczenie'), findsNothing);
    await tap('Preferuję');
    expect(choices.choiceFor('Dairy'), CompanyChoice.prefer);
    await tap('Unikam');
    expect(choices.choiceFor('Dairy'), CompanyChoice.avoid);
    await tap('Usuń oznaczenie');
    expect(choices.choiceFor('Dairy'), isNull);
    await tap('Preferuję');
    await tap('Preferuję');
    expect(choices.choiceFor('Dairy'), isNull);
  });

  testWidgets('narrow screen with large text keeps both actions visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 750);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await prefs.setString('company_choice.dairy', 'prefer');
    await tester.pumpWidget(
      app(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Padding(
            padding: EdgeInsets.all(17),
            child: ChoiceSection('Dairy'),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Preferuję').hitTestable(), findsOneWidget);
    expect(find.text('Unikam').hitTestable(), findsOneWidget);
  });

  testWidgets('recent scans react across products without changing scores', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        Column(
          children: [
            const ChoiceSection('Dairy'),
            ResultListItem(searchResult: scan('1', 'Dairy')),
            ResultListItem(searchResult: scan('2', ' DAIRY ')),
            ResultListItem(searchResult: scan('3', 'Other')),
            ResultListItem(searchResult: const SearchResult.empty()),
          ],
        ),
      ),
    );
    expect(find.byType(ChoiceBadge), findsNothing);
    await tester.tap(find.text('Preferuję'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceBadge), findsNWidgets(2));
    expect(find.text('67'), findsNWidgets(3));
    await tester.tap(find.text('Unikam'));
    await tester.pumpAndSettle();
    expect(find.text('Unikam'), findsNWidgets(3));
    await tester.tap(find.text('Usuń oznaczenie'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceBadge), findsNothing);
    expect(find.text('67'), findsNWidgets(3));
  });

  testWidgets('a fresh scan after restart restores the company badge', (
    tester,
  ) async {
    final first = scan('5902078003905', 'Nałęczów Zdrój');
    await tester.pumpWidget(app(DetailPage(searchResult: first)));
    await tester.ensureVisible(find.text('Preferuję'));
    await tester.tap(find.text('Preferuję'));
    await tester.pumpAndSettle();
    expect(find.text('Usuń oznaczenie'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await prefs.reload();
    final second = scan('5902078000201', 'Nałęczów Zdrój');
    await tester.pumpWidget(app(ResultListItem(searchResult: second)));
    expect(find.text('Preferuję'), findsOneWidget);
    expect(find.text('67'), findsOneWidget);
  });

  testWidgets('no preference controls for missing or unnamed companies', (
    tester,
  ) async {
    for (final result in [
      const SearchResult.empty(),
      scan('1', null),
      scan('2', '  '),
    ]) {
      await tester.pumpWidget(app(DetailPage(searchResult: result)));
      expect(find.text('Mój wybór'), findsNothing);
    }
  });

  testWidgets('two companies on the same product have independent choices', (
    tester,
  ) async {
    final product = SearchResult.fromJson({
      'companies': [
        {'name': 'First', 'plScore': 80},
        {'name': 'Second', 'plScore': 45},
      ],
    });
    await tester.pumpWidget(app(DetailPage(searchResult: product)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preferuję').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Unikam').last);
    await tester.tap(find.text('Unikam').last);
    await tester.pumpAndSettle();
    expect(choices.choiceFor('First'), CompanyChoice.avoid);
    expect(choices.choiceFor('Second'), CompanyChoice.prefer);
    await tester.pumpWidget(app(ResultListItem(searchResult: product)));
    expect(find.byType(ChoiceBadge), findsNWidgets(2));
    expect(find.bySemanticsLabel(RegExp('First — Unikam')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Second — Preferuję')), findsOneWidget);
  });
}
