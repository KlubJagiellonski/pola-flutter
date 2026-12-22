import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:logging/logging.dart';
import 'package:pola_flutter/notifications/article_link.dart';
import 'package:rxdart/rxdart.dart';

typedef ArticleNotification = ({Uri uri, String? title});

class ArticleNotifications {
  const ArticleNotifications({
    this.initialArticle,
    this.opened = const Stream.empty(),
    this.foreground = const Stream.empty(),
    this.requestPermission,
  });

  final Uri? initialArticle;
  final Stream<Uri> opened;
  final Stream<ArticleNotification> foreground;
  final Future<void> Function()? requestPermission;

  static final _log = Logger('ArticleNotifications');

  static ArticleNotification? _parse(RemoteMessage message) {
    final uri = articleUriFromData(message.data);
    if (uri == null) return null;

    final title = message.notification?.title?.trim();
    return (uri: uri, title: title == null || title.isEmpty ? null : title);
  }

  static Future<ArticleNotifications> fromFirebase() async {
    final messaging = FirebaseMessaging.instance;
    RemoteMessage? initialMessage;
    try {
      initialMessage = await messaging.getInitialMessage().timeout(
        const Duration(seconds: 3),
      );
    } on Exception catch (error, stack) {
      _log.warning('Could not read the initial notification.', error, stack);
    }

    return ArticleNotifications(
      initialArticle: initialMessage == null
          ? null
          : _parse(initialMessage)?.uri,
      opened: FirebaseMessaging.onMessageOpenedApp.mapNotNull(
        (message) => _parse(message)?.uri,
      ),
      foreground: FirebaseMessaging.onMessage.mapNotNull(_parse),
      requestPermission: () async {
        try {
          final settings = await messaging.getNotificationSettings();
          if (settings.authorizationStatus ==
              AuthorizationStatus.notDetermined) {
            await messaging.requestPermission();
          }
        } on Exception catch (error, stack) {
          _log.warning(
            'Could not request notification permission.',
            error,
            stack,
          );
        }
      },
    );
  }
}
