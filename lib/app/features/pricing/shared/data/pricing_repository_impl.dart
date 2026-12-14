import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failures.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PricingRepositoryImpl with RepositoryExecutor implements PricingRepository {
  const PricingRepositoryImpl(this._remote);
  final PricingRemoteDataSource _remote;

  @override
  Future<Either<Failure, PagedResult<PriceList>>> getPriceLists(PriceListQuery query) =>
      execute(() async {
        final result = await _remote.getPriceLists(query);
        return switch (result) {
          ApiSuccess(:final data) => Right(PagedResult(
            items: data.items.map(_priceList).toList(), totalCount: data.totalCount,
            currentPage: data.currentPage, totalPages: data.totalPages)),
          ApiFailure(:final exception) => Left(ExceptionMapper.map(exception)),
        };
      });

  @override
  Future<Either<Failure, PriceList>> savePriceList({int? id, required PriceListDraft draft}) =>
      execute(() async {
        final result = await _remote.savePriceList(id: id, body: {
          'name': draft.name.trim(), 'code': draft.code.trim(),
          'currency_id': draft.currencyId, 'price_type': draft.priceType,
          'is_active': draft.isActive,
        });
        return switch (result) {
          ApiSuccess(:final data) => Right(_priceList(data)),
          ApiFailure(:final exception) => Left(_writeFailure(exception)),
        };
      });

  @override
  Future<Either<Failure, Unit>> setPriceListActive(int id, bool active) =>
      _unit(() => _remote.setPriceListActive(id, active));

  @override
  Future<Either<Failure, Unit>> setDefaultPriceList(int id) =>
      _unit(() => _remote.setDefaultPriceList(id));

  @override
  Future<Either<Failure, bool>> canChangePriceListCurrency(int id) => execute(() async {
    final result = await _remote.hasPriceListReferences(id);
    return switch (result) {
      ApiSuccess(:final data) => Right(!data),
      ApiFailure(:final exception) => Left(ExceptionMapper.map(exception)),
    };
  });

  @override
  Future<Either<Failure, PagedResult<PriceRule>>> getPriceRules(PriceRuleQuery query) =>
      execute(() async {
        final result = await _remote.getPriceRules(query);
        return switch (result) {
          ApiSuccess(:final data) => Right(PagedResult(
            items: data.items.map(_priceRule).toList(), totalCount: data.totalCount,
            currentPage: data.currentPage, totalPages: data.totalPages)),
          ApiFailure(:final exception) => Left(_pricingRuleFailure(exception)),
        };
      });

  @override
  Future<Either<Failure, PriceRule>> getPriceRuleDetail(int id) => execute(() async {
    final result = await _remote.getPriceRuleDetail(id);
    return switch (result) {
      ApiSuccess(:final data) => Right(_priceRule(data)),
      ApiFailure(:final exception) => Left(_pricingRuleFailure(exception)),
    };
  });

  @override
  Future<Either<Failure, PriceRule>> savePriceRule({int? id, required PriceRuleDraft draft}) =>
      execute(() async {
        final target = draft.productId != null
            ? {'target_type': 'product', 'target_id': draft.productId}
            : draft.categoryId != null
                ? {'target_type': 'category', 'target_id': draft.categoryId}
                : draft.brandId != null
                    ? {'target_type': 'brand', 'target_id': draft.brandId}
                    : draft.tagId != null
                        ? {'target_type': 'tag', 'target_id': draft.tagId}
                        : draft.productTypeId != null
                            ? {'target_type': 'product_type', 'target_id': draft.productTypeId}
                            : null;
        final result = await _remote.savePriceRule(id: id, body: {
          'name': draft.name.trim(),
          'code': draft.code.trim(),
          'status': draft.isActive ? 'active' : draft.status,
          'priority': draft.priority,
          'lines': draft.priceListId == null ? <Map<String, dynamic>>[] : [
            {
              'price_list_id': draft.priceListId,
              'calculation_method': draft.calculationMethod,
              'percentage': draft.percentage,
              'cost_basis': draft.costBasis,
              'rounding_increment': draft.roundingIncrement,
              'is_active': draft.lineIsActive,
            },
          ],
          'targets': target == null ? <Map<String, dynamic>>[] : [target],
        });
        return switch (result) {
          ApiSuccess(:final data) => Right(_priceRule(data)),
          ApiFailure(:final exception) => Left(_writeFailure(exception)),
        };
      });

  @override
  Future<Either<Failure, Unit>> setPriceRuleActive(int id, bool active) =>
      _unit(() => _remote.setPriceRuleActive(id, active));
  @override
  Future<Either<Failure, Unit>> deletePriceRule(int id) =>
      _unit(() => _remote.deletePriceRule(id));

  @override
  Future<Either<Failure, List<PricingLookupOption>>> getLookup(String table, {String search = ''}) =>
      execute(() async {
        final result = await _remote.getLookup(table, search: search);
        return switch (result) {
          ApiSuccess(:final data) => Right(data.map((row) => PricingLookupOption(
            id: int.parse(row['id'].toString()),
            label: (row['name'] ?? row['code'] ?? '').toString(),
            code: (row['code'] ?? row['model_code'] ?? row['slug'])?.toString(),
            isActive: row['is_active'] as bool? ?? (row['status'] == null || row['status'] == 'active'),
            roundingIncrement: (row['currencies'] as Map<String, dynamic>?)?['rounding_increment']?.toString(),
            decimalPlaces: int.tryParse(((row['currencies'] as Map<String, dynamic>?)?['decimal_places'] ?? '').toString()),
          )).toList()),
          ApiFailure(:final exception) => Left(ExceptionMapper.map(exception)),
        };
      });

  Future<Either<Failure, Unit>> _unit(Future<ApiResult<Unit>> Function() action) =>
      execute(() async {
        final result = await action();
        return switch (result) {
          ApiSuccess() => const Right(unit),
          ApiFailure(:final exception) => Left(_writeFailure(exception)),
        };
      });

  Failure _writeFailure(AppException exception) {
    if (exception is ApiException && exception.errorCode == 'ERP16') {
      return const PermissionFailure(messageKey: PricingKeys.rulePermissionDenied);
    }
    if (exception is ApiException && exception.errorCode == 'ERP22') {
      return PricingRuleServerFailure(exception.message);
    }
    if (exception is ApiException && exception.errorCode == '23505') {
      return const PricingDuplicateFailure();
    }
    if (exception is ApiException && exception.errorCode == '23503') {
      final details = '${exception.details ?? ''} ${exception.message}';
      final field = details.contains('price_list_id') ? 'priceList' :
          details.contains('target_currency_id') || details.contains('currency_id') || details.contains('price_list_currency_in_use') ? 'currency' : 'scope';
      return PricingReferenceFailure(field);
    }
    return ExceptionMapper.map(exception);
  }

  PriceList _priceList(PricingListRow row) {
    final j = row.json, currency = j['currencies'] as Map<String, dynamic>? ?? {};
    return PriceList(
      id: int.parse(j['id'].toString()), name: j['name'] as String,
      code: j['code'] as String, currencyId: int.parse(j['currency_id'].toString()),
      currencyCode: (currency['code'] ?? '').toString(),
      currencyName: (currency['name'] ?? '').toString(),
      priceType: j['price_type'] as String,
      isDefault: j['is_default'] as bool? ?? false,
      isActive: j['is_active'] as bool? ?? true,
      updatedAt: DateTime.tryParse(j['updated_at']?.toString() ?? ''),
    );
  }

  PriceRule _priceRule(PricingRuleRow row) {
    final root = row.json;
    final rule = root['rule'] is Map<String, dynamic>
        ? root['rule'] as Map<String, dynamic>
        : root;
    final lines = (root['lines'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final targets = (root['targets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final line = lines.isEmpty ? <String, dynamic>{} : lines.first;
    final target = targets.isEmpty ? <String, dynamic>{} : targets.first;
    final targetType = target['target_type']?.toString();
    final targetId = _int(target['target_id']);
    final summary = rule['targets_summary'] as Map<String, dynamic>? ?? const {};
    final labels = targets
        .map((item) => item['target_name']?.toString() ?? item['target_type']?.toString() ?? '')
        .where((label) => label.isNotEmpty)
        .toList();
    if (labels.isEmpty && summary.isNotEmpty) {
      labels.addAll(summary.entries.map((entry) => '${entry.key} (${entry.value})'));
    }
    final listIds = (rule['price_list_ids'] as List<dynamic>? ?? const [])
        .map((value) => _int(value))
        .whereType<int>()
        .toList();
    if (listIds.isEmpty && line['price_list_id'] != null) {
      listIds.add(_int(line['price_list_id'])!);
    }
    final status = (rule['status'] ??
        (rule['is_active'] == true ? 'active' : 'disabled')).toString();
    return PriceRule(
      id: int.parse((rule['id'] ?? rule['rule_id']).toString()),
      name: (rule['name'] ?? '').toString(),
      code: (rule['code'] ?? '').toString(),
      calculationMethod: (line['calculation_method'] ?? 'markup').toString(),
      percentage: (line['percentage'] ?? '').toString(),
      costBasis: (line['cost_basis'] ?? 'last_purchase').toString(),
      priority: (rule['priority'] as num?)?.toInt() ?? 0,
      isActive: status == 'active',
      productTypeId: targetType == 'product_type' ? targetId : null,
      categoryId: targetType == 'category' ? targetId : null,
      brandId: targetType == 'brand' ? targetId : null,
      productId: targetType == 'product' ? targetId : null,
      tagId: targetType == 'tag' ? targetId : null,
      priceListId: _int(line['price_list_id']) ?? (listIds.isEmpty ? null : listIds.first),
      priceListName: line['price_list_code']?.toString(),
      targetCurrencyId: null,
      targetCurrencyCode: null,
      scopeLabels: labels,
      updatedAt: DateTime.tryParse(rule['updated_at']?.toString() ?? ''),
      linesCount: (rule['lines_count'] as num?)?.toInt() ?? lines.length,
      targetsCount: (rule['targets_count'] as num?)?.toInt() ?? targets.length,
      priceListIds: listIds,
      isSystem: rule['is_system'] == true,
      isForced: rule['is_forced'] == true,
      notes: rule['notes']?.toString(),
      targetsSummary: summary.map((key, value) => MapEntry(key, (value as num).toInt())),
      validFrom: DateTime.tryParse(rule['valid_from']?.toString() ?? ''),
      validTo: DateTime.tryParse(rule['valid_to']?.toString() ?? ''),
      status: status,
      roundingIncrement: line['rounding_increment']?.toString(),
      lineIsActive: line['is_active'] as bool? ?? true,
    );
  }

  int? _int(dynamic value) => value == null ? null : int.tryParse(value.toString());
  @override
  Future<Either<Failure, PagedResult<PricingRuleSummary>>> listPricingRules({String? status, int? priceListId, String? search, int limit = 100, int offset = 0}) => execute(() async {
    final result = await _remote.listPricingRules(status: status, priceListId: priceListId, search: search, limit: limit, offset: offset);
    return switch (result) {
      ApiSuccess(:final data) => Right(PagedResult(items: data.items, totalCount: data.totalCount, currentPage: data.currentPage, totalPages: data.totalPages)),
      ApiFailure(:final exception) => Left(_pricingRuleFailure(exception)),
    };
  });

  @override
  Future<Either<Failure, PricingRule>> getPricingRule(int id) => execute(() async {
    final result = await _remote.getPricingRule(id);
    return switch (result) {
      ApiSuccess(:final data) => Right(data),
      ApiFailure(:final exception) => Left(_pricingRuleFailure(exception)),
    };
  });

  @override
  Future<Either<Failure, PricingRule>> savePricingRule(PricingRule rule) => execute(() async {
    final result = await _remote.savePricingRule(rule);
    return switch (result) {
      ApiSuccess(:final data) => Right(data),
      ApiFailure(:final exception) => Left(_pricingRuleFailure(exception)),
    };
  });

  @override
  Future<Either<Failure, PricingRule>> setPricingRuleStatus(int id, String status) => execute(() async {
    final result = await _remote.setPricingRuleStatus(id, status);
    return switch (result) {
      ApiSuccess(:final data) => Right(data),
      ApiFailure(:final exception) => Left(_pricingRuleFailure(exception)),
    };
  });

  @override
  Future<Either<Failure, Unit>> deletePricingRuleV2(int id) => execute(() async {
    final result = await _remote.deletePricingRule(id);
    return switch (result) {
      ApiSuccess() => const Right(unit),
      ApiFailure(:final exception) => Left(_pricingRuleFailure(exception)),
    };
  });

  @override
  Future<Either<Failure, List<PricingRulePriceList>>> getActivePricingRuleLists() => execute(() async {
    final result = await _remote.getActivePricingRuleLists();
    return switch (result) {
      ApiSuccess(:final data) => Right(data),
      ApiFailure(:final exception) => Left(_pricingRuleFailure(exception)),
    };
  });

  Failure _pricingRuleFailure(AppException exception) {
    if (exception is ApiException && exception.errorCode == 'ERP16') {
      return const PermissionFailure(messageKey: PricingKeys.rulePermissionDenied);
    }
    if (exception is ApiException && exception.errorCode == 'ERP22') {
      return PricingRuleServerFailure(exception.message);
    }
    return ExceptionMapper.map(exception);
  }

}
