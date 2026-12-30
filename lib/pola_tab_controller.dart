import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/analytics/analytics_main_tab.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/config/app_urls.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/notifications/article_notifications.dart';
import 'package:pola_flutter/pages/scan/scan_navigator.dart';
import 'package:pola_flutter/pages/web/web_view_page.dart';
import 'package:pola_flutter/theme/assets.gen.dart';
import 'package:pola_flutter/ui/web_view_tab.dart';

class PolaTabController extends StatefulWidget {
  const PolaTabController({super.key, this.initialArticle});

  final Uri? initialArticle;

  @override
  State<PolaTabController> createState() => PolaTabControllerState();
}

class PolaTabControllerState extends State<PolaTabController> {
  int _selectedIndex = 0;
  Uri? _article;
  bool _checkedNotificationPermission = false;
  final _scanNavigatorKey = GlobalKey<NavigatorState>();
  final _newsWebViewPageKey = GlobalKey<WebViewPageState>();

  @override
  void initState() {
    super.initState();
    _article = widget.initialArticle;
    if (_article != null) _selectedIndex = 1;
  }

  void openArticle(Uri article) {
    if (_selectedIndex != 1) {
      context.read<PolaAnalytics>().mainTabChanged(AnalyticsMainTab.news);
    }
    setState(() {
      _selectedIndex = 1;
      _article = article;
    });
  }

  void _backToNews() => setState(() => _article = null);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        bottomNavigationBar: BottomNavigationBar(
          items: [
            BottomNavigationBarItem(
              icon: _selectedIndex == 0
                  ? Assets.tabs.searchBackground.svg()
                  : Assets.tabs.search.svg(),
              label: context.t.tabs.search,
            ),
            BottomNavigationBarItem(
              icon: _selectedIndex == 1
                  ? Assets.tabs.newsBackground.svg()
                  : Assets.tabs.news.svg(),
              label: context.t.tabs.news,
            ),
          ],
          onTap: _onItemTapped,
          currentIndex: _selectedIndex,
        ),
        body: IndexedStack(index: _selectedIndex, children: _tabs),
      ),
    );
  }

  List<Widget> get _tabs => [
    ScanNavigator(
      navigatorKey: _scanNavigatorKey,
      isActive: _selectedIndex == 0,
    ),
    WebViewTab(
      key: ObjectKey(_article),
      title: context.t.news.title,
      url: _article?.toString() ?? AppUrls.news,
      pageKey: _article == null ? _newsWebViewPageKey : null,
      onArticleExit: _article == null ? null : _backToNews,
    ),
  ];

  AnalyticsMainTab _getTabParameter(int index) {
    switch (index) {
      case 0:
        return AnalyticsMainTab.scanner;
      case 1:
        return AnalyticsMainTab.news;
      default:
        return AnalyticsMainTab.scanner;
    }
  }

  void _onItemTapped(int index) {
    if (index == 1 && !_checkedNotificationPermission) {
      _checkedNotificationPermission = true;
      unawaited(context.read<ArticleNotifications>().requestPermission?.call());
    }
    if (index == _selectedIndex) {
      switch (index) {
        case 0:
          final navigator = _scanNavigatorKey.currentState;
          if (navigator != null && navigator.canPop()) {
            navigator.popUntil((route) => route.isFirst);
          }
          break;

        case 1:
          if (_article != null) {
            _backToNews();
          } else {
            _newsWebViewPageKey.currentState?.popToRootPage();
          }
          break;
      }
    } else {
      context.read<PolaAnalytics>().mainTabChanged(_getTabParameter(index));
      setState(() {
        _selectedIndex = index;
      });
    }
  }
}
