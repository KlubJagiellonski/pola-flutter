import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';

class ExpandableText extends StatefulWidget {
  final String text;
  const ExpandableText(this.text, {super.key});

  @override
  ExpandableTextState createState() => ExpandableTextState();
}

class ExpandableTextState extends State<ExpandableText> {
  bool isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final strings = context.t.companyScreen;
    final link = TextSpan(
      style: TextStyle(
        color: AppColors.inactive,
        fontSize: 11.0,
        fontWeight: FontWeight.w700,
        fontFamily: FontFamily.lato,
      ),
      text: isExpanded ? strings.seeLess : strings.seeMore,
      recognizer: TapGestureRecognizer()
        ..onTap = () {
          setState(() {
            isExpanded = !isExpanded;
          });
        },
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textSpan = TextSpan(
          text: widget.text,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 11.0,
            fontWeight: FontWeight.w400,
            fontFamily: FontFamily.lato,
          ),
        );

        final textPainter = TextPainter(
          text: textSpan,
          maxLines: isExpanded ? null : 3,
          ellipsis: '...',
          textDirection: TextDirection.ltr,
        );

        textPainter.layout(
          minWidth: constraints.minWidth,
          maxWidth: constraints.maxWidth,
        );

        final linkTextPainter = TextPainter(
          text: link,
          textDirection: TextDirection.ltr,
        );

        linkTextPainter.layout(
          minWidth: constraints.minWidth,
          maxWidth: constraints.maxWidth,
        );

        if (!isExpanded && textPainter.didExceedMaxLines) {
          final pos = textPainter.getPositionForOffset(
            Offset(
              textPainter.width - linkTextPainter.width,
              textPainter.height,
            ),
          );
          final end = textPainter.getOffsetBefore(pos.offset);
          final text = TextSpan(
            text: widget.text.substring(0, end),
            style: TextStyle(color: AppColors.text),
            children: [link],
          );

          return RichText(text: text);
        } else {
          return RichText(
            text: TextSpan(
              text: widget.text,
              style: TextStyle(color: AppColors.text),
              children: [if (isExpanded) link],
            ),
          );
        }
      },
    );
  }
}
