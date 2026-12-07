import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/data/product_history_repository.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/pages/scan/scan.dart';
import 'package:pola_flutter/pages/scan/scan_vibration.dart';

import 'analytics/mock_analytics_provider.dart';

void main() {
  testWidgets(
    'scanner recovers after granting camera permission in Settings',
    (tester) async {
      final isAndroid = defaultTargetPlatform == TargetPlatform.android;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final messenger = tester.binding.defaultBinaryMessenger;
      const scannerMethodChannel = MethodChannel(
        'dev.steenbakker.mobile_scanner/scanner/method',
      );
      const settingsChannel = MethodChannel('pl.pola.flutter/app_settings');
      const scannerEvents = MethodChannel(
        'dev.steenbakker.mobile_scanner/scanner/event',
      );
      const orientationEvents = MethodChannel(
        'dev.steenbakker.mobile_scanner/scanner/deviceOrientation',
      );
      final initialPermission = Completer<bool>();
      var cameraAuthorization = isAndroid
          ? MobileScannerAuthorizationState.denied
          : MobileScannerAuthorizationState.undetermined;
      var permissionRequests = 0;
      final settingsCalls = <String>[];
      final permissionChecks = <bool>[];

      messenger.setMockMethodCallHandler(scannerMethodChannel, (call) async {
        if (call.method == 'request') {
          permissionRequests += 1;
          return permissionRequests == 1 ? initialPermission.future : false;
        }
        return switch (call.method) {
          'state' => cameraAuthorization.rawValue,
          'start'
              when cameraAuthorization ==
                  MobileScannerAuthorizationState.authorized =>
            {
              'textureId': 1,
              'cameraDirection': CameraFacing.back.rawValue,
              'size': {'width': 300.0, 'height': 400.0},
              if (isAndroid) ...{
                'handlesCropAndRotation': true,
                'naturalDeviceOrientation': 'PORTRAIT_UP',
                'sensorOrientation': 90,
              },
            },
          'stop' || 'updateScanWindow' => null,
          _ => throw MissingPluginException(call.method),
        };
      });
      for (final channel in [scannerEvents, orientationEvents]) {
        messenger.setMockMethodCallHandler(channel, (_) async => null);
      }
      messenger.setMockMethodCallHandler(settingsChannel, (call) async {
        switch (call.method) {
          case 'openAppSettings':
            settingsCalls.add(call.method);
            return true;
          case 'hasCameraPermission':
            final granted =
                cameraAuthorization ==
                MobileScannerAuthorizationState.authorized;
            permissionChecks.add(granted);
            return granted;
          default:
            throw MissingPluginException(call.method);
        }
      });

      Future<void> changeLifecycleState(AppLifecycleState state) async {
        await messenger.handlePlatformMessage(
          SystemChannels.lifecycle.name,
          SystemChannels.lifecycle.codec.encodeMessage(state.toString()),
          null,
        );
      }

      final scanTabActive = ValueNotifier(false);
      addTearDown(scanTabActive.dispose);
      await changeLifecycleState(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<PolaApi>.value(value: _UnusedPolaApi()),
            RepositoryProvider<PolaAnalytics>.value(
              value: PolaAnalytics(provider: MockAnalyticsProvider()),
            ),
            RepositoryProvider<ScanVibration>.value(value: ScanVibrationImpl()),
            RepositoryProvider<ProductHistoryRepository>.value(
              value: _UnusedProductHistoryRepository(),
            ),
          ],
          child: TranslationProvider(
            child: MaterialApp(
              home: MainPage(
                routeObserver: RouteObserver<ModalRoute<dynamic>>(),
                scanTabActive: scanTabActive,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(permissionRequests, 0);

      scanTabActive.value = true;
      await tester.pump();
      expect(permissionRequests, 1);

      await changeLifecycleState(AppLifecycleState.inactive);
      cameraAuthorization = MobileScannerAuthorizationState.denied;
      initialPermission.complete(false);
      await tester.pump();
      await changeLifecycleState(AppLifecycleState.resumed);
      await tester.pump();
      expect(permissionRequests, 1);
      expect(permissionChecks, isAndroid ? [false] : isEmpty);

      final permissionTitle = find.text('Brak dostępu do aparatu');
      final grantAccess = find.text('Przyznaj dostęp');
      final searchLabel = find.text('Wyszukaj', skipOffstage: false);
      expect(find.text('Pola'), findsOneWidget);
      expect(permissionTitle, findsOneWidget);
      expect(grantAccess, findsOneWidget);
      expect(searchLabel, findsNothing);
      expect(find.byType(Texture), findsNothing);

      await messenger.handlePlatformMessage(
        orientationEvents.name,
        orientationEvents.codec.encodeSuccessEnvelope('LANDSCAPE_LEFT'),
        null,
      );
      await tester.pump();
      expect(permissionTitle, findsOneWidget);

      await tester.tap(grantAccess);
      await tester.pump();
      expect(settingsCalls, ['openAppSettings']);

      await changeLifecycleState(AppLifecycleState.paused);
      await changeLifecycleState(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      expect(permissionRequests, isAndroid ? 1 : 2);
      expect(permissionChecks, isAndroid ? [false, false] : isEmpty);
      expect(permissionTitle, findsOneWidget);
      expect(searchLabel, findsNothing);
      expect(find.byType(Texture), findsNothing);

      await tester.tap(grantAccess);
      await tester.pump();
      expect(settingsCalls, ['openAppSettings', 'openAppSettings']);

      await changeLifecycleState(
        isAndroid ? AppLifecycleState.inactive : AppLifecycleState.paused,
      );
      cameraAuthorization = MobileScannerAuthorizationState.authorized;
      await changeLifecycleState(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();

      expect(permissionRequests, isAndroid ? 1 : 2);
      expect(permissionChecks, isAndroid ? [false, false, true] : isEmpty);
      expect(permissionTitle, findsNothing);
      expect(grantAccess, findsNothing);
      expect(find.text('Skanowanie'), findsOneWidget);
      expect(searchLabel.hitTestable(), findsOneWidget);
      expect(find.byType(Texture), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}

class _UnusedPolaApi extends Fake implements PolaApi {}

class _UnusedProductHistoryRepository extends Fake
    implements ProductHistoryRepository {}
