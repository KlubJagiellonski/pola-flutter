import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pola_flutter/data/company_choice_repository.dart';
import 'package:pola_flutter/models/company_choice.dart';

class CompanyChoiceSelected {
  const CompanyChoiceSelected(this.company, this.choice);

  final String company;
  final CompanyChoice? choice;
}

class CompanyChoiceState {
  CompanyChoiceState(Map<String, CompanyChoice> choices, {this.failedCompany})
    : choices = Map.unmodifiable(choices);

  final Map<String, CompanyChoice> choices;
  final String? failedCompany;
}

class CompanyChoiceBloc
    extends Bloc<CompanyChoiceSelected, CompanyChoiceState> {
  CompanyChoiceBloc(this._repository)
    : super(CompanyChoiceState(_repository.load())) {
    on<CompanyChoiceSelected>(
      _onSelected,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
  }

  final CompanyChoiceRepository _repository;

  Future<void> _onSelected(
    CompanyChoiceSelected event,
    Emitter<CompanyChoiceState> emit,
  ) async {
    final company = companyKey(event.company);
    if (company.isEmpty) return;
    final current = state.choices[company];
    final next = current == event.choice ? null : event.choice;
    if (!await _repository.save(company, next)) {
      emit(CompanyChoiceState(state.choices, failedCompany: company));
      return;
    }

    final updated = Map.of(state.choices);
    if (next == null) {
      updated.remove(company);
    } else {
      updated[company] = next;
    }
    emit(CompanyChoiceState(updated));
  }
}
