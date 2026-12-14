import 'package:pola_flutter/config/app_urls.dart';

final _articleSlug = RegExp(r'^[\p{L}0-9]+(?:-[\p{L}0-9]+)*$', unicode: true);

Uri? articleUriFromData(Map<String, dynamic> data) {
  if (data['type'] != 'article') return null;

  final slug = data['slug'];
  if (slug is! String || !_articleSlug.hasMatch(slug)) return null;

  return Uri.parse(AppUrls.polaBase).replace(pathSegments: [slug]);
}
