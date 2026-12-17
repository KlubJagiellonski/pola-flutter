import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:url_launcher/url_launcher.dart';

class Logotype {
  final String imageUrl;
  final String? websiteUrl;
  final String? name;

  Logotype(this.imageUrl, this.websiteUrl, {this.name});

  Uri? get websiteUri {
    final url = websiteUrl?.trim();
    if (url == null || url.isEmpty || url.contains(RegExp(r'\s'))) return null;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return uri;
  }
}

class Logotypes extends StatelessWidget {
  final List<Logotype> logotypes;
  final SearchResult searchResult;

  const Logotypes({
    super.key,
    required this.logotypes,
    required this.searchResult,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final logo in logotypes)
            Padding(
              padding: const EdgeInsets.all(8),
              child: _buildLogo(context, logo),
            ),
        ],
      ),
    );
  }

  Widget _buildLogo(BuildContext context, Logotype logo) {
    final uri = logo.websiteUri;
    final tile = Container(
      constraints: const BoxConstraints(minWidth: 100, maxWidth: 126),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10.0),
        color: AppColors.textField.withAlpha((0.7 * 255).toInt()),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.3),
            spreadRadius: 1,
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12, 8, uri == null ? 12 : 26, 8),
            child: Image.network(
              logo.imageUrl,
              height: 60,
              fit: BoxFit.contain,
              semanticLabel: logo.name ?? uri?.host,
            ),
          ),
          if (uri != null)
            const Positioned(
              top: 5,
              right: 5,
              child: Icon(
                Icons.open_in_new_rounded,
                color: AppColors.defaultRed,
                size: 18,
              ),
            ),
        ],
      ),
    );

    if (uri == null) return tile;
    return Semantics(
      link: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          context.read<PolaAnalytics>().readMore(searchResult, uri.toString());
          launchUrl(uri, mode: LaunchMode.externalApplication);
        },
        child: tile,
      ),
    );
  }
}
