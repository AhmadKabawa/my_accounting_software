import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';

import '../domain/pricing_rule_failures.dart';

Failure mapPricingRuleFailure(AppException exception) {
  if (exception is ApiException && exception.errorCode == 'ERP16') {
    return const PermissionFailure(
      messageKey: PricingRuleFailureKeys.rulePermissionDenied,
    );
  }
  if (exception is ApiException && exception.errorCode == 'ERP22') {
    return PricingRuleServerFailure(exception.message);
  }
  return ExceptionMapper.map(exception);
}
