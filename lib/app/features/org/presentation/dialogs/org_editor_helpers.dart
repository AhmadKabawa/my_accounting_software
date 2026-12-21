import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor_config.dart';
import 'package:accounting_software/app/features/org/domain/org_failure_keys.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';

OrgKeys warehouseTypeLabel(WarehouseType type) => switch (type) {
  WarehouseType.general => OrgKeys.general,
  WarehouseType.shopFloor => OrgKeys.shopFloor,
  WarehouseType.central => OrgKeys.central,
  WarehouseType.returns => OrgKeys.returns,
  WarehouseType.damaged => OrgKeys.damaged,
};

String? validateOrgText(
  BuildContext context,
  String? input,
  int limit, {
  bool mandatory = true,
}) {
  final value = input?.trim() ?? '';
  if (mandatory && value.isEmpty) {
    return OrgKeys.required.tr(context: context);
  }
  if (value.length > limit) return OrgKeys.invalidLength.tr(context: context);
  return null;
}

EntityEditorFailure orgEditorFailure(Failure failure) => EntityEditorFailure(
  failure.messageKey,
  fieldErrors: {
    if (failure.messageKey == OrgFailureKeys.duplicateCode)
      'code': OrgFailureKeys.duplicateCode,
  },
);

String? orgFieldValidation(
  BuildContext context,
  EntityEditorScope scope,
  String? value,
  int max,
) =>
    scope.fieldErrorFor('code')?.tr(context: context) ??
    validateOrgText(context, value, max);
