import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pola_flutter/analytics/pola_analytics.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/data/product_history_repository.dart';
import 'package:pola_flutter/pages/scan/camera_permission_view.dart';
import 'package:pola_flutter/pages/scan/companies_list.dart';
import 'package:pola_flutter/pages/scan/remote_button.dart';
import 'package:pola_flutter/pages/scan/scan_background.dart';
import 'package:pola_flutter/pages/scan/scan_bloc.dart';
import 'package:pola_flutter/pages/scan/scan_camera_controller.dart';
import 'package:pola_flutter/pages/scan/scan_event.dart';
import 'package:pola_flutter/pages/scan/scan_search_button.dart';
import 'package:pola_flutter/pages/scan/scan_state.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/pages/scan/scan_vibration.dart';
import 'package:pola_flutter/pages/scan/torch_button.dart';
import 'package:pola_flutter/pages/scan/reset_button.dart';
import 'package:pola_flutter/pages/scan/torch_controller.dart';
import 'package:pola_flutter/preview/sample_scans.dart';
import 'package:pola_flutter/theme/assets.gen.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/text_size.dart';
import 'package:pola_flutter/ui/menu_icon_button.dart';
import 'package:pola_flutter/ui/web_view_dialog.dart';
import 'package:pola_flutter/config/app_urls.dart';

class MainPage extends StatefulWidget {
  final RouteObserver<ModalRoute<dynamic>> routeObserver;
  final ValueNotifier<bool> scanTabActive;

  const MainPage({
    super.key,
    required this.routeObserver,
    required this.scanTabActive,
  });

  @override
  MainPageState createState() => MainPageState();
}

class MainPageState extends State<MainPage> with RouteAware {
  late final ScanCameraController _camera;
  late ScanBloc _scanBloc;
  bool _childRoutePushed = false;

