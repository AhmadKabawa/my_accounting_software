import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/failures/brand_failure_keys.dart';

class BrandDuplicateFailure extends Failure {
  const BrandDuplicateFailure()
    : super(messageKey: BrandFailureKeys.brandAlreadyExists, statusCode: 409);
}

class BrandInactiveDuplicateFailure extends Failure {
  const BrandInactiveDuplicateFailure()
    : super(messageKey: BrandFailureKeys.inactiveDuplicate, statusCode: 409);
}

class BrandInUseFailure extends Failure {
  const BrandInUseFailure()
    : super(messageKey: BrandFailureKeys.brandInUse, statusCode: 409);
}

/// Raised locally (no request is made) when the product count is unknown, so
/// it has no HTTP status.
class BrandUsageUnknownFailure extends Failure {
  const BrandUsageUnknownFailure()
    : super(messageKey: BrandFailureKeys.brandUsageUnknown);
}
