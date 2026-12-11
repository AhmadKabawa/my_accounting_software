import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
class CurrencyFieldFailure extends Failure { const CurrencyFieldFailure(AppKey messageKey,this.fieldErrors):super(messageKey:messageKey); final Map<String,AppKey> fieldErrors; }
class CurrencyDuplicateFailure extends CurrencyFieldFailure { const CurrencyDuplicateFailure():super(CurrenciesKeys.duplicateCode,{'code':CurrenciesKeys.duplicateCode}); }
class CurrencyCountryReferenceFailure extends CurrencyFieldFailure { const CurrencyCountryReferenceFailure():super(CurrenciesKeys.invalidCountry,{'country_id':CurrenciesKeys.invalidCountry}); }
class CurrencyInUseFailure extends Failure { const CurrencyInUseFailure():super(messageKey:CurrenciesKeys.activePriceListUse); }
class CurrencyBaseCannotDeactivateFailure extends Failure { const CurrencyBaseCannotDeactivateFailure():super(messageKey:CurrenciesKeys.baseCannotDeactivate); }
}
class CurrencyDeleteForbiddenFailure extends Failure { const CurrencyDeleteForbiddenFailure():super(messageKey:CurrenciesKeys.noDelete); }
