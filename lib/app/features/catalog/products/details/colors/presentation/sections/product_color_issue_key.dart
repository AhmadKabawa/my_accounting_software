import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_validator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';

AppKey productColorIssueKey(ProductColorIssueCode code) => switch (code) {
  ProductColorIssueCode.emptyName => ProductColorsKeys.nameRequired,
  ProductColorIssueCode.missingReferenceColor =>
    ProductColorsKeys.referenceRequired,
  ProductColorIssueCode.emptyParts => ProductColorsKeys.partRequired,
  ProductColorIssueCode.unnamedPart => ProductColorsKeys.partNameRequired,
  ProductColorIssueCode.duplicatePartName =>
    ProductColorsKeys.partNameDuplicate,
  ProductColorIssueCode.emptyComponents => ProductColorsKeys.componentRequired,
  ProductColorIssueCode.invalidPercentage =>
    ProductColorsKeys.percentageInvalid,
  ProductColorIssueCode.percentagesDoNotTotalOneHundred =>
    ProductColorsKeys.percentageTotalInvalid,
  ProductColorIssueCode.duplicateComponent =>
    ProductColorsKeys.componentDuplicate,
  ProductColorIssueCode.inactiveColor => ProductColorsKeys.inactiveColor,
  ProductColorIssueCode.multiplePrimaryComponents =>
    ProductColorsKeys.primaryInvalid,
};
