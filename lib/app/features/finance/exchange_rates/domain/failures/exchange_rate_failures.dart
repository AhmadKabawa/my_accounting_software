import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/failures/exchange_rate_failure_keys.dart';

class ExchangeRateFieldFailure extends Failure {
  const ExchangeRateFieldFailure(AppKey messageKey, this.fieldErrors)
    : super(messageKey: messageKey);
  final Map<String, AppKey> fieldErrors;
}

class ExchangeRateDuplicateFailure extends ExchangeRateFieldFailure {
  const ExchangeRateDuplicateFailure()
    : super(ExchangeRateFailureKeys.duplicate, const {
        'rate_date': ExchangeRateFailureKeys.duplicate,
      });
}

class ExchangeRateCurrencyReferenceFailure extends ExchangeRateFieldFailure {
  const ExchangeRateCurrencyReferenceFailure()
    : super(ExchangeRateFailureKeys.invalidCurrency, const {
        'from_currency_id': ExchangeRateFailureKeys.invalidCurrency,
        'to_currency_id': ExchangeRateFailureKeys.invalidCurrency,
      });
}

class ExchangeRateImmutableFailure extends Failure {
  const ExchangeRateImmutableFailure()
    : super(messageKey: ExchangeRateFailureKeys.immutable);
}

class ExchangeRateSchemaOutdatedFailure extends Failure {
  const ExchangeRateSchemaOutdatedFailure()
    : super(messageKey: ExchangeRateFailureKeys.schemaOutdated);
}
