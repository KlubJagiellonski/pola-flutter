import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/analytics/analytics_barcode_source.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/data/api_response.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/data/product_history_repository.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/pages/scan/remote_button.dart';
import 'package:pola_flutter/pages/scan/scan_event.dart';
import 'package:pola_flutter/pages/scan/scan_state.dart';
import 'package:pola_flutter/pages/scan/scan_vibration.dart';
import 'package:pola_flutter/pages/scan/torch_controller.dart';

class ScanBloc extends Bloc<ScanEvent, ScanState> {
  final PolaApi _polaApiRepository;
  final ScanVibration _scanVibration;
  final PolaAnalytics _analytics;
  final TorchController _torchController;
  final ProductHistoryRepository _historyRepository;
  final Connectivity _connectivity;
  late final StreamSubscription<List<ConnectivityResult>>
  _connectivitySubscription;

  ScanBloc(
    this._polaApiRepository,
    this._scanVibration,
    this._analytics,
    this._torchController,
    this._historyRepository, {
    ScanState state = const ScanState(),
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity(),
       super(state) {
    on<ScanEvent>((event, emit) async {
      await event.when<FutureOr<void>>(
        barcodeScanned: (barcode) => _onBarcodeScanned(barcode, emit),
        connectivityChanged: (isOffline) =>
            _onConnectivityChanged(isOffline, emit),
        alertDialogDismissed: () => _onAlertDialogDismissed(emit),
        torchSwitched: () => _onTorchSwitched(emit),
        closeRemoteButton: () => _onCloseRemoteButton(emit),
        resetScannedCompaniesButton: () => _onResetScannedCompanies(emit),
      );
    }, transformer: (events, mapper) => events.asyncExpand(mapper));

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        final isOffline = results.every((r) => r == ConnectivityResult.none);
        add(ScanEvent.connectivityChanged(isOffline));
      },
      onError: (_) {},
    );

    // Check initial connectivity state
    _connectivity.checkConnectivity().then((results) {
      if (isClosed) return;
      final isOffline = results.every((r) => r == ConnectivityResult.none);
      add(ScanEvent.connectivityChanged(isOffline));
    }, onError: (_) {});
  }

  @override
  Future<void> close() {
    _connectivitySubscription.cancel();
    return super.close();
  }

  Future<void> _onBarcodeScanned(
    String barcode,
    Emitter<ScanState> emit,
  ) async {
    if (state.list.any((element) => element.code == barcode) ||
        state.isLoading ||
        state.isError ||
        state.isOffline) {
      return;
    }
    emit(state.copyWith(isLoading: true));
    debugPrint('Scanned barcode event received: $barcode');
    _scanVibration.vibrate();
    _analytics.barcodeScanned(
      barcode.toString(),
      AnalyticsBarcodeSource.camera,
    );

    final res = await _polaApiRepository.getCompany(barcode);
    if (res.status == Status.completed) {
      final result = res.data;
      await _historyRepository.addScannedProduct(result, barcode: barcode);
      var results = List<SearchResult>.from(state.list);
      results.add(result);
      _analytics.searchResultReceived(result);
      var remoteButtonState = state.remoteButtonState;
      if (remoteButtonState == null && !state.wasRemoteButtonClosed) {
        remoteButtonState = result.remoteButton();
      }
      emit(
        state.copyWith(
          list: results,
          isLoading: false,
          isError: false,
          remoteButtonState: remoteButtonState,
        ),
      );
    } else {
      emit(state.copyWith(isLoading: false, isError: true));
    }
  }

  void _onConnectivityChanged(bool isOffline, Emitter<ScanState> emit) {
    emit(state.copyWith(isOffline: isOffline));
  }

  void _onTorchSwitched(Emitter<ScanState> emit) {
    _torchController.toggleTorch();

    emit(state.copyWith(isTorchOn: !state.isTorchOn));
  }

  void _onAlertDialogDismissed(Emitter<ScanState> emit) {
    emit(state.copyWith(isError: false));
  }

  void _onCloseRemoteButton(Emitter<ScanState> emit) {
    emit(state.copyWith(wasRemoteButtonClosed: true, remoteButtonState: null));
  }

  void _onResetScannedCompanies(Emitter<ScanState> emit) {
    emit(state.copyWith(list: []));
  }
}

extension on SearchResult {
  RemoteButtonState? remoteButton() {
    final donate = this.donate;
    final code = this.code;
    if (code != null && donate != null && donate.showButton) {
      final uri = Uri.parse(donate.url);
      return RemoteButtonState(title: donate.title, uri: uri, code: code);
    }
    return null;
  }
}
