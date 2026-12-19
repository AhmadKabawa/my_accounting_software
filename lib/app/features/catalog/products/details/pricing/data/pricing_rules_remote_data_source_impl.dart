import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/pricing_rules_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/pricing_rules_remote_data_source.dart';

class PricingRulesRemoteDataSourceImpl implements PricingRulesRemoteDataSource {
  const PricingRulesRemoteDataSourceImpl(this._apiClient);

  final IApiClient _apiClient;

  static const int _maxRulesPerLoad = 500;

  @override
  Future<ApiResult<List<PricingRule>>> list() =>
      _apiClient.post<List<PricingRule>>(
        PricingRulesEndpoints.listDetails,
        data: const {
          'p_status': null,
          'p_price_list_id': null,
          'p_search': null,
          'p_limit': _maxRulesPerLoad,
          'p_offset': 0,
        },
        fromJsonList: (json) {
          final rows = json;
          return rows
              .map((row) => _parseDetail(_asMap(row, 'rule detail')))
              .toList(growable: false);
        },
        requiresAuth: true,
      );

  @override
  Future<ApiResult<PricingRule>> get(int id) => _apiClient.post<PricingRule>(
    PricingRulesEndpoints.detail,
    data: {'p_rule_id': id},
    fromJson: _parseDetail,
    requiresAuth: true,
  );

  @override
  Future<ApiResult<PricingRule>> save(PricingRuleDraft draft) =>
      _apiClient.post<PricingRule>(
        PricingRulesEndpoints.save,
        data: {'p_rule': _draftPayload(draft)},
        fromJson: _parseDetail,
        requiresAuth: true,
      );

  @override
  Future<ApiResult<PricingRule>> setStatus(int id, String status) =>
      _apiClient.post<PricingRule>(
        PricingRulesEndpoints.setStatus,
        data: {'p_rule_id': id, 'p_status': status},
        fromJson: _parseDetail,
        requiresAuth: true,
      );

  @override
  Future<ApiResult<Map<String, dynamic>>> delete(int id) =>
      _apiClient.post<Map<String, dynamic>>(
        PricingRulesEndpoints.delete,
        data: {'p_rule_id': id},
        fromJson: (json) => json,
        requiresAuth: true,
      );

  static Map<String, dynamic> _draftPayload(PricingRuleDraft draft) => {
    if (draft.id != null) 'id': draft.id,
    'name': draft.name.trim(),
    'code': draft.code.trim(),
    'status': draft.status,
    'priority': draft.priority,
    'is_forced': draft.isForced,
    'valid_from': draft.validFrom?.toUtc().toIso8601String(),
    'valid_to': draft.validTo?.toUtc().toIso8601String(),
    'notes': _nullableTrim(draft.notes),
    'lines': [
      for (final line in draft.lines)
        {
          'price_list_id': line.priceListId,
          'calculation_method': line.calculationMethod,
          'percentage': line.percentage,
          'cost_basis': line.costBasis,
          'rounding_increment': line.roundingIncrement,
          'is_active': line.isActive,
        },
    ],
    'targets': [
      for (final target in draft.targets)
        {'target_type': target.targetType, 'target_id': target.targetId},
    ],
  };

  static PricingRule _parseDetail(Map<String, dynamic> json) {
    final rule = _asMap(json['rule'], 'rule');
    final lines = _asList(json['lines'], 'lines')
        .map((value) {
          final row = _asMap(value, 'line');
          final priceListId = _asInt(row['price_list_id'], 'price_list_id');
          return PricingRuleLine(
            id: _optionalInt(row['id']),
            priceListId: priceListId,
            priceListName: _asString(
              row['price_list_name'] ??
                  row['price_list_code'] ??
                  priceListId.toString(),
              'price_list_name',
            ),
            calculationMethod: _asString(
              row['calculation_method'] ?? 'markup',
              'calculation_method',
            ),
            percentage: _asNum(row['percentage'] ?? 0, 'percentage'),
            costBasis: _asString(
              row['cost_basis'] ?? 'last_purchase',
              'cost_basis',
            ),
            roundingIncrement: _optionalNum(row['rounding_increment']),
            isActive: row['is_active'] is bool
                ? row['is_active'] as bool
                : true,
          );
        })
        .toList(growable: false);
    final targets = _asList(json['targets'], 'targets')
        .map((value) {
          final row = _asMap(value, 'target');
          final type = _asString(row['target_type'], 'target_type');
          final id = _asInt(row['target_id'], 'target_id');
          return PricingRuleTarget(
            id: _optionalInt(row['id']),
            targetType: type,
            targetId: id,
            targetName: _asString(
              row['target_name'] ?? '$type #$id',
              'target_name',
            ),
          );
        })
        .toList(growable: false);

    return PricingRule(
      id: _asInt(rule['id'], 'id'),
      name: _asString(rule['name'], 'name'),
      code: _asString(rule['code'], 'code'),
      status: _asString(rule['status'], 'status'),
      priority: _asInt(rule['priority'] ?? 0, 'priority'),
      isForced: rule['is_forced'] == true,
      isSystem: rule['is_system'] == true,
      validFrom: _optionalDateTime(rule['valid_from']),
      validTo: _optionalDateTime(rule['valid_to']),
      notes: rule['notes'] as String?,
      lines: lines,
      targets: targets,
    );
  }

  static Map<String, dynamic> _asMap(Object? value, String field) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map)
      return value.map((key, item) => MapEntry(key.toString(), item));
    throw FormatException('Invalid pricing rule $field payload');
  }

  static List<dynamic> _asList(Object? value, String field) {
    if (value is List) return value;
    throw FormatException('Invalid pricing rule $field payload');
  }

  static String _asString(Object? value, String field) {
    if (value is String) return value;
    throw FormatException('Invalid pricing rule $field');
  }

  static int _asInt(Object? value, String field) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed != null) return parsed;
    throw FormatException('Invalid pricing rule $field');
  }

  static int? _optionalInt(Object? value) {
    if (value == null) return null;
    return value is int
        ? value
        : value is num
        ? value.toInt()
        : int.tryParse(value.toString());
  }

  static num _asNum(Object? value, String field) {
    if (value is num) return value;
    final parsed = num.tryParse(value?.toString() ?? '');
    if (parsed != null) return parsed;
    throw FormatException('Invalid pricing rule $field');
  }

  static num? _optionalNum(Object? value) {
    if (value == null) return null;
    return value is num ? value : num.tryParse(value.toString());
  }

  static DateTime? _optionalDateTime(Object? value) {
    if (value == null || value == '') return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  static String? _nullableTrim(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
