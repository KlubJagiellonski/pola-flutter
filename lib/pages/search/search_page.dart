import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/data/product_history_repository.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/pages/search/search_bloc.dart';
import 'package:pola_flutter/pages/search/search_event.dart';
import 'package:pola_flutter/pages/search/search_history_page.dart';
import 'package:pola_flutter/pages/search/search_state.dart';
import 'package:pola_flutter/pages/search/widgets/recent_history_section.dart';
import 'package:pola_flutter/pages/search/widgets/search_app_bar.dart';
import 'package:pola_flutter/pages/search/widgets/search_floating_actions.dart';
import 'package:pola_flutter/pages/search/widgets/search_input.dart';
import 'package:pola_flutter/pages/search/widgets/search_results_section.dart';
import 'package:pola_flutter/theme/colors.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SearchBloc(
        context.read<PolaApi>(),
        context.read<ProductHistoryRepository>(),
      )..add(const SearchEvent.started()),
      child: const _SearchView(),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _queryController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _queryController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      context.read<SearchBloc>().add(const SearchEvent.nextPageRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SearchBloc, SearchState>(
      listenWhen: (previous, current) =>
          previous.resultToOpen != current.resultToOpen ||
          previous.selectionErrorMessage != current.selectionErrorMessage,
      listener: _onStateChanged,
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: SearchAppBar(title: t.search.title),
        floatingActionButton: SearchFloatingActions(
          onHistoryTap: _openHistory,
          onScannerTap: () => Navigator.of(context).pop(),
        ),
        body: SafeArea(
          child: BlocBuilder<SearchBloc, SearchState>(
            builder: (context, state) {
              return CustomScrollView(
                controller: _scrollController,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: SearchInput(
                        controller: _queryController,
                        query: state.query,
                        hintText: t.search.hint,
                        showSearchIcon: state.query.isEmpty,
                        onChanged: (query) {
                          context.read<SearchBloc>().add(
                            SearchEvent.queryChanged(query),
                          );
                        },
                        onClear: () {
                          _queryController.clear();
                          context.read<SearchBloc>().add(
                            const SearchEvent.queryChanged(''),
                          );
                        },
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  if (state.hasSearchableQuery)
                    SearchResultsSection(state: state)
                  else
                    RecentHistorySection(state: state),
                  const SliverToBoxAdapter(child: SizedBox(height: 96)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _onStateChanged(BuildContext context, SearchState state) {
    final resultToOpen = state.resultToOpen;
    if (resultToOpen != null) {
      context.read<SearchBloc>().add(const SearchEvent.resultOpened());
      Navigator.of(context).pushNamed('/detail', arguments: resultToOpen);
      return;
    }

    final selectionErrorMessage = state.selectionErrorMessage;
    if (selectionErrorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.search.openError)));
      context.read<SearchBloc>().add(const SearchEvent.selectionErrorShown());
    }
  }

  void _openHistory() {
    FocusManager.instance.primaryFocus?.unfocus();
    final bloc = context.read<SearchBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            BlocProvider.value(value: bloc, child: const SearchHistoryPage()),
      ),
    );
  }
}
