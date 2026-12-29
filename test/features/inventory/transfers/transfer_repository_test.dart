import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/transfers/data/transfer_repository.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/stock_transfer.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'transfer_domain_test.dart';

class _Api extends Fake implements IApiClient {
  final requests = <(String, Object?)>[];
  ApiException? error;

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    requests.add((path.toStringPath(), data));
    if (error case final failure?) return ApiFailure(failure);
    if (path.toStringPath().endsWith('/save_stock_transfer_draft')) {
      return ApiSuccess(fromJson!({'id': 8}));
    }
    // Match the shared Dio client: lifecycle RPCs have an empty body.
    if (T == Unit) return ApiSuccess(unit as T);
    return ApiFailure(
      ApiException.unknown(serverMessage: 'Unexpected empty response'),
    );
  }

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    requests.add((path.toStringPath(), queryParameters));
    return ApiSuccess(fromJsonList!([]));
  }
}

void main() {
  test('ERP22 transfer version conflict reads the detail field', () {
    expect(
      TransferRepository.mapError(
        ApiException.erp(
          errorCode: 'ERP22',
          serverMessage: 'TRANSFER_VERSION_CONFLICT',
          details: 'TRANSFER_VERSION_CONFLICT',
        ),
      ).messageKey,
      TransferKeys.versionConflict,
    );
    expect(
      TransferRepository.mapError(
        ApiException.erp(
          errorCode: 'ERP22',
          serverMessage: 'TRANSFER_VERSION_CONFLICT',
        ),
      ).messageKey,
      TransferKeys.invalidData,
    );
  });
  test('PGRST202 cannot cause fragmented writes', () async {
    final api = _Api()..error = ApiException.notFound(errorCode: 'PGRST202');
    final repo = TransferRepository(api, CountRepository(api));
    final draft = TransferDraft(uuid: 'uuid', from: 1, to: 2)..scan(1);
    final result = await repo.save(draft, fixtureScope());
    expect(
      result.fold((f) => f.messageKey, (_) => null),
      TransferKeys.saveUnavailable,
    );
    expect(api.requests.single.$1, '/rest/v1/rpc/save_stock_transfer_draft');
  });

  test('timeout reads UUID and never replays automatically', () async {
    final api = _Api()..error = ApiException.timeout();
    final repo = TransferRepository(api, CountRepository(api));
    final draft = TransferDraft(uuid: 'uuid', from: 1, to: 2)..scan(1);
    final result = await repo.save(draft, fixtureScope());
    expect(result.fold((f) => f, (_) => null), isA<TransferUncertain>());
    expect(api.requests.map((r) => r.$1), [
      '/rest/v1/rpc/save_stock_transfer_draft',
      '/rest/v1/stock_transfers',
    ]);
    expect(api.requests.last.$2, containsPair('uuid', 'eq.uuid'));
  });

  test('ship and receive use exactly the requested RPC and body', () async {
    final api = _Api();
    final repo = TransferRepository(api, CountRepository(api));
    final lines = [line(1)];
    final shipment = Shipment(lines);
    final receipt = Receipt(lines);
    expect(
      (await repo.transition(
        transfer(TransferStatus.approved),
        fixtureScope(),
        TransferAction.ship,
        lines,
        shipment: shipment,
      )).isRight(),
      isTrue,
    );
    expect(
      (await repo.transition(
        transfer(TransferStatus.inTransit),
        fixtureScope(receiver: true),
        TransferAction.receive,
        lines,
        receipt: receipt,
      )).isRight(),
      isTrue,
    );
    expect(api.requests.map((r) => r.$1), [
      '/rest/v1/rpc/ship_transfer',
      '/rest/v1/rpc/receive_transfer',
    ]);
    expect(api.requests[0].$2, {
      'p_transfer_id': 8,
      'p_items': shipment.payload(),
    });
    expect(api.requests[1].$2, {
      'p_transfer_id': 8,
      'p_items': receipt.payload(),
    });
  });

  test(
    'transition timeout reads document once and never replays RPC',
    () async {
      final api = _Api()..error = ApiException.timeout();
      final repo = TransferRepository(api, CountRepository(api));
      final lines = [line(1)];
      final result = await repo.transition(
        transfer(TransferStatus.approved),
        fixtureScope(),
        TransferAction.ship,
        lines,
        shipment: Shipment(lines),
      );
      expect(
        result.fold((failure) => failure, (_) => null),
        isA<TransferUncertain>(),
      );
      expect(api.requests.map((r) => r.$1), [
        '/rest/v1/rpc/ship_transfer',
        '/rest/v1/stock_transfers',
      ]);
      expect(api.requests.last.$2, containsPair('id', 'eq.8'));
    },
  );

  test(
    'ERP codes mapped to specific localized keys; no cost read without permission',
    () async {
      final api = _Api();
      final repo = TransferRepository(api, CountRepository(api));
      expect((await repo.costs(8, fixtureScope())).isLeft(), isTrue);
      expect(api.requests, isEmpty);
      for (final entry in {
        'ERP01': TransferKeys.locked,
        'ERP02': TransferKeys.invalidState,
        'ERP04': TransferKeys.insufficient,
        'ERP16': TransferKeys.warehouseDenied,
        'ERP22': TransferKeys.invalidData,
      }.entries) {
        expect(
          TransferRepository.mapError(
            ApiException.erp(errorCode: entry.key),
          ).messageKey,
          entry.value,
        );
      }
    },
  );
}
