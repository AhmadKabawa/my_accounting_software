import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_wizard_failure_keys.dart';

class ProductSlugConflictFailure extends Failure {
  const ProductSlugConflictFailure()
      : super(messageKey: ProductWizardFailureKeys.slugConflict);
}
