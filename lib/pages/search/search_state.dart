import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pola_flutter/models/company_choice.dart';
import 'package:pola_flutter/models/product_search_response.dart';
import 'package:pola_flutter/models/search_result.dart';

part 'search_state.freezed.dart';

enum SearchRequestState { idle, typing, loading, loadingMore, error }

@freezed
abstract class SearchState with _$SearchState {
  static const minimumQueryLength = 2;

  const SearchState._();

  const factory SearchState({
    @Default('') String query,
    @Default([]) List<ProductSearchItem> results,
    @Default(0) int totalItems,
    String? nextPageToken,
    @Default([]) List<ProductSearchItem> history,
    @Default(SearchRequestState.idle) SearchRequestState requestState,
    @Default(false) bool isOpeningResult,
    ProductSearchItem? openingProduct,
    SearchResult? resultToOpen,
    String? searchErrorMessage,
    String? selectionErrorMessage,
  }) = _SearchState;

  bool get hasQuery => query.trim().isNotEmpty;
  bool get hasSearchableQuery => query.trim().length >= minimumQueryLength;
  bool get hasResults => results.isNotEmpty;

  ProductSearchItem resultWithCompanies(int index) {
    final product = results[index];
    for (final item in history) {
      if (item.code != product.code || item.additionalCompanyNames.isEmpty) {
        continue;
      }
      final primary = companyKey(product.company?.name ?? '');
      if (primary.isEmpty ||
          item.companyNames.map(companyKey).contains(primary)) {
        return product.withCompanyNames(item.companyNames);
      }
    }
    return product;
  }

  bool get canLoadMore =>
      hasSearchableQuery &&
      nextPageToken != null &&
      requestState != SearchRequestState.typing &&
      requestState != SearchRequestState.loading &&
      requestState != SearchRequestState.loadingMore;
}
