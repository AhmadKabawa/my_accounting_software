import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failure_keys.dart';

class CurrencyFieldFailure extends Failure {
  const CurrencyFieldFailure(AppKey messageKey, this.fieldErrors)
    : super(messageKey: messageKey);
  final Map<String, AppKey> fieldErrors;
}

class CurrencyDuplicateFailure extends CurrencyFieldFailure {
  const CurrencyDuplicateFailure()
    : super(CurrencyFailureKeys.duplicateCode, const {
        'code': CurrencyFailureKeys.duplicateCode,
      });
}

class CurrencyCountryReferenceFailure extends CurrencyFieldFailure {
  const CurrencyCountryReferenceFailure()
    : super(CurrencyFailureKeys.invalidCountry, const {
        'country_id': CurrencyFailureKeys.invalidCountry,
      });
}

class CurrencyInUseFailure extends Failure {
  const CurrencyInUseFailure()
    : super(messageKey: CurrencyFailureKeys.activePriceListUse);
}

class CurrencyBaseCannotDeactivateFailure extends Failure {
  const CurrencyBaseCannotDeactivateFailure()
    : super(messageKey: CurrencyFailureKeys.baseCannotDeactivate);
}

class CurrencyDeleteForbiddenFailure extends Failure {
  const CurrencyDeleteForbiddenFailure()
    : super(messageKey: CurrencyFailureKeys.noDelete);
}

class CurrencySchemaOutdatedFailure extends Failure {
  const CurrencySchemaOutdatedFailure()
    : super(messageKey: CurrencyFailureKeys.schemaOutdated);
}
