import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/bloc/company_choice_bloc.dart';
import 'package:pola_flutter/data/company_choice_repository.dart';
import 'package:pola_flutter/models/company_choice.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/ui/company_choice.dart';
import 'package:pola_flutter/ui/list_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('recent scans restore and update each company independently', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'company_choice.alfa': 'prefer'});
    final prefs = await SharedPreferences.getInstance();
    final repository = SharedPreferencesCompanyChoiceRepository(prefs);

    Widget scan(String product, List<String> companies) => ResultListItem(
      searchResult: SearchResult.fromJson({
        'name': product,
        'companies': [
          for (final name in companies) {'name': name},
        ],
      }),
    );

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => CompanyChoiceBloc(repository),
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const ChoiceSection('Alfa'),
                const ChoiceSection('Beta'),
                scan('Milk', ['Alfa', 'Beta']),
                scan('Cheese', ['Alfa']),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Finder badge(String company, CompanyChoice choice) =>
        find.byWidgetPredicate(
          (w) => w is ChoiceBadge && w.company == company && w.choice == choice,
        );
    final alfa = badge('Alfa', CompanyChoice.prefer);
    final beta = badge('Beta', CompanyChoice.avoid);
    expect(alfa, findsNWidgets(2));
    expect(beta, findsNothing);

    await tester.tap(find.byKey(const ValueKey(CompanyChoice.avoid)).last);
    await tester.pumpAndSettle();
    expect(alfa, findsNWidgets(2));
    expect(beta, findsOneWidget);

    await tester.tap(find.byKey(const ValueKey(CompanyChoice.prefer)).first);
    await tester.pumpAndSettle();
    expect(alfa, findsNothing);
    expect(beta, findsOneWidget);

    await tester.tap(find.text('Usuń oznaczenie'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceBadge), findsNothing);
  });
}
