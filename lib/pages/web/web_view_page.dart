import 'dart:async';

import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/config/app_urls.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewPage extends StatefulWidget {
  const WebViewPage({
    super.key,
    required this.url,
    this.canGoBackNotifier,
    this.onExit,
    this.useArticleReader = false,
    this.onContentProcessTerminated,
  });

  final String url;
  final ValueNotifier<bool>? canGoBackNotifier;
  final VoidCallback? onExit;
  final bool useArticleReader;
  final VoidCallback? onContentProcessTerminated;

  @override
  WebViewPageState createState() => WebViewPageState();
}

class WebViewPageState extends State<WebViewPage> {
  static final _logger = Logger('WebViewPage');
  static final _polaHost = Uri.parse(AppUrls.polaBase).host;

  late final WebViewController controller;
  var _loadingInitialPage = true;

  var loadingPercentage = 0;
  ValueNotifier<bool>? _internalCanGoBackNotifier;

  ValueNotifier<bool> get _canGoBackNotifier =>
      widget.canGoBackNotifier ??
      (_internalCanGoBackNotifier ??= ValueNotifier<bool>(false));

  void popToRootPage() async {
    while (await controller.canGoBack()) {
      await controller.goBack();
    }
    _updateCanGoBack();
  }

  @override
  void initState() {
    super.initState();
    final initialUri = Uri.parse(widget.url);
    if (!_isPolaUri(initialUri) && widget.url != AppUrls.clubAbout) {
      throw ArgumentError('Untrusted initial WebView URL');
    }
    controller = WebViewController();
    unawaited(_load(initialUri));
  }

  Future<void> _load(Uri initialUri) async {
    await controller.setJavaScriptMode(
      widget.useArticleReader
          ? JavaScriptMode.disabled
          : JavaScriptMode.unrestricted,
    );
    if (!mounted) return;
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: _onNavigationRequest,
        onWebResourceError: (error) {
          if (mounted &&
              error.errorType ==
                  WebResourceErrorType.webContentProcessTerminated) {
            widget.onContentProcessTerminated?.call();
          }
        },
        onProgress: (int progress) {
          if (!mounted) return;
          setState(() {
            loadingPercentage = progress;
          });
        },
        onPageStarted: (String url) {
          if (!mounted) return;
          setState(() {
            loadingPercentage = 0;
          });
        },
        onPageFinished: (String url) {
          if (!mounted) return;
          if (widget.useArticleReader && _loadingInitialPage) {
            unawaited(_prepareArticle());
          }
          _loadingInitialPage = false;
          _updateCanGoBack();
          setState(() {
            loadingPercentage = 100;
          });
        },
        onUrlChange: (UrlChange urlChange) {
          _updateCanGoBack();
        },
      ),
    );
    if (!mounted) return;
    await controller.setBackgroundColor(AppColors.white);
    if (mounted) await controller.loadRequest(initialUri);
  }

  Future<void> _prepareArticle() async {
    try {
      await controller.runJavaScript('''
        (() => {
          const article = document.querySelector('#layout-container > main');
          if (!article?.querySelector('.article-cover')) return;
          document.querySelector('#layout-container > header')?.remove();
          article.style.paddingTop = '0';
          for (const image of article.querySelectorAll('img[data-main-image][data-src]')) {
            image.src = image.dataset.src;
            image.style.opacity = '1';
          }
        })();
      ''');
    } on PlatformException catch (error) {
      _logger.warning('Could not format the article: ${error.code}');
    }
  }

  static bool _isPolaUri(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host == _polaHost &&
      !uri.hasPort &&
      uri.userInfo.isEmpty;

  Future<NavigationDecision> _onNavigationRequest(
    NavigationRequest request,
  ) async {
    if (!request.isMainFrame) {
      return NavigationDecision.navigate;
    }

    final uri = Uri.tryParse(request.url);
    if (uri == null || uri.userInfo.isNotEmpty) {
      return NavigationDecision.prevent;
    }
    if (_isPolaUri(uri) ||
        (_loadingInitialPage &&
            widget.url == AppUrls.clubAbout &&
            request.url == widget.url)) {
      return NavigationDecision.navigate;
    }
    if (_loadingInitialPage) return NavigationDecision.prevent;

    final isWebLink =
        (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
    final isContactLink =
        (widget.url == AppUrls.friends || widget.url == AppUrls.team) &&
        (uri.scheme == 'mailto' || uri.scheme == 'tel') &&
        !uri.hasAuthority &&
        uri.path.isNotEmpty;
    if (!isWebLink && !isContactLink) return NavigationDecision.prevent;

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        _logger.warning('Could not open the link externally.');
      }
    } on PlatformException catch (exception) {
      _logger.warning('Could not open the link externally: ${exception.code}');
    }
    return NavigationDecision.prevent;
  }

  @override
  void dispose() {
    _internalCanGoBackNotifier?.dispose();
    super.dispose();
  }

  Future<void> _updateCanGoBack() async {
    final canGoBack = await controller.canGoBack();
    if (!mounted) {
      return;
    }
    if (_canGoBackNotifier.value != canGoBack) {
      _canGoBackNotifier.value = canGoBack;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = Visibility.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: _canGoBackNotifier,
      builder: (context, canGoBack, child) {
        return PopScope(
          canPop: !visible || (!canGoBack && widget.onExit == null),
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop || !visible) return;
            if (canGoBack) {
              await controller.goBack();
              if (mounted) _updateCanGoBack();
            } else {
              widget.onExit?.call();
            }
          },
          child: child!,
        );
      },
      child: Stack(
        children: [
          WebViewWidget(controller: controller),
          if (loadingPercentage < 100)
            LinearProgressIndicator(value: loadingPercentage / 100.0),
        ],
      ),
    );
  }
}
