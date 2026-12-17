import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/preview/company_choice.dart';
import 'package:pola_flutter/preview/sample_scans.dart';
import 'package:pola_flutter/ui/list_item.dart';

void main() {
  testWidgets('a selection can be changed and removed with either action', (
    tester,
  ) async {
    final choice = ValueNotifier<CompanyChoice?>(null);
    addTearDown(choice.dispose);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ChoiceSection(choice))),
    );

    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.text('Usuń oznaczenie'), findsNothing);
    await tap('Preferuję');
    expect(choice.value, CompanyChoice.prefer);
    await tap('Unikam');
    expect(choice.value, CompanyChoice.avoid);
    await tap('Usuń oznaczenie');
    expect(choice.value, isNull);
    await tap('Preferuję');
    await tap('Preferuję');
    expect(choice.value, isNull);
  });

  testWidgets('narrow screen with large text keeps both actions visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 750);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final choice = ValueNotifier<CompanyChoice?>(CompanyChoice.prefer);
    addTearDown(choice.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Padding(
              padding: const EdgeInsets.all(17),
              child: ChoiceSection(choice),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Preferuję').hitTestable(), findsOneWidget);
    expect(find.text('Unikam').hitTestable(), findsOneWidget);
  });

  if (showCompanyPreview) {
    testWidgets(
      'another sample product from the same company shows the badge and original score',
      (tester) async {
        final first = sampleScans.results.last;
        final choice = sampleScans.choiceFor(first)!;
        choice.value = CompanyChoice.prefer;
        sampleScans.scanNext();
        final other = sampleScans.results.last;
        expect(other.code, isNot(first.code));
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: ResultListItem(searchResult: other)),
          ),
        );
        expect(find.text('Preferuję'), findsOneWidget);
        expect(find.text('100'), findsOneWidget);
        choice.value = null;
        await tester.pump();
        expect(find.byType(ChoiceBadge), findsNothing);
        expect(find.text('100'), findsOneWidget);
      },
    );
  }
}
