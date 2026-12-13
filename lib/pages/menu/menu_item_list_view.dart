import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/analytics/analytics_about_row.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/config/app_urls.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/theme/assets.gen.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';
import 'package:pola_flutter/theme/text_size.dart';
import 'package:pola_flutter/ui/web_view_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

class MenuItemListView extends StatelessWidget {
  final PolaAnalytics analytics;

  const MenuItemListView({super.key, required this.analytics});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _webViewItem(
          context: context,
          title: (t) => t.menu.aboutPola,
          icon: Assets.menuPage.info.svg(),
          analyticsRow: AnalyticsAboutRow.aboutPola,
          url: AppUrls.aboutPola,
        ),
        _webViewItem(
          context: context,
          title: (t) => t.menu.aboutClub,
          icon: Assets.menuPage.info.svg(),
          analyticsRow: AnalyticsAboutRow.aboutKJ,
          url: AppUrls.clubAbout,
        ),
        _webViewItem(
          context: context,
          title: (t) => t.menu.instruction,
          icon: Assets.menuPage.thumbs.svg(),
          analyticsRow: AnalyticsAboutRow.instructionSet,
          url: AppUrls.method,
        ),
        _webViewItem(
          context: context,
          title: (t) => t.menu.partners,
          icon: Assets.menuPage.handshake.svg(),
          analyticsRow: AnalyticsAboutRow.partners,
          url: AppUrls.partners,
        ),
        _webViewItem(
          context: context,
          title: (t) => t.menu.polasFriends,
          icon: Assets.menuPage.diversity.svg(),
          analyticsRow: AnalyticsAboutRow.polasFriends,
          url: AppUrls.friends,
        ),
        _externalUrlItem(
          text: context.t.menu.rateUS,
          icon: Assets.menuPage.star.svg(),
          analyticsRow: AnalyticsAboutRow.rateUs,
          url: Platform.isIOS ? AppUrls.appStore : AppUrls.playStore,
        ),
        _webViewItem(
          context: context,
          title: (t) => t.menu.team,
          icon: Assets.menuPage.groups.svg(),
          analyticsRow: AnalyticsAboutRow.team,
          url: AppUrls.team,
        ),
        _externalUrlItem(
          text: 'GitHub',
          icon: Assets.menuPage.github.svg(),
          analyticsRow: AnalyticsAboutRow.github,
          url: AppUrls.github,
        ),
      ],
    );
  }

  Widget _webViewItem({
    required BuildContext context,
    required String Function(Translations) title,
    required Widget icon,
    required AnalyticsAboutRow analyticsRow,
    required String url,
  }) {
    return _MenuBottomItem(
      text: title(context.t),
      icon: icon,
      onClick: () {
        analytics.aboutOpened(analyticsRow);
        showWebViewDialog(context: context, url: url, title: title);
      },
    );
  }

  Widget _externalUrlItem({
    required String text,
    required Widget icon,
    required AnalyticsAboutRow analyticsRow,
    required String url,
  }) {
    return _MenuBottomItem(
      text: text,
      icon: icon,
      onClick: () {
        analytics.aboutOpened(analyticsRow);
        _launchURL(url);
      },
    );
  }

  void _launchURL(String url) async {
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
}

class _MenuBottomItem extends StatelessWidget {
  final String text;
  final Widget icon;
  final VoidCallback onClick;

  const _MenuBottomItem({
    required this.text,
    required this.icon,
    required this.onClick,
  });

  final textStyle = const TextStyle(
    fontWeight: FontWeight.w500,
    fontSize: TextSize.mediumTitle,
    fontFamily: FontFamily.lato,
  );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClick,
      child: Column(
        children: [
          const SizedBox(height: 16),
          Row(
            children: [
              const SizedBox(width: 32),
              icon,
              const SizedBox(width: 20.0),
              Expanded(child: Text(text, style: textStyle)),
              const SizedBox(width: 32),
            ],
          ),
        ],
      ),
    );
  }
}
