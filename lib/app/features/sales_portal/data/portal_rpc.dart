import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../domain/portal_common.dart';
import 'portal_endpoints.dart';

typedef PortalJson = Map<String, dynamic>;

int portalInt(Object? v) => int.parse(v.toString());
int? optionalInt(Object? v) => v == null ? null : portalInt(v);
List<PortalJson> portalRows(Object? v) => (v as List).cast<PortalJson>();

final class PortalRpc {
  const PortalRpc(this.api);
  final IApiClient api;

  Future<Either<Failure, T>> call<T>(
    String name,
    PortalJson params,
    T Function(PortalJson) decode,
  ) async {
    final response = await api.post<T>(
      PortalEndpoints.rpc(name),
      data: params,
      fromJson: decode,
    );
    return response.when<Either<Failure, T>>(
      success: (value) => Right(value),
      failure: (error) {
        if (error is ApiException && error.errorCode == 'ERP22') {
          final key = error.details
              ?.replaceFirst('reason=', '')
              .replaceAll('_', '')
              .toLowerCase();
          final reason = PortalReason.values.firstWhere(
            (r) => r.name.toLowerCase() == key,
            orElse: () => PortalReason.unknown,
          );
          return Left(PortalRuleFailure(reason));
        }
        return Left(ExceptionMapper.map(error));
      },
    );
  }
}
