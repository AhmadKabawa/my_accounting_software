import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failures.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/create_currency_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/update_currency_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';

enum CurrencyFormStatus { idle, saving }

sealed class CurrencyFormEffect {
  const CurrencyFormEffect();
}

class CurrencySavedEffect extends CurrencyFormEffect {
  const CurrencySavedEffect(this.id);
  final int id;
}

class CurrencySaveFailedEffect extends CurrencyFormEffect {
  const CurrencySaveFailedEffect(
    this.messageKey, {
    this.fieldErrors = const {},
  });
  final AppKey messageKey;
  final Map<String, AppKey> fieldErrors;
}

class CurrencyFormCubit
    extends BaseCubit<CurrencyFormStatus, CurrencyFormEffect> {
  CurrencyFormCubit({
    required CreateCurrencyUseCase createCurrency,
    required UpdateCurrencyUseCase updateCurrency,
    required FlashMessages flashMessages,
  }) : _create = createCurrency,
       _update = updateCurrency,
       _flash = flashMessages,
       super(CurrencyFormStatus.idle);
  final CreateCurrencyUseCase _create;
  final UpdateCurrencyUseCase _update;
  final FlashMessages _flash;
  Future<void> save({required CurrencyDraft draft, int? id}) async {
    if (state == CurrencyFormStatus.saving || isClosed) return;
    emit(CurrencyFormStatus.saving);
    final result = id == null
        ? await _create(draft)
        : await _update(UpdateCurrencyParams(id: id, draft: draft));
    if (isClosed) return;
    result.fold(
      (f) {
        final fields = f is CurrencyFieldFailure
            ? f.fieldErrors
            : <String, AppKey>{};
        emitEffect(CurrencySaveFailedEffect(f.messageKey, fieldErrors: fields));
      },
      (currency) {
        emitEffect(CurrencySavedEffect(currency.id));
        _flash.post(CurrenciesKeys.saved, MessageType.success);
      },
    );
    if (!isClosed) emit(CurrencyFormStatus.idle);
  }
}
