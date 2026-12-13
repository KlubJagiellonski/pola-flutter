import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/data/pola_api_repository.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/pages/report/report_bloc.dart';
import 'package:pola_flutter/pages/report/report_event.dart';
import 'package:pola_flutter/pages/report/report_state.dart';
import 'package:pola_flutter/pages/report/report_success_view.dart';
import 'package:pola_flutter/ui/circle_checkbox.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';
import 'package:pola_flutter/theme/text_size.dart';

class ReportArguments {
  final int? productId;
  final String? unknownProductCode;

  const ReportArguments.correction(this.productId) : unknownProductCode = null;

  const ReportArguments.unknownProduct({
    required int this.productId,
    required String barcode,
  }) : unknownProductCode = barcode;
}

class ReportPage extends StatefulWidget {
  final ReportArguments arguments;

  const ReportPage({super.key, required this.arguments});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final barcode = widget.arguments.unknownProductCode;
    return BlocProvider(
      create: (context) => ReportBloc(
        context.read<PolaApi>(),
        productId: widget.arguments.productId,
      ),
      child: BlocConsumer<ReportBloc, ReportState>(
        listenWhen: (prev, curr) =>
            prev.requestState != ReportRequestState.success &&
            curr.requestState == ReportRequestState.success,
        listener: (context, state) async {
          await Future.delayed(const Duration(seconds: 2));
          if (context.mounted) Navigator.of(context).pop();
        },
        builder: (context, state) {
          final t = Translations.of(context);
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              title: Text(
                barcode == null
                    ? t.reportScreen.title
                    : t.reportScreen.productTitle,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: TextSize.newsTitle,
                  fontWeight: FontWeight.w600,
                ),
              ),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            body: SafeArea(
              child: state.requestState == ReportRequestState.success
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 17.0,
                        vertical: 24.0,
                      ),
                      child: ReportSuccessView(t: t),
                    )
                  : _FormView(
                      t: t,
                      barcode: barcode,
                      controller: _controller,
                      attachSystemInfo: state.attachSystemInfo,
                      requestState: state.requestState,
                      onSystemInfoChanged: (val) => context
                          .read<ReportBloc>()
                          .add(ReportEvent.systemInfoToggled(val)),
                      onSubmit: () => context.read<ReportBloc>().add(
                        const ReportEvent.submitted(),
                      ),
                      onDescriptionChanged: (text) => context
                          .read<ReportBloc>()
                          .add(ReportEvent.descriptionChanged(text)),
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _FormView extends StatelessWidget {
  final Translations t;
  final String? barcode;
  final TextEditingController controller;
  final bool attachSystemInfo;
  final ReportRequestState requestState;
  final ValueChanged<bool> onSystemInfoChanged;
  final VoidCallback onSubmit;
  final ValueChanged<String> onDescriptionChanged;

  const _FormView({
    required this.t,
    required this.barcode,
    required this.controller,
    required this.attachSystemInfo,
    required this.requestState,
    required this.onSystemInfoChanged,
    required this.onSubmit,
    required this.onDescriptionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 17.0,
              vertical: 24.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (barcode case final code?) ...[
                  _ProductBarcode(code),
                  const SizedBox(height: 24),
                ],
                Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: Text(
                    t.reportScreen.descriptionLabel,
                    style: TextStyle(
                      fontSize: TextSize.mediumTitle,
                      fontWeight: FontWeight.w600,
                      fontFamily: FontFamily.lato,
                      color: AppColors.text,
                    ),
                  ),
                ),
                const SizedBox(height: 12.0),
                TextField(
                  controller: controller,
                  maxLines: 8,
                  enabled: requestState != ReportRequestState.loading,
                  onChanged: onDescriptionChanged,
                  decoration: InputDecoration(
                    hintText: barcode == null
                        ? t.reportScreen.hint
                        : t.reportScreen.productHint,
                    hintMaxLines: 3,
                    hintStyle: TextStyle(
                      color: AppColors.inactive,
                      fontFamily: FontFamily.lato,
                      fontSize: TextSize.mediumTitle,
                    ),
                    filled: true,
                    fillColor: AppColors.textField,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.all(16.0),
                  ),
                  style: TextStyle(
                    fontFamily: FontFamily.lato,
                    fontSize: TextSize.mediumTitle,
                    color: AppColors.text,
                  ),
                ),
                if (requestState == ReportRequestState.emptyDescription) ...[
                  const SizedBox(height: 6.0),
                  Text(
                    t.reportScreen.descriptionRequired,
                    style: const TextStyle(
                      color: AppColors.defaultRed,
                      fontSize: 13.0,
                    ),
                  ),
                ],
                const SizedBox(height: 16.0),
                GestureDetector(
                  onTap: requestState == ReportRequestState.loading
                      ? null
                      : () => onSystemInfoChanged(!attachSystemInfo),
                  child: Row(
                    children: [
                      CircleCheckbox(checked: attachSystemInfo),
                      const SizedBox(width: 8.0),
                      Flexible(
                        child: Text(
                          t.reportScreen.attachSystemInfo,
                          style: TextStyle(
                            fontSize: TextSize.smallTitle,
                            fontFamily: FontFamily.lato,
                            color: AppColors.inactive,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (requestState == ReportRequestState.error) ...[
                  const SizedBox(height: 8.0),
                  Text(
                    t.reportScreen.errorMessage,
                    style: const TextStyle(color: AppColors.defaultRed),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(17.0, 8.0, 17.0, 16.0),
          child: ElevatedButton(
            onPressed: requestState == ReportRequestState.loading
                ? null
                : onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.defaultRed,
              disabledBackgroundColor: AppColors.inactive,
              minimumSize: const Size(double.infinity, 0),
              padding: const EdgeInsets.symmetric(vertical: 14.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30.0),
              ),
            ),
            child: requestState == ReportRequestState.loading
                ? const SizedBox(
                    height: 20.0,
                    width: 20.0,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.0,
                    ),
                  )
                : Text(
                    t.reportScreen.send,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: TextSize.mediumTitle,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _ProductBarcode extends StatelessWidget {
  const _ProductBarcode(this.code);

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.textField,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.barcode_reader, color: AppColors.text),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(context.t.reportScreen.barcode),
                Text(
                  code,
                  style: const TextStyle(
                    fontSize: TextSize.mediumTitle,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
