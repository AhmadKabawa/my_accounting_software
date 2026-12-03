import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';

class ProductSlugConflictFailure extends Failure {
  const ProductSlugConflictFailure()
      : super(messageKey: ProductWizardKeys.slugConflict);

  @override
  List<Object?> get props => [...super.props];
}
