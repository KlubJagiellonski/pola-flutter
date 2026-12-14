import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/config/app_urls.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewPage extends StatefulWidget {
  const WebViewPage({super.key, required this.url, this.canGoBackNotifier});

  final String url;
  final ValueNotifier<bool>? canGoBackNotifier;

  @override
  WebViewPageState createState() => WebViewPageState();
}

class WebViewPageState extends State<WebViewPage> {
  static final _logger = Logger('WebViewPage');
  static final _polaOrigin = Uri.parse(AppUrls.polaBase).origin;

  late final WebViewController controller;
  late final Uri _initialUri;
  var _initialNavigationPending = true;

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
    _initialUri = Uri.parse(widget.url);
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onProgress: (int progress) {
            setState(() {
              loadingPercentage = progress;
            });
          },
          onPageStarted: (String url) {
            _initialNavigationPending = false;
            setState(() {
              loadingPercentage = 0;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              loadingPercentage = 100;
            });
          },
          onUrlChange: (UrlChange urlChange) {
            _updateCanGoBack();
          },
        ),
      )
      ..setBackgroundColor(AppColors.white)
      ..loadRequest(_initialUri);
  }

  Future<NavigationDecision> _onNavigationRequest(
    NavigationRequest request,
  ) async {
    if (!request.isMainFrame) {
      return NavigationDecision.navigate;
    }

    final uri = Uri.tryParse(request.url);
    final isInitialRequest = _initialNavigationPending && uri == _initialUri;
    _initialNavigationPending = false;

    if (isInitialRequest ||
        uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.origin == _polaOrigin) {
      return NavigationDecision.navigate;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        _logger.warning('Could not open the link in an external browser.');
      }
    } on PlatformException catch (exception) {
      _logger.warning(
        'Could not open the link in an external browser: ${exception.code}',
      );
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

  void _handlePopInvokedWithResult(bool didPop, dynamic result) async {
    if (!didPop) {
      final canGoBack = await controller.canGoBack();
      if (canGoBack) {
        await controller.goBack();
        _updateCanGoBack();
      } else {
        if (mounted && context.mounted) {
          Navigator.of(context).pop();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _handlePopInvokedWithResult,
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
