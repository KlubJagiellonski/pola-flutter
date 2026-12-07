import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/data/api_response.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/pages/detail/product_link_state.dart';

class ProductLinkCubit extends Cubit<ProductLinkState> {
  ProductLinkCubit(this._polaApi, this._code)
    : super(const ProductLinkState.loading()) {
    unawaited(_load());
  }

  final PolaApi _polaApi;
  final String _code;

  Future<void> retry() async {
    if (isClosed || state is! ProductLinkFailed) return;
    emit(const ProductLinkState.loading());
    await _load();
  }

  Future<void> _load() async {
    ProductLinkState next = const ProductLinkState.failed();
    try {
      final response = await _polaApi.getCompany(_code);
      if (response.status == Status.completed) {
        next = ProductLinkState.loaded(response.data);
      }
    } catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
    }
    if (!isClosed) emit(next);
  }
}
