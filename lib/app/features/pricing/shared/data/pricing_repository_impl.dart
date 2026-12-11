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
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failures.dart';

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
          ApiFailure(:final exception) => Left(ExceptionMapper.map(exception)),
        };
      });

  @override
  Future<Either<Failure, PriceRule>> savePriceRule({int? id, required PriceRuleDraft draft}) =>
      execute(() async {
        final result = await _remote.savePriceRule(id: id, body: {
          'name': draft.name.trim(), 'code': draft.code.trim(),
          'calculation_method': draft.calculationMethod,
          'percentage': draft.percentage, 'cost_basis': draft.costBasis,
          'priority': draft.priority, 'is_active': draft.isActive,
          'product_type_id': draft.productTypeId, 'category_id': draft.categoryId,
          'brand_id': draft.brandId, 'product_id': draft.productId,
          'price_list_id': draft.priceListId,
        });
        return switch (result) {
          ApiSuccess(:final data) => Right(_priceRule(data)),
          ApiFailure(:final exception) => Left(_writeFailure(exception)),
        };
      });

  @override
  Future<Either<Failure, bool>> hasActiveRuleConflict({int? excludingId, required PriceRuleDraft draft}) =>
      execute(() async {
        final result = await _remote.hasActiveRuleConflict(
          excludingId: excludingId,
          body: {
            'priority': draft.priority, 'price_list_id': draft.priceListId,
            'product_type_id': draft.productTypeId, 'category_id': draft.categoryId,
            'brand_id': draft.brandId, 'product_id': draft.productId,
          },
        );
        return switch (result) {
          ApiSuccess(:final data) => Right(data),
          ApiFailure(:final exception) => Left(ExceptionMapper.map(exception)),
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
            isActive: row['is_active'] as bool? ?? true,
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
      createdAt: DateTime.tryParse(j['created_at']?.toString() ?? ''),
    );
  }

  PriceRule _priceRule(PricingRuleRow row) {
    final j = row.json;
    final labels = <String>[];
    for (final key in ['product_types','categories','brands','products']) {
      final relation = j[key];
      if (relation is Map<String, dynamic>) labels.add((relation['name'] ?? '').toString());
    }
    final list = j['price_lists'] as Map<String, dynamic>?;
    final currency = j['target_currency'] as Map<String, dynamic>?;
    return PriceRule(
      id: int.parse(j['id'].toString()), name: j['name'] as String,
      code: j['code'] as String, calculationMethod: j['calculation_method'] as String,
      percentage: j['percentage'].toString(), costBasis: j['cost_basis'] as String,
      priority: (j['priority'] as num?)?.toInt() ?? 0,
      isActive: j['is_active'] as bool? ?? true,
      productTypeId: _int(j['product_type_id']), categoryId: _int(j['category_id']),
      brandId: _int(j['brand_id']), productId: _int(j['product_id']),
      priceListId: _int(j['price_list_id']), priceListName: list?['name']?.toString(),
      targetCurrencyId: _int(j['target_currency_id']), targetCurrencyCode: currency?['code']?.toString(),
      scopeLabels: labels, createdAt: DateTime.tryParse(j['created_at']?.toString() ?? ''),
    );
  }

  int? _int(dynamic value) => value == null ? null : int.tryParse(value.toString());
}
