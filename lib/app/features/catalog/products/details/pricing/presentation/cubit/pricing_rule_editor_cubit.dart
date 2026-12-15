import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rules_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';

class PricingRuleEditorState extends Equatable {
  const PricingRuleEditorState({this.saving = false});
  final bool saving;
  @override
  List<Object?> get props => [saving];
}

class PricingRuleEditorCubit extends BaseCubit<PricingRuleEditorState, CrudEditorOutcome> {
  PricingRuleEditorCubit(this._repository) : super(const PricingRuleEditorState());
  final PricingRulesRepository _repository;

  Future<void> save(PricingRuleDraft draft) async {
    if (state.saving) return;
    final validation = validatePricingRuleDraft(draft);
    if (validation != null) {
      emitEffect(CrudEditorFailure(validation));
      return;
    }
    emit(const PricingRuleEditorState(saving: true));
    final result = await _repository.save(draft);
    if (isClosed) return;
    result.fold(
      (failure) => emitEffect(CrudEditorFailure(failure.messageKey)),
      (rule) => emitEffect(CrudEditorSuccess(rule)),
    );
    emit(const PricingRuleEditorState());
  }
}

PricingRulesKeys? validatePricingRuleDraft(PricingRuleDraft draft) {
  if (draft.name.trim().isEmpty) return PricingRulesKeys.nameRequired;
  if (draft.lines.isEmpty) return PricingRulesKeys.lineRequired;
  if (draft.lines.any((line) => line.percentage < 0 || line.percentage > 1000)) {
    return PricingRulesKeys.percentageInvalid;
  }
  if (draft.validFrom != null && draft.validTo != null && !draft.validTo!.isAfter(draft.validFrom!)) {
    return PricingRulesKeys.dateInvalid;
  }
  return null;
}
