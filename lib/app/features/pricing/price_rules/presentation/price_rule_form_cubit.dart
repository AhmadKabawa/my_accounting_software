import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart' show ValidationFailure;
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_draft_validator.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failures.dart';

enum PriceRuleFormStatus { idle, saving }

sealed class PriceRuleFormEffect { const PriceRuleFormEffect(); }
class PriceRuleSavedEffect extends PriceRuleFormEffect {
  const PriceRuleSavedEffect(this.item);
  final PriceRule item;
}
class PriceRuleSaveFailedEffect extends PriceRuleFormEffect {
  const PriceRuleSaveFailedEffect(this.failure, this.field);
  final Failure failure;
  final String? field;
}

class PriceRuleFormCubit extends BaseCubit<PriceRuleFormStatus, PriceRuleFormEffect> {
  PriceRuleFormCubit(this._repository) : super(PriceRuleFormStatus.idle);
  final PricingRepository _repository;

  Future<void> save({int? id, required PriceRuleDraft draft}) async {
    if (state == PriceRuleFormStatus.saving || isClosed) return;
    final errors = PricingDraftValidator.priceRule(draft);
    if (errors.isNotEmpty) {
      final first = errors.entries.first;
      emitEffect(PriceRuleSaveFailedEffect(ValidationFailure(messageKey: first.value), first.key));
      return;
    }
    emit(PriceRuleFormStatus.saving);
    final result = await _repository.savePriceRule(id: id, draft: draft);
    if (isClosed) return;
    result.fold(
      (failure) => emitEffect(PriceRuleSaveFailedEffect(
        failure, failure is PricingDuplicateFailure ? 'code' :
          failure is PricingReferenceFailure ? failure.field : null,
      )),
      (item) => emitEffect(PriceRuleSavedEffect(item)),
    );
    if (!isClosed) emit(PriceRuleFormStatus.idle);
  }
}
