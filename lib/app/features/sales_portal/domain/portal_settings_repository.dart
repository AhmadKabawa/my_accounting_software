import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';

import 'portal_settings_models.dart';

abstract interface class PortalSettingsRepository {
  Future<Either<Failure, PortalSettings>> settings(int branchId);
  Future<Either<Failure, PortalSettings>> save(
    int branchId,
    PortalSettingsValues values, {
    String? expectedUpdatedAt,
    PortalSettingsValues? original,
  });
}
