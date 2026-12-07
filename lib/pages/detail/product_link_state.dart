import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pola_flutter/models/search_result.dart';

part 'product_link_state.freezed.dart';

@freezed
sealed class ProductLinkState with _$ProductLinkState {
  const factory ProductLinkState.loading() = ProductLinkLoading;
  const factory ProductLinkState.loaded(SearchResult result) =
      ProductLinkLoaded;
  const factory ProductLinkState.failed() = ProductLinkFailed;
}
