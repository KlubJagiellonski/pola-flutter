import 'package:flutter/services.dart';

abstract final class CameraPermissionSettings {
  static const _channel = OptionalMethodChannel('pl.pola.flutter/app_settings');

  static Future<bool> openAppSettings() async =>
      await _channel.invokeMethod<bool>('openAppSettings') ?? false;

  static Future<bool> hasCameraPermission() async =>
      await _channel.invokeMethod<bool>('hasCameraPermission') ?? false;
}
