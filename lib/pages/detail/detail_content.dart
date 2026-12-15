import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/i18n/strings.g.dart';
import 'package:pola_flutter/models/company.dart';
import 'package:pola_flutter/models/replacement.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/pages/report/report_page.dart';
import 'package:pola_flutter/theme/assets.gen.dart';
import 'package:pola_flutter/theme/colors.dart';
import 'package:pola_flutter/theme/fonts.gen.dart';
import 'package:pola_flutter/theme/text_size.dart';

import 'company_score_widget.dart';
import 'expandandable_text.dart';
import 'logotypes.dart';
import 'no_score_message.dart';
import 'friends_bar.dart';

class DetailContent extends StatelessWidget {
  const DetailContent(this.searchResult, {super.key});

  final SearchResult searchResult;

  @override
  Widget build(BuildContext context) {
    final company = searchResult.companies?.firstOrNull;
    final report = searchResult.report;
    final productId = searchResult.productId;
    if (company == null) {
      final code = searchResult.code?.trim();
      // The API also returns informational cards for books and internal codes.
      // Only type_red asks for details about a missing product.
      final requestsProduct = report?.buttonType == 'type_red';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(searchResult.altText ?? ''),
            if (requestsProduct &&
                productId != null &&
                productId > 0 &&
                code != null &&
                code.isNotEmpty)
              _ReportButton(
                message: t.reportScreen.productPrompt,
                label: t.reportScreen.productTitle,
                arguments: ReportArguments.unknownProduct(
                  productId: productId,
                  barcode: code,
                ),
              ),
          ],
        ),
      );
    }

    final logotypes = company.logotypes();
    final hasLogo = logotypes.isNotEmpty;
    final hasDescription = company.description?.isNotEmpty ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if ((company.isFriend ?? false)) FriendsBar(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 17.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ScoreSection(company: company, searchResult: searchResult),
              if (hasDescription) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 22.0),
                  child: ExpandableText(company.description ?? ""),
                ),
                if (hasLogo)
                  Divider(
                    thickness: 1.0,
                    color: AppColors.divider,
                    indent: 0,
                    endIndent: 0,
                  ),
              ],
              if (hasLogo)
                Logotypes(logotypes: logotypes, searchResult: searchResult),
              const SizedBox(height: 26.0),
              if (hasLogo && report != null)
                Divider(
                  thickness: 1.0,
                  color: AppColors.divider,
                  indent: 0,
                  endIndent: 0,
                ),
              if (report != null)
                _ReportButton(
                  message: report.text,
                  label: report.buttonText,
                  arguments: ReportArguments.correction(productId),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportButton extends StatelessWidget {
  final String message;
  final String label;
  final ReportArguments arguments;

  const _ReportButton({
    required this.message,
    required this.label,
    required this.arguments,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: TextSize.mediumTitle,
              fontFamily: FontFamily.lato,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12.0),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pushNamed('/report', arguments: arguments);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.defaultRed,
              padding: const EdgeInsets.symmetric(vertical: 14.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30.0),
              ),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: TextSize.mediumTitle,
                fontWeight: FontWeight.w600,
                fontFamily: FontFamily.lato,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DetailItem extends StatelessWidget {
  const DetailItem(this.text, this.state, {super.key});

  final String text;
  final bool state;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 3.0),
          child: state
              ? Assets.company.taskAlt.svg()
              : Assets.company.radioButtonUnchecked.svg(),
        ),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: TextSize.description,
              fontWeight: FontWeight.w400,
              fontFamily: FontFamily.lato,
              color: AppColors.text,
            ),
            softWrap: true,
            overflow: TextOverflow.visible,
          ),
        ),
      ],
    );
  }
}

extension on Company {
  List<Logotype> logotypes() {
    final brands = this.brands;
    var logotypes = <Logotype>[];
    if (brands != null) {
      logotypes = brands
          .map((brand) {
            final logotypeUrl = brand.logotypeUrl;
            final websiteUrl = brand.websiteUrl;
            if (logotypeUrl == null || websiteUrl == null) {
              return null;
            }
            return Logotype(logotypeUrl, websiteUrl);
          })
          .where((logotype) => logotype != null)
          .cast<Logotype>()
          .toList();
    }

    final companyLogotypeUrl = logotypeUrl;
    final companyWebsiteUrl = officialUrl;
    if (companyLogotypeUrl != null && companyWebsiteUrl != null) {
      logotypes.insert(0, Logotype(companyLogotypeUrl, companyWebsiteUrl));
    }
    return logotypes;
  }

  CompanyScoreData? _scoreData(
    List<Replacement>? replacements,
    String? productCode,
  ) {
    final int? plCapital = this.plCapital;
    final int? plWorkers = this.plWorkers;
    final int? plRnD = this.plRnD;
    final int? plRegistered = this.plRegistered;
    final int? plNotGlobEnt = this.plNotGlobEnt;
    final int? plScore = this.plScore;

    if (plCapital != null &&
        plWorkers != null &&
        plRnD != null &&
        plRegistered != null &&
        plNotGlobEnt != null &&
        plScore != null) {
      return CompanyScoreData(
        plCapital: plCapital.toDouble(),
        plWorkers: plWorkers != 0,
        plRnD: plRnD != 0,
        plRegistered: plRegistered != 0,
        plNotGlobEnt: plNotGlobEnt != 0,
        plScore: plScore,
        replacements: replacements,
        productCode: productCode ?? '',
      );
    }
    return null;
  }
}

class _ScoreSection extends StatelessWidget {
  final Company company;
  final SearchResult searchResult;

  const _ScoreSection({required this.company, required this.searchResult});

  @override
  Widget build(BuildContext context) {
    final scoreData = company._scoreData(
      searchResult.replacements,
      searchResult.code,
    );

    if (scoreData != null) {
      return CompanyScoreWidget(data: scoreData);
    } else {
      return NoScoreMessage();
    }
  }
}
