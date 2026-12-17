import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/bloc/company_choice_bloc.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/models/company_choice.dart';
import 'package:pola_flutter/theme/assets.gen.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';
import 'package:pola_flutter/theme/text_size.dart';

extension on CompanyChoice {
  String get label => switch (this) {
    CompanyChoice.prefer => t.companyChoice.prefer,
    CompanyChoice.avoid => t.companyChoice.avoid,
  };

  IconData get icon =>
      this == CompanyChoice.prefer ? Icons.star_rounded : Icons.block_rounded;

  Color get ink => this == CompanyChoice.prefer
      ? const Color(0xFF00664F)
      : const Color(0xFF66418B);

  Color get tint => this == CompanyChoice.prefer
      ? const Color(0xFFE0F4EC)
      : const Color(0xFFF0E8F9);
}

class ChoiceSection extends StatelessWidget {
  const ChoiceSection(this.companyName, {super.key});
  final String? companyName;

  @override
  Widget build(BuildContext context) {
    final name = companyName?.trim();
    if (name == null || name.isEmpty) return const SizedBox.shrink();
    final bloc = context.read<CompanyChoiceBloc?>();
    if (bloc == null) return const SizedBox.shrink();
    final key = companyKey(name);
    return BlocConsumer<CompanyChoiceBloc, CompanyChoiceState>(
      bloc: bloc,
      listenWhen: (_, state) => state.failedCompany == key,
      listener: (context, state) {
        if (ModalRoute.isCurrentOf(context) == false) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t.companyChoice.saveError)));
      },
      buildWhen: (previous, current) =>
          previous.choices[key] != current.choices[key],
      builder: (context, state) => _ChoiceControls(
        current: state.choices[key],
        select: (choice) => bloc.add(CompanyChoiceSelected(name, choice)),
      ),
    );
  }
}

class _ChoiceControls extends StatelessWidget {
  const _ChoiceControls({required this.current, required this.select});

  final CompanyChoice? current;
  final ValueChanged<CompanyChoice?> select;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1, thickness: 1, color: AppColors.divider),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Wrap(
            runAlignment: WrapAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                t.companyChoice.title,
                style: const TextStyle(
                  fontFamily: FontFamily.lato,
                  color: AppColors.text,
                  fontSize: TextSize.mediumTitle,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (current != null)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF595861),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(44, 44),
                  ),
                  onPressed: () => select(null),
                  child: Text(
                    t.companyChoice.remove,
                    style: const TextStyle(
                      fontSize: 13,
                      fontFamily: FontFamily.lato,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth < 270 ||
                MediaQuery.textScalerOf(context).scale(14) * 20 >
                    constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (final option in CompanyChoice.values)
                  SizedBox(
                    width: stacked
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 12) / 2,
                    child: Semantics(
                      selected: current == option,
                      child: OutlinedButton(
                        key: ValueKey(option),
                        onPressed: () => select(option),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          shape: const StadiumBorder(),
                          foregroundColor: current == option
                              ? Colors.white
                              : option.ink,
                          backgroundColor: current == option
                              ? option.ink
                              : Colors.white,
                          side: BorderSide(color: option.ink, width: 1.25),
                          animationDuration: const Duration(milliseconds: 170),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              option.icon,
                              size: 21,
                              color: current == option
                                  ? Colors.white
                                  : option.ink,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                option.label,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: FontFamily.lato,
                                ),
                              ),
                            ),
                            if (current == option) ...[
                              const SizedBox(width: 7),
                              const Icon(
                                Icons.check_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: Color(0xFF62616A),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                t.companyChoice.hint,
                style: const TextStyle(
                  fontFamily: FontFamily.lato,
                  fontSize: 13,
                  height: 1.4,
                  color: Color(0xFF595861),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Widget? companyChoiceBadges(BuildContext context, Iterable<String?> names) {
  final badges = <Widget>[];
  final companies = {
    for (final name in names.nonNulls)
      if (name.trim().isNotEmpty) companyKey(name): name,
  };
  for (final entry in companies.entries) {
    final choice = context.select(
      (CompanyChoiceBloc? bloc) => bloc?.state.choices[entry.key],
    );
    if (choice != null) {
      badges.add(
        ChoiceBadge(
          choice,
          company: entry.value,
          compact: companies.length > 1,
        ),
      );
    }
  }
  if (badges.isEmpty) return null;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [...badges, Assets.scan.showMore.svg()],
  );
}

class ChoiceBadge extends StatelessWidget {
  const ChoiceBadge(
    this.choice, {
    required this.company,
    required this.compact,
    super.key,
  });
  final CompanyChoice choice;
  final String company;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconOnly =
        compact ||
        MediaQuery.sizeOf(context).width < 355 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    final label = t.companyChoice.badge(company: company, choice: choice.label);
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          label: label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: choice.tint,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: 5,
                horizontal: iconOnly ? 5 : 9,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(choice.icon, size: 15, color: choice.ink),
                  if (!iconOnly) ...[
                    const SizedBox(width: 4),
                    Text(
                      choice.label,
                      style: TextStyle(
                        fontFamily: FontFamily.lato,
                        fontWeight: FontWeight.w700,
                        fontSize: TextSize.smallTitle,
                        color: choice.ink,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