  ScrollController listScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _camera = ScanCameraController();
    final analytics = context.read<PolaAnalytics>();
    _scanBloc = ScanBloc(
      context.read<PolaApi>(),
      context.read<ScanVibration>(),
      analytics,
      TorchControllerImpl(cameraController: _camera.scanner),
      context.read<ProductHistoryRepository>(),
    );
    widget.scanTabActive.addListener(_syncCameraVisibility);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncCameraVisibility();
    });
  }

  @override
  void didUpdateWidget(covariant MainPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scanTabActive != widget.scanTabActive) {
      oldWidget.scanTabActive.removeListener(_syncCameraVisibility);
      widget.scanTabActive.addListener(_syncCameraVisibility);
    }
    if (oldWidget.routeObserver != widget.routeObserver) {
      oldWidget.routeObserver.unsubscribe(this);
      _subscribeToRoute();
    }
    _syncCameraVisibility();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _subscribeToRoute();
  }

  void _subscribeToRoute() {
    final route = ModalRoute.of(context);
    if (route != null) {
      _childRoutePushed = !route.isCurrent;
      widget.routeObserver.subscribe(this, route);
    }
  }

  void _syncCameraVisibility() {
    if (showCompanyPreview) return;
    _camera.setVisible(widget.scanTabActive.value && !_childRoutePushed);
  }

  @override
  void didPushNext() {
    _childRoutePushed = true;
    _syncCameraVisibility();
  }

  @override
  void didPopNext() {
    _childRoutePushed = false;
    _syncCameraVisibility();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _camera.permissionDenied,
      builder: (context, cameraPermissionDenied, _) =>
          _buildPage(context, cameraPermissionDenied),
    );
  }

  Widget _buildPage(BuildContext context, bool cameraPermissionDenied) {
    final analytics = context.read<PolaAnalytics>();
    final appBarColor = cameraPermissionDenied
        ? AppColors.text
        : AppColors.white;

    return Scaffold(
      backgroundColor: cameraPermissionDenied ? AppColors.white : null,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: cameraPermissionDenied
            ? SystemUiOverlayStyle.dark
            : null,
        leading: IconButton(
          onPressed: () {
            analytics.aboutPolaOpened();
            showWebViewDialog(
              context: context,
              url: AppUrls.aboutPola,
              title: t.menu.aboutPola,
            );
          },
          icon: Assets.icLauncher.image(),
        ),
        actions: [MenuIconButton(color: appBarColor)],
        title: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            cameraPermissionDenied ? 'Pola' : t.scan.scanning,
            style: TextStyle(
              fontSize: TextSize.newsTitle,
              color: appBarColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Visibility(
              visible: !cameraPermissionDenied,
              maintainState: true,
              child: _buildQrView(),
            ),
          ),
          if (cameraPermissionDenied)
            const Positioned.fill(child: CameraPermissionView())
          else ...[
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 20.0,
                  horizontal: 16.0,
                ),
                child: Column(
                  children: <Widget>[ScanSearchButton(analytics: analytics)],
                ),
              ),
            ),
            SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Spacer(),
                  BlocBuilder<ScanBloc, ScanState>(
                    bloc: _scanBloc,
                    builder: (context, state) {
                      if (showCompanyPreview) {
                        state = state.copyWith(list: sampleScans.results);
                      }
                      if (state.isError) {
                        SchedulerBinding.instance.addPostFrameCallback((_) {
                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: Text(t.scan.error),
                                content: Text(t.scan.tryAgain),
                                actions: <Widget>[
                                  TextButton(
                                    child: Text(t.scan.closeError),
                                    onPressed: () {
                                      _scanBloc.add(
                                        ScanEvent.alertDialogDismissed(),
                                      );
                                      Navigator.pop(context);
                                    },
                                  ),
                                ],
                              );
                            },
                          );
                        });
                      }

                      return Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: CompaniesList(
                                  state: state,
                                  listScrollController: listScrollController,
                                  onCloseRemoteButtonTap: () {
                                    _scanBloc.add(
                                      ScanEvent.closeRemoteButton(),
                                    );
                                  },
                                ),
                              ),
                              Column(
                                children: [
                                  if (state.list.isNotEmpty)
                                    ResetButton(
                                      onTap: () {
                                        if (showCompanyPreview) {
                                          setState(
                                            () => sampleScans.results = [],
                                          );
                                          return;
                                        }
                                        _scanBloc.add(
                                          ScanEvent.resetScannedCompaniesButton(),
                                        );
                                      },
                                    ),
                                  TorchButton(
                                    isTorchOn: state.isTorchOn,
                                    onTap: () {
                                      if (showCompanyPreview) return;
                                      _scanBloc.add(ScanEvent.torchSwitched());
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (state.remoteButtonState != null)
                            RemoteButton(
                              state: state.remoteButtonState!,
                              onCloseTap: () {
                                _scanBloc.add(ScanEvent.closeRemoteButton());
                              },
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      extendBodyBehindAppBar: !cameraPermissionDenied,
    );
  }

  Widget _buildQrView() {
    if (showCompanyPreview) {
      return Stack(
        fit: StackFit.expand,
        children: [
          SampleCamera(
            code: sampleScans.nextCode,
            onScan: () => setState(sampleScans.scanNext),
          ),
          const IgnorePointer(child: ScanBackground()),
        ],
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: MobileScanner(
            controller: _camera.scanner,
            useAppLifecycleState: false,
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                final String code = barcode.rawValue!;
                debugPrint('Barcode found! $code');
                _scanBloc.add(ScanEvent.barcodeScanned(code));
              }
            },
          ),
        ),
        ScanBackground(),
      ],
    );
  }

  @override
  void dispose() {
    widget.scanTabActive.removeListener(_syncCameraVisibility);
    widget.routeObserver.unsubscribe(this);
    _scanBloc.close();
    listScrollController.dispose();
    _camera.dispose();
    super.dispose();
  }
}
