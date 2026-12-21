import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/theme/assets.gen.dart';
import 'package:pola_flutter/i18n/strings.g.dart';

class TorchButton extends StatelessWidget {
  final bool isTorchOn;
  final VoidCallback onTap;

  const TorchButton({super.key, required this.isTorchOn, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: t.accessibility.flash,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(boxShadow: []),
          child: isTorchOn
              ? Assets.scan.flashlightOn.svg()
              : Assets.scan.flashlightOff.svg(),
        ),
      ),
    );
  }
}
