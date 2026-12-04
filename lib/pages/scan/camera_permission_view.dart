import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/theme/assets.gen.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';
import 'package:pola_flutter/theme/text_size.dart';

class CameraPermissionView extends StatefulWidget {
  const CameraPermissionView({super.key});

  @override
  State<CameraPermissionView> createState() => _CameraPermissionViewState();
}

class _CameraPermissionViewState extends State<CameraPermissionView> {
  static const _appSettings = OptionalMethodChannel(
    'pl.pola.flutter/app_settings',
  );

  bool _openingSettings = false;

  Future<void> _openSettings() async {
    if (_openingSettings) return;

    setState(() => _openingSettings = true);
    var opened = false;
    try {
      opened =
          await _appSettings.invokeMethod<bool>('openAppSettings') ?? false;
    } on PlatformException catch (error) {
      debugPrint('Could not open Pola settings: $error');
    }
    if (!mounted) return;

    setState(() => _openingSettings = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(Translations.of(context).scan.cameraSettingsError),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = Translations.of(context).scan;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
              child: Column(
                children: [
                  const Spacer(),
                  Assets.scan.cameraPermissionIllustration.svg(
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 32),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Assets.scan.cameraOff.svg(excludeFromSemantics: true),
                      Semantics(
                        header: true,
                        child: Text(
                          strings.cameraPermissionTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontFamily: FontFamily.lato,
                            fontSize: TextSize.pageTitle,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.cameraPermissionDescription,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontFamily: FontFamily.lato,
                      fontSize: TextSize.smallTitle,
                    ),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _openingSettings ? null : _openSettings,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.defaultRed,
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 20),
                        Expanded(
                          child: Text(
                            strings.cameraPermissionAction,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const Icon(Icons.arrow_forward, size: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
