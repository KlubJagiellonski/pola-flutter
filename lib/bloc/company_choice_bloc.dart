import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/data/company_choice_repository.dart';
import 'package:pola_flutter/models/company_choice.dart';

class CompanyChoiceSelected {
  const CompanyChoiceSelected(this.company, this.choice);

  final String company;
  final CompanyChoice? choice;
}

class CompanyChoiceState {
  const CompanyChoiceState({this.company, this.saveFailed = false});

  final String? company;
  final bool saveFailed;
}

class CompanyChoiceBloc
    extends Bloc<CompanyChoiceSelected, CompanyChoiceState> {
  CompanyChoiceBloc(this._repository) : super(const CompanyChoiceState()) {
    on<CompanyChoiceSelected>(
      _onSelected,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
  }

  final CompanyChoiceRepository _repository;

  CompanyChoice? choiceFor(String company) => _repository.load(company);

  Future<void> _onSelected(
    CompanyChoiceSelected event,
    Emitter<CompanyChoiceState> emit,
  ) async {
    final company = companyKey(event.company);
    if (company.isEmpty) return;
    final current = choiceFor(company);
    final next = current == event.choice ? null : event.choice;
    final saved = await _repository.save(company, next);
    emit(CompanyChoiceState(company: company, saveFailed: !saved));
  }
}
