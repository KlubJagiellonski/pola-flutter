import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/pages/detail/detail_app_bar.dart';
import 'package:pola_flutter/ui/company_choice.dart';
import 'package:pola_flutter/ui/progress_indicator_text.dart';

class LidlDetailPage extends StatelessWidget {
  const LidlDetailPage({super.key, required this.searchResult});

  final SearchResult searchResult;

  @override
  Widget build(BuildContext context) {
    final companies = searchResult.companies!;
    return LayoutBuilder(
      builder: (context, constraints) => Scaffold(
        backgroundColor: Colors.white,
        appBar: buildDetailAppBar(
          context,
          title: searchResult.name ?? '',
          availableWidth: constraints.maxWidth,
          showMenu: false,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.all(12.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      searchResult.name ?? "",
                      style: TextStyle(fontSize: 18.0),
                    ),
                  ),
                ),
                LinearProgressIndicatorWithText(progress: 0, text: "?"),
                for (final company in companies.reversed)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(company.name ?? ''),
                        LinearProgressIndicatorWithText(
                          progress: (company.plScore ?? 0).toDouble(),
                          text: "(${company.plScore ?? 0})",
                        ),
                        if (company.description?.isNotEmpty ?? false)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(company.description!),
                          ),
                        ChoiceSection(company.name),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
