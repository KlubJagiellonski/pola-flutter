import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/data/api_response.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/data/product_history_repository.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/main.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/notifications/article_notifications.dart';
import 'package:pola_flutter/pages/detail/detail.dart';
import 'package:pola_flutter/pages/detail/product_link_cubit.dart';
import 'package:pola_flutter/pages/detail/product_link_state.dart';
import 'package:pola_flutter/pages/report/report_page.dart';
import 'package:pola_flutter/pages/scan/scan_vibration.dart';
import 'package:pola_flutter/pola_tab_controller.dart';

import 'analytics/mock_analytics_provider.dart';

void main() {
  const firstCode = '0001234567890';
  const secondCode = '01234567';

  testWidgets('a cold link opens once and warm links preserve navigation', (
    tester,
  ) async {
    final initialLink = Uri.parse('https://www.pola-app.pl/?ean=$firstCode');
    final links = StreamController<Uri>();
    addTearDown(links.close);
    final releaseResponse = Completer<void>();
    final api = _PolaApi(waitForResponse: releaseResponse.future);
    final analytics = MockAnalyticsProvider();
    await _launchWithLink(
      tester,
      initialLink,
      api,
      analytics,
      productLinks: links.stream,
    );

    expect(api.requestedCodes, [firstCode]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(PolaTabController, skipOffstage: false), findsNothing);

    links.add(initialLink);
    releaseResponse.complete();
    await tester.pumpAndSettle();

    DetailPage visibleDetail() => tester.widget(find.byType(DetailPage));

    expect(api.requestedCodes, [firstCode]);
    expect(visibleDetail().searchResult.code, firstCode);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byType(PolaTabController, skipOffstage: false), findsNothing);

    links
      ..add(Uri.parse('https://www.pola-app.pl/'))
      ..add(Uri.parse('https://www.pola-app.pl/?ref=share'))
      ..add(Uri.parse('https://example.org/?ean=$secondCode'))
      ..add(Uri.parse('https://www.pola-app.pl/m/search/?ean=$secondCode'));
    await tester.pumpAndSettle();
    expect(api.requestedCodes, [firstCode]);
    expect(visibleDetail().searchResult.code, firstCode);

    links.add(Uri.parse('http://www.pola-app.pl/?ean=$secondCode'));
    await tester.pumpAndSettle();
    expect(api.requestedCodes, [firstCode, secondCode]);
    expect(visibleDetail().searchResult.code, secondCode);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(visibleDetail().searchResult.code, firstCode);
    verifyZeroInteractions(analytics);

    final reportButton = find.text('Zgłoś problem z produktem');
    await tester.ensureVisible(reportButton);
    await tester.tap(reportButton);
    await tester.pumpAndSettle();
    final report = tester.widget<ReportPage>(find.byType(ReportPage));
    expect(report.arguments.productId, 42);
    expect(report.arguments.unknownProductCode, isNull);
  });

  testWidgets('a foreground article reaches a cold-start product page', (
    tester,
  ) async {
    final articles = StreamController<ArticleNotification>.broadcast();
    addTearDown(articles.close);
    await _launchWithLink(
      tester,
      Uri.parse('https://www.pola-app.pl/?ean=$firstCode'),
      _PolaApi(),
      MockAnalyticsProvider(),
      notifications: ArticleNotifications(foreground: articles.stream),
    );
    await tester.pumpAndSettle();

    articles.add((
      uri: Uri.parse('https://www.pola-app.pl/nowy-artykul'),
      title: 'Nowy artykuł',
    ));
    await tester.pumpAndSettle();

    expect(find.text('Nowy artykuł'), findsOneWidget);
    expect(find.text('Czytaj'), findsOneWidget);
    expect(find.byType(DetailPage), findsOneWidget);
    expect(find.byType(PolaTabController, skipOffstage: false), findsNothing);
  });

  testWidgets('a product link with duplicate EANs is invalid', (tester) async {
    final api = _PolaApi();
    await _launchWithLink(
      tester,
      Uri.parse('https://www.pola-app.pl/?ean=$firstCode&ean=$secondCode'),
      api,
      MockAnalyticsProvider(),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Ten link nie zawiera prawidłowego kodu produktu.'),
      findsOneWidget,
    );
    expect(api.requestedCodes, isEmpty);
    expect(find.byType(DetailPage), findsNothing);
  });

  testWidgets('a failed product lookup can be retried', (tester) async {
    final api = _PolaApi()..failNextRequest = true;
    await _launchWithLink(
      tester,
      Uri.parse('https://www.pola-app.pl/?ean=$firstCode'),
      api,
      MockAnalyticsProvider(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nie udało się otworzyć produktu.'), findsOneWidget);
    expect(api.requestedCodes, [firstCode]);

    await tester.tap(find.text('Spróbuj ponownie'));
    await tester.pumpAndSettle();
    expect(api.requestedCodes, [firstCode, firstCode]);
    expect(find.byType(DetailPage), findsOneWidget);
  });

  testWidgets('changing language keeps a failed product link open', (
    tester,
  ) async {
    final api = _PolaApi()..failNextRequest = true;
    await _launchWithLink(
      tester,
      Uri.parse('https://www.pola-app.pl/?ean=$firstCode'),
      api,
      MockAnalyticsProvider(),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
      const Locale('pl'),
    );
    expect(find.text('Produkt'), findsOneWidget);
    expect(find.text('Spróbuj ponownie'), findsOneWidget);

    addTearDown(() => LocaleSettings.setLocale(AppLocale.pl));
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
      const Locale('en'),
    );
    expect(find.text('Product'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(api.requestedCodes, [firstCode]);
  });

  test('a lookup may finish after the product link model closes', () async {
    final response = Completer<void>();
    final api = _PolaApi(waitForResponse: response.future);
    final cubit = ProductLinkCubit(api, firstCode);

    expect(api.requestedCodes, [firstCode]);
    await cubit.close();
    response.complete();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, const ProductLinkState.loading());
  });
}

Future<void> _launchWithLink(
  WidgetTester tester,
  Uri initialProductLink,
  _PolaApi api,
  MockAnalyticsProvider analytics, {
  Stream<Uri> productLinks = const Stream.empty(),
  ArticleNotifications notifications = const ArticleNotifications(),
}) => tester.pumpWidget(
  PolaApp(
    polaApi: api,
    analytics: PolaAnalytics(provider: analytics),
    scanVibration: ScanVibrationImpl(),
    productHistoryRepository: _UnusedProductHistoryRepository(),
    notifications: notifications,
    initialProductLink: initialProductLink,
    productLinks: productLinks,
  ),
);

class _PolaApi extends Fake implements PolaApi {
  _PolaApi({this.waitForResponse});

  final Future<void>? waitForResponse;
  final requestedCodes = <String>[];
  bool failNextRequest = false;

  @override
  Future<ApiResponse<SearchResult>> getCompany(String code) async {
    requestedCodes.add(code);
    await waitForResponse;
    if (failNextRequest) {
      failNextRequest = false;
      return ApiResponse.error('Unavailable');
    }
    return ApiResponse.completed(
      SearchResult.fromJson({
        'name': 'Produkt $code',
        'code': code,
        'product_id': 42,
        'companies': [
          {'name': 'Firma'},
        ],
        'report': {
          'text': 'Zauważono błąd?',
          'button_text': 'Zgłoś problem z produktem',
        },
      }),
    );
  }
}

class _UnusedProductHistoryRepository extends Fake
    implements ProductHistoryRepository {}
