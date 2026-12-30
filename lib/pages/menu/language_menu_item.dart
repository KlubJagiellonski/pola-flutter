import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/i18n/language_cubit.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';
import 'package:pola_flutter/theme/text_size.dart';

class LanguageMenuItem extends StatelessWidget {
  const LanguageMenuItem({super.key});

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<LanguageCubit>().state;
    final menu = context.t.menu;
    String label(AppLanguage language) => switch (language) {
      AppLanguage.system => menu.systemDefault,
      AppLanguage.polish => menu.polish,
      AppLanguage.english => menu.english,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: PopupMenuButton<AppLanguage>(
        tooltip: menu.language,
        color: AppColors.white,
        onSelected: (language) => _select(context, language),
        itemBuilder: (context) => [
          for (final language in AppLanguage.values)
            CheckedPopupMenuItem(
              value: language,
              checked: language == selected,
              child: Text(label(language)),
            ),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              const Icon(Icons.language, size: 20, color: AppColors.text),
              const SizedBox(width: 20),
              Expanded(
                flex: 2,
                child: Text(
                  menu.language,
                  style: const TextStyle(
                    fontFamily: FontFamily.lato,
                    fontSize: TextSize.mediumTitle,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: Text(
                  label(selected),
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontFamily: FontFamily.lato),
                ),
              ),
              const Icon(Icons.arrow_drop_down, color: AppColors.text),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _select(BuildContext context, AppLanguage language) async {
    try {
      await context.read<LanguageCubit>().select(language);
    } on Exception {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(context.t.menu.languageSaveError),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      );
    }
  }
}
