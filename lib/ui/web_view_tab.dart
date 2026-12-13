import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/pages/web/web_view_page.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';
import 'package:url_launcher/url_launcher.dart';

enum _ArticleLoad { initial, retry, failed }

class WebViewTab extends StatefulWidget {
  final String title;
  final String url;
  final VoidCallback? onArticleExit;

  /// Optional key to access the [WebViewPageState] from outside, for example to call [WebViewPageState.popToRootPage].
  final GlobalKey<WebViewPageState>? pageKey;

  const WebViewTab({
    super.key,
    required this.title,
    required this.url,
    this.pageKey,
    this.onArticleExit,
  });

  @override
  State<WebViewTab> createState() => _WebViewTabState();
}

class _WebViewTabState extends State<WebViewTab> {
  _ArticleLoad _load = _ArticleLoad.initial;
  late final ValueNotifier<bool> canGoBackNotifier;

  @override
  void initState() {
    super.initState();
    canGoBackNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    canGoBackNotifier.dispose();
    super.dispose();
  }

  void _recoverArticle(_ArticleLoad source) {
    if (!mounted || source != _load) return;
    canGoBackNotifier.value = false;
    setState(() {
      _load = source == _ArticleLoad.initial
          ? _ArticleLoad.retry
          : _ArticleLoad.failed;
    });
  }

  Future<void> _openInBrowser() async {
    bool opened;
    try {
      opened = await launchUrl(
        Uri.parse(widget.url),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      opened = false;
    }
    if (mounted && !opened) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t.news.openError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final load = _load;
    final useArticleReader =
        widget.onArticleExit != null &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS;
    final visible = Visibility.of(context);
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ValueListenableBuilder<bool>(
          valueListenable: canGoBackNotifier,
          builder: (context, canGoBack, _) {
            return AppBar(
              automaticallyImplyLeading: false,
              leading:
                  (canGoBack ||
                      widget.onArticleExit != null ||
                      Navigator.of(context).canPop())
                  ? BackButton()
                  : null,
              actions: [
                if (useArticleReader && load != _ArticleLoad.failed)
                  IconButton(
                    tooltip: context.t.news.openInBrowser,
                    onPressed: _openInBrowser,
                    icon: const Icon(Icons.open_in_new),
                  ),
              ],
              title: Text(
                widget.title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontFamily: FontFamily.lato,
                  color: AppColors.text,
                ),
              ),
            );
          },
        ),
      ),
      body: load == _ArticleLoad.failed
          ? PopScope(
              canPop: !visible,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop && visible) widget.onArticleExit?.call();
              },
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(context.t.news.openError),
                    TextButton(
                      onPressed: _openInBrowser,
                      child: Text(context.t.news.openInBrowser),
                    ),
                  ],
                ),
              ),
            )
          : Center(
              child: WebViewPage(
                key: widget.pageKey ?? ValueKey(load),
                url: widget.url,
                canGoBackNotifier: canGoBackNotifier,
                onExit: widget.onArticleExit,
                useArticleReader: useArticleReader,
                onContentProcessTerminated: useArticleReader
                    ? () => _recoverArticle(load)
                    : null,
              ),
            ),
    );
  }
}
