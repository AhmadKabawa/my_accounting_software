import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';

class ProductSlugConflictFailure extends Failure {
  const ProductSlugConflictFailure() : super(messageKey: ErrorKeys.conflict);
}
