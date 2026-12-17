import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/theme/assets.gen.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';
import 'package:pola_flutter/theme/text_size.dart';

enum CompanyChoice {
  prefer('Preferuję', Icons.star_rounded, Color(0xFF00664F), Color(0xFFE0F4EC)),
  avoid('Unikam', Icons.block_rounded, Color(0xFF66418B), Color(0xFFF0E8F9));

  const CompanyChoice(this.label, this.icon, this.ink, this.tint);
  final String label;
  final IconData icon;
  final Color ink;
  final Color tint;
}

class ChoiceSection extends StatelessWidget {
  const ChoiceSection(this.choice, {super.key});
  final ValueNotifier<CompanyChoice?> choice;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: choice,
    builder: (context, current, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1, thickness: 1, color: AppColors.divider),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const _ChoiceHeading(),
            if (current != null)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF595861),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () => choice.value = null,
                child: const Text(
                  'Usuń oznaczenie',
                  style: TextStyle(
                    fontSize: 13,
                    fontFamily: FontFamily.lato,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
          ],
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
                        onPressed: () =>
                            choice.value = current == option ? null : option,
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
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: Color(0xFF62616A),
              ),
            ),
            SizedBox(width: 7),
            Expanded(
              child: Text(
                'Oznaczenie dotyczy wszystkich produktów tej firmy. Widzisz je tylko Ty.',
                style: TextStyle(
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
    ),
  );
}

class _ChoiceHeading extends StatelessWidget {
  const _ChoiceHeading();
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Mój wybór',
          style: TextStyle(
            fontFamily: FontFamily.lato,
            color: AppColors.text,
            fontSize: TextSize.mediumTitle,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class ChoiceBadge extends StatelessWidget {
  const ChoiceBadge(this.choice, {super.key});
  final CompanyChoice choice;

  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.sizeOf(context).width < 355 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: choice.label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: choice.tint,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: 5,
                horizontal: compact ? 5 : 9,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(choice.icon, size: 15, color: choice.ink),
                  if (!compact) ...[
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
        const SizedBox(width: 4),
        Assets.scan.showMore.svg(),
      ],
    );
  }
}
