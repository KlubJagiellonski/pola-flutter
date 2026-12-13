import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/pages/scan/scan_state.dart';
import 'package:pola_flutter/theme/text_size.dart';
import 'package:pola_flutter/ui/list_item.dart';

class CompaniesList extends StatelessWidget {
  const CompaniesList({
    super.key,
    required this.state,
    required this.listScrollController,
    required this.onCloseRemoteButtonTap,
  });

  final ScanState state;
  final ScrollController listScrollController;
  final GestureTapCallback onCloseRemoteButtonTap;

  @override
  Widget build(BuildContext context) {
    final int listSize = state.list.length;

    _scrollToTop();

    double maxHeight = min(listSize * 47.5, 190.0);

    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: <Widget>[
        _ListHeader(listSize: listSize),
        Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ListView.builder(
              controller: listScrollController,
              reverse: true,
              itemCount: listSize + (state.isLoading ? 1 : 0),
              itemBuilder: (BuildContext context, int index) {
                if (index == listSize) {
                  return LoadingListItem();
                }
                return GestureDetector(
                  child: ResultListItem(searchResult: state.list[index]),
                  onTap: () {
                    final result = state.list[index];
                    context.read<PolaAnalytics>().opensCard(result);
                    Navigator.pushNamed(context, '/detail', arguments: result);
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (listScrollController.hasClients) {
        final position = listScrollController.position.maxScrollExtent;
        listScrollController.jumpTo(position);
      }
    });
  }
}

class _ListHeader extends StatelessWidget {
  final int listSize;

  const _ListHeader({required this.listSize});

  @override
  Widget build(BuildContext context) {
    if (listSize > 0) {
      return Padding(
        padding: const EdgeInsets.only(left: 16.0),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            context.t.scan.lastScans,
            style: TextStyle(
              fontSize: TextSize.mediumTitle,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      );
    } else {
      return Container();
    }
  }
}
