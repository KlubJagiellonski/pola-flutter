import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/config/app_urls.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/pages/detail/detail.dart';
import 'package:pola_flutter/pages/detail/product_link_cubit.dart';
import 'package:pola_flutter/pages/detail/product_link_state.dart';

final _polaHost = Uri.parse(AppUrls.polaBase).host;
final _eanPattern = RegExp(r'^(?:[0-9]{8}|[0-9]{13})$');

MaterialPageRoute<void>? productLinkRoute(Uri uri) {
  if ((!uri.isScheme('https') && !uri.isScheme('http')) ||
      uri.host != _polaHost ||
      uri.hasPort ||
      uri.userInfo.isNotEmpty ||
      uri.path != '/') {
    return null;
  }

  final codes = [
    for (final parameter in uri.query.split('&'))
      if (parameter == 'ean')
        ''
      else if (parameter.startsWith('ean='))
        parameter.substring('ean='.length),
  ];
  if (codes.isEmpty) return null;

  final code = codes.length == 1 ? _decodeEan(codes.single) : null;
  return MaterialPageRoute<void>(
    settings: RouteSettings(name: uri.toString()),
    builder: (_) => _ProductLinkPage(code: code),
  );
}

String? _decodeEan(String encoded) {
  try {
    final code = Uri.decodeQueryComponent(encoded);
    return _eanPattern.hasMatch(code) ? code : null;
  } on FormatException {
    return null;
  }
}

class _ProductLinkPage extends StatelessWidget {
  const _ProductLinkPage({required this.code});

  final String? code;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    Widget statusPage(Widget child) => Scaffold(
      appBar: AppBar(title: Text(t.productLink.title)),
      body: SafeArea(
        child: Center(
          child: Padding(padding: const EdgeInsets.all(24), child: child),
        ),
      ),
    );

    final code = this.code;
    if (code == null) {
      return statusPage(
        Text(t.productLink.invalid, textAlign: TextAlign.center),
      );
    }

    return BlocProvider(
      create: (context) => ProductLinkCubit(context.read<PolaApi>(), code),
      child: BlocBuilder<ProductLinkCubit, ProductLinkState>(
        builder: (context, state) => switch (state) {
          ProductLinkLoading() => statusPage(
            CircularProgressIndicator(semanticsLabel: t.productLink.loading),
          ),
          ProductLinkLoaded(:final result) => DetailPage(searchResult: result),
          ProductLinkFailed() => statusPage(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(t.search.openError, textAlign: TextAlign.center),
                TextButton(
                  onPressed: context.read<ProductLinkCubit>().retry,
                  child: Text(t.search.retry),
                ),
              ],
            ),
          ),
        },
      ),
    );
  }
}
