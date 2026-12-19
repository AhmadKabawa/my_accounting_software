import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/failures/exchange_rate_failures.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/create_exchange_rate_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';

enum ExchangeRateFormStatus { idle, saving }

sealed class ExchangeRateFormEffect {
  const ExchangeRateFormEffect();
}

class ExchangeRateSavedEffect extends ExchangeRateFormEffect {
  const ExchangeRateSavedEffect(this.id);
  final int id;
}

class ExchangeRateSaveFailedEffect extends ExchangeRateFormEffect {
  const ExchangeRateSaveFailedEffect(
    this.messageKey, {
    this.fieldErrors = const {},
  });
  final AppKey messageKey;
  final Map<String, AppKey> fieldErrors;
}

class ExchangeRateFormCubit
    extends BaseCubit<ExchangeRateFormStatus, ExchangeRateFormEffect> {
  ExchangeRateFormCubit({
    required CreateExchangeRateUseCase createRate,
    required FlashMessages flashMessages,
  }) : _create = createRate,
       _flash = flashMessages,
       super(ExchangeRateFormStatus.idle);
  final CreateExchangeRateUseCase _create;
  final FlashMessages _flash;
  Future<void> save(ExchangeRateDraft draft) async {
    if (state == ExchangeRateFormStatus.saving || isClosed) return;
    emit(ExchangeRateFormStatus.saving);
    final r = await _create(draft);
    if (isClosed) return;
    r.fold(
      (f) {
        final fields = f is ExchangeRateFieldFailure
            ? f.fieldErrors
            : <String, AppKey>{};
        emitEffect(
          ExchangeRateSaveFailedEffect(f.messageKey, fieldErrors: fields),
        );
      },
      (rate) {
        emitEffect(ExchangeRateSavedEffect(rate.id));
        _flash.post(ExchangeRatesKeys.saved, MessageType.success);
      },
    );
    if (!isClosed) emit(ExchangeRateFormStatus.idle);
  }
}
