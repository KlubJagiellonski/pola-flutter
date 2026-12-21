import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/theme/assets.gen.dart';

class ResetButton extends StatelessWidget {
  final VoidCallback onTap;

  const ResetButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(boxShadow: []),
        child: Assets.scan.historyButton.svg(),
      ),
    );
  }
}
