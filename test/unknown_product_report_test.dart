import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/data/product_history_repository.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/pages/scan/scan_navigator.dart';
import 'package:pola_flutter/pages/scan/scan_vibration.dart';
import 'package:pola_flutter/ui/list_item.dart';

import 'analytics/mock_analytics_provider.dart';

const _ean = '5900311000360';
const _message = 'Każde skanowanie jest rejestrowane.';

void main() {
  testWidgets('a scan without a company displays a dash', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResultListItem(searchResult: _result(companies: [])),
        ),
      ),
    );
    expect(find.text('-'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets(
    'reports an unknown product using its ID and keeps the EAN visible',
    (tester) async {
      final api = await _openDetails(tester, _result());
      expect(find.text(_message), findsOneWidget);

      await tester.tap(find.text('Zgłoś produkt'));
      await tester.pumpAndSettle();
      expect(find.text('Podaj nazwę produktu i producenta'), findsOneWidget);
      expect(find.textContaining(_ean), findsOneWidget);

      await tester.enterText(find.byType(EditableText), '  Mleko, Mlekovita  ');
      await tester.pump();
      expect(find.textContaining(_ean), findsOneWidget);
      await tester.tap(find.text('Wyślij'));
      await tester.pumpAndSettle();
      expect(api.reports, [(42, 'Mleko, Mlekovita')]);
      expect(find.text('Dziękujemy!'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text(_message), findsOneWidget);
    },
  );

  testWidgets('an empty company list also allows reporting', (tester) async {
    await _openDetails(tester, _result(companies: []));
    expect(find.text('Zgłoś produkt'), findsOneWidget);
  });

  testWidgets('a missing product ID prevents an unlinked report', (
    tester,
  ) async {
    await _openDetails(tester, _result(productId: null));
    expect(find.text('Zgłoś produkt'), findsNothing);
    expect(find.text(_message), findsOneWidget);
  });

  testWidgets('a missing EAN does not open a product report', (tester) async {
    await _openDetails(tester, _result(code: null));
    expect(find.text('Zgłoś produkt'), findsNothing);
    expect(find.text(_message), findsOneWidget);
  });

  testWidgets('other informational cards do not prompt for a product', (
    tester,
  ) async {
    await _openDetails(tester, _result(buttonType: 'type_white'));
    expect(find.text('Zgłoś produkt'), findsNothing);
    expect(find.text(_message), findsOneWidget);
  });

  testWidgets('a known company still opens the correction form', (
    tester,
  ) async {
    await _openDetails(
      tester,
      _result(
        buttonType: 'type_white',
        companies: [
          {'name': 'Mlekovita'},
        ],
      ),
    );
    expect(find.text('Zgłoś produkt'), findsNothing);
    await tester.ensureVisible(find.text('Zgłoś'));
    await tester.tap(find.text('Zgłoś'));
    await tester.pumpAndSettle();
    expect(find.text('Zgłoś błąd'), findsOneWidget);
    expect(find.text('Zamieść tu dodatkowe informacje'), findsOneWidget);
  });
}

SearchResult _result({
  int? productId = 42,
  String? code = _ean,
  String buttonType = 'type_red',
  List<Map<String, dynamic>>? companies,
}) => SearchResult.fromJson({
  'code': code,
  'product_id': productId,
  'altText': _message,
  'companies': companies,
  'report': {
    'text': 'Bardzo prosimy o zgłoszenie nam tego produktu',
    'button_text': 'Zgłoś',
    'button_type': buttonType,
  },
});

Future<_ReportApi> _openDetails(
  WidgetTester tester,
  SearchResult result,
) async {
  final api = _ReportApi();
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PolaApi>.value(value: api),
        RepositoryProvider<PolaAnalytics>.value(
          value: PolaAnalytics(provider: MockAnalyticsProvider()),
        ),
        RepositoryProvider<ScanVibration>.value(value: ScanVibrationImpl()),
        RepositoryProvider<ProductHistoryRepository>.value(
          value: _UnusedHistory(),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          home: ScanNavigator(navigatorKey: navigatorKey, isActive: false),
        ),
      ),
    ),
  );
  navigatorKey.currentState!.pushNamed('/detail', arguments: result);
  await tester.pumpAndSettle();
  return api;
}

class _ReportApi extends Fake implements PolaApi {
  final reports = <(int?, String)>[];

  @override
  Future<bool> createReport({
    required String description,
    int? productId,
  }) async {
    reports.add((productId, description));
    return true;
  }
}

class _UnusedHistory extends Fake implements ProductHistoryRepository {}
