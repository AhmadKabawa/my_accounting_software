import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_draft_validator.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failures.dart';

enum PriceListFormStatus { idle, saving }

sealed class PriceListFormEffect {
  const PriceListFormEffect();
}

class PriceListSavedEffect extends PriceListFormEffect {
  const PriceListSavedEffect(this.item);
  final PriceList item;
}

class PriceListSaveFailedEffect extends PriceListFormEffect {
  const PriceListSaveFailedEffect(this.failure, this.field);
  final Failure failure;
  final String? field;
}

class PriceListFormCubit
    extends BaseCubit<PriceListFormStatus, PriceListFormEffect> {
  PriceListFormCubit(this._repository) : super(PriceListFormStatus.idle);
  final PricingRepository _repository;

  Future<void> save({int? id, required PriceListDraft draft}) async {
    if (state == PriceListFormStatus.saving || isClosed) return;
    final errors = PricingDraftValidator.priceList(draft);
    if (errors.isNotEmpty) {
      final first = errors.entries.first;
      emitEffect(
        PriceListSaveFailedEffect(
          ValidationFailure(messageKey: first.value),
          first.key,
        ),
      );
      return;
    }
    emit(PriceListFormStatus.saving);
    final result = await _repository.savePriceList(id: id, draft: draft);
    if (isClosed) return;
    result.fold(
      (failure) => emitEffect(
        PriceListSaveFailedEffect(
          failure,
          failure is PricingDuplicateFailure
              ? 'code'
              : failure is PricingReferenceFailure
              ? 'currency'
              : null,
        ),
      ),
      (item) => emitEffect(PriceListSavedEffect(item)),
    );
    if (!isClosed) emit(PriceListFormStatus.idle);
  }
}
