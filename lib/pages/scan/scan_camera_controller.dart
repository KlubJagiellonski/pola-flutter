import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pola_flutter/pages/scan/camera_permission_settings.dart';

class ScanCameraController with WidgetsBindingObserver {
  ScanCameraController()
    : _appInForeground = switch (WidgetsBinding.instance.lifecycleState) {
        AppLifecycleState.detached ||
        AppLifecycleState.hidden ||
        AppLifecycleState.paused => false,
        _ => true,
      } {
    WidgetsBinding.instance.addObserver(this);
    scanner.addListener(_updatePermissionState);
  }

  final scanner = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.normal,
    formats: [BarcodeFormat.ean13, BarcodeFormat.ean8],
  );

  final _permissionDenied = ValueNotifier(false);
  bool _appInForeground;
  bool _scanVisible = false;
  bool _updatingCamera = false;
  bool _disposed = false;

  ValueListenable<bool> get permissionDenied => _permissionDenied;
  bool get _shouldRun => _scanVisible && _appInForeground;
  bool get _shouldCheckAndroidPermission =>
      _permissionDenied.value &&
      defaultTargetPlatform == TargetPlatform.android;

  void setVisible(bool visible) {
    final wasRequested = _shouldRun;
    _scanVisible = visible;
    if (wasRequested != _shouldRun) unawaited(_updateCamera());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wasRequested = _shouldRun;
    _appInForeground = switch (state) {
      AppLifecycleState.resumed => true,
      AppLifecycleState.inactive => _appInForeground,
      AppLifecycleState.detached ||
      AppLifecycleState.hidden ||
      AppLifecycleState.paused => false,
    };
    final shouldRecheckPermission =
        state == AppLifecycleState.resumed &&
        _shouldRun &&
        _shouldCheckAndroidPermission;
    if (wasRequested != _shouldRun || shouldRecheckPermission) {
      unawaited(_updateCamera());
    }
  }

  Future<void> _updateCamera() async {
    if (_updatingCamera || _disposed) return;

    _updatingCamera = true;
    try {
      bool shouldRun;
      do {
        shouldRun = _shouldRun;
        if (shouldRun) {
          final canStart =
              !_shouldCheckAndroidPermission ||
              await CameraPermissionSettings.hasCameraPermission();
          if (canStart && !_disposed && _shouldRun) await scanner.start();
        } else {
          await scanner.stop();
        }
      } while (!_disposed && shouldRun != _shouldRun);
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'scanner'),
      );
    } finally {
      _updatingCamera = false;
    }
  }

  void _updatePermissionState() {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }

    final state = scanner.value;
    final error = state.error;
    if (state.isStarting || (error == null && !state.isRunning)) return;

    _permissionDenied.value =
        error?.errorCode == MobileScannerErrorCode.permissionDenied;
  }

  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    scanner.removeListener(_updatePermissionState);
    _permissionDenied.dispose();
    unawaited(scanner.dispose());
  }
}
