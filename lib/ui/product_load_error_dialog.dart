import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/i18n/strings.g.dart';

Future<void> showProductLoadErrorDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final strings = context.t.scan;
      return AlertDialog(
        title: Text(strings.error),
        content: Text(strings.tryAgain),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.closeError),
          ),
        ],
      );
    },
  );
}
