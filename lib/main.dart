import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/config/firebase_config.dart';
import 'package:pola_flutter/data/device_id_service.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/data/product_history_repository.dart';
import 'package:pola_flutter/i18n/language_cubit.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/notifications/article_notifications.dart';
import 'package:pola_flutter/pages/detail/product_link_page.dart';
import 'package:pola_flutter/pola_tab_controller.dart';
import 'package:pola_flutter/firebase_options.dart';
import 'package:pola_flutter/pages/scan/scan_vibration.dart';
import 'package:pola_flutter/ui/flavor_banner.dart';
import 'package:logging/logging.dart' as logging;

const _appFlavor = String.fromEnvironment(
  'FLUTTER_APP_FLAVOR',
  defaultValue: 'prod',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appLinks = switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.android when !kIsWeb => AppLinks(),
    _ => null,
  };
  final initialLink = _getInitialLink(appLinks);
  final languageCubit = await LanguageCubit.create();
  if (kDebugMode) {
    _setupLogging();
  }
  var notifications = const ArticleNotifications();
  if (isFirebaseEnabled) {
    await Firebase.initializeApp(
      options: kIsWeb ? DefaultFirebaseOptions.currentPlatform : null,
    );
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      notifications = await ArticleNotifications.fromFirebase();
    }
  }
  final deviceIdService = await DeviceIdService.create();
  final productHistoryRepository =
      await SharedPreferencesProductHistoryRepository.create();
  runApp(
    BlocProvider.value(
      value: languageCubit,
      child: PolaApp(
        polaApi: PolaApiRepository(deviceIdService: deviceIdService),
        analytics: PolaAnalytics.instance(),
        scanVibration: ScanVibrationImpl(),
        productHistoryRepository: productHistoryRepository,
        notifications: notifications,
        initialProductLink: await initialLink,
        productLinks: appLinks?.uriLinkStream ?? const Stream.empty(),
      ),
    ),
  );
}

Future<Uri?> _getInitialLink(AppLinks? appLinks) async {
  try {
    return await appLinks?.getInitialLink();
  } catch (error, stackTrace) {
    _logLinkError(error, stackTrace);
    return null;
  }
}

void _logLinkError(Object error, StackTrace stackTrace) {
  logging.Logger('Product links')
      .warning('Could not receive a product link', error, stackTrace);
}

class PolaApp extends StatefulWidget {
  final PolaApi polaApi;
  final PolaAnalytics analytics;
  final ScanVibration scanVibration;
  final ProductHistoryRepository productHistoryRepository;
  final ArticleNotifications notifications;
  final Uri? initialProductLink;
  final Stream<Uri> productLinks;

  const PolaApp({
    super.key,
    required this.polaApi,
    required this.analytics,
    required this.scanVibration,
    required this.productHistoryRepository,
    required this.notifications,
    this.initialProductLink,
    this.productLinks = const Stream.empty(),
  });

  @override
  State<PolaApp> createState() => _PolaAppState();
}

class _PolaAppState extends State<PolaApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final StreamSubscription<Uri> _linkSubscription;
  Uri? _initialLinkReplay;

  @override
  void initState() {
    super.initState();
    _initialLinkReplay = widget.initialProductLink;
    _linkSubscription = widget.productLinks.listen(
      _openProductLink,
      onError: _logLinkError,
    );
  }

  void _openProductLink(Uri uri) {
    final initialLinkReplay = _initialLinkReplay;
    _initialLinkReplay = null;
    if (uri == initialLinkReplay) return;

    final route = productLinkRoute(uri);
    if (route == null) return;

    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (mounted) unawaited(_navigatorKey.currentState?.push(route));
    });
    binding.ensureVisualUpdate();
  }

  List<Route<dynamic>> _initialRoutes(String _) {
    final uri = widget.initialProductLink;
    return [
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/'),
        builder: (_) => const _PolaHome(),
      ),
      if (uri != null) ?productLinkRoute(uri),
    ];
  }

  @override
  void dispose() {
    unawaited(_linkSubscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PolaApi>.value(value: widget.polaApi),
        RepositoryProvider<PolaAnalytics>.value(value: widget.analytics),
        RepositoryProvider<ArticleNotifications>.value(
          value: widget.notifications,
        ),
        RepositoryProvider<ScanVibration>.value(value: widget.scanVibration),
        RepositoryProvider<ProductHistoryRepository>.value(
          value: widget.productHistoryRepository,
        ),
      ],
      child: TranslationProvider(
        child: Builder(
          builder: (context) => MaterialApp(
            locale: TranslationProvider.of(context).flutterLocale,
            supportedLocales: AppLocaleUtils.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) {
              // Syncfusion still uses legacy Material themes and localizations.
              // ignore: deprecated_member_use
              return MaterialUiCompatibilityBridge(child: child!);
            },
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.light().copyWith(primary: Colors.red),
            ),
            navigatorKey: _navigatorKey,
            routes: {'/': (_) => const _PolaHome()},
            onGenerateInitialRoutes: _initialRoutes,
          ),
        ),
      ),
    );
  }
}

class _PolaHome extends StatefulWidget {
  const _PolaHome();

  @override
  State<_PolaHome> createState() => _PolaHomeState();
}

class _PolaHomeState extends State<_PolaHome> {
  final _tabsKey = GlobalKey<PolaTabControllerState>();
  late final StreamSubscription<Uri> _opened;
  late final StreamSubscription<ArticleNotification> _foreground;
  Uri? _initialArticle;
  bool _hasOpened = false;

  @override
  void initState() {
    super.initState();
    // A cold product link leaves the tabs unmounted until the first visit home.
    final notifications = context.read<ArticleNotifications>();
    _initialArticle = notifications.initialArticle;
    _opened = notifications.opened.listen(_openArticle);
    _foreground = notifications.foreground.listen(_showArticle);
  }

  @override
  void dispose() {
    _opened.cancel();
    _foreground.cancel();
    super.dispose();
  }

  void _showArticle(ArticleNotification article) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            article.title ?? t.news.newArticle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: t.news.read,
            onPressed: () => _openArticle(article.uri),
          ),
          persist: false,
        ),
      );
  }

  void _openArticle(Uri article) {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    final tabs = _tabsKey.currentState;
    if (tabs == null) {
      _initialArticle = article;
    } else {
      tabs.openArticle(article);
    }
  }

  @override
  Widget build(BuildContext context) {
    _hasOpened = _hasOpened || ModalRoute.isCurrentOf(context) == true;
    if (!_hasOpened) return const SizedBox.shrink();
    return FlavorBanner(
      flavor: _appFlavor,
      child: PolaTabController(key: _tabsKey, initialArticle: _initialArticle),
    );
  }
}

class SimpleBlocObserver extends BlocObserver {
  @override
  void onTransition(Bloc bloc, Transition transition) {
    super.onTransition(bloc, transition);
    debugPrint(transition.toString());
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    debugPrint(error.toString());
    super.onError(bloc, error, stackTrace);
  }
}

void _setupLogging() {
  Bloc.observer = SimpleBlocObserver();
  logging.Logger.root.level = logging.Level.ALL;
  logging.Logger.root.onRecord.listen((rec) {
    debugPrint('${rec.level.name}: ${rec.time}: ${rec.message}');
  });
}
