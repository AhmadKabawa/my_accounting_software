import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import '../domain/audit.dart';
import '../domain/audit_query.dart';

class AuditRemote implements AuditRepository {
  const AuditRemote(this.api);
  final IApiClient api;
  static Map<String, dynamic> parameters(AuditQuery q) => {
    'select':
        'id,created_at,action,entity_type,entity_id,user_id,reason,old_values,new_values',
    if (q.user != null) 'user_id': 'eq.${q.user}',
    if (q.entity != null) 'entity_type': 'eq.${q.entity}',
    if (q.kind != null) 'action': 'eq.${q.kind}',
    if (q.search.isNotEmpty)
      'entity_id': 'ilike.*${PostgrestValue.escapeLike(q.search)}*',
    'order': q.sort == 'number'
        ? 'id.${q.ascending ? 'asc' : 'desc'}'
        : 'created_at.${q.ascending ? 'asc' : 'desc'},id.desc',
    if (q.start != null)
      'and':
          '(created_at.gte.${q.start!.toUtc().toIso8601String()},created_at.lt.${DateTime(q.end!.year, q.end!.month, q.end!.day + 1).toUtc().toIso8601String()})',
  };
  @override
  Future<PaginatedResult<AuditRecord>> list(
    AuditQuery query,
    int? branch,
  ) async => (await api.getPaginated<AuditRecord>(
    const AppEndpoint('/rest/v1/audit_logs'),
    queryParameters: parameters(query),
    page: query.page,
    limit: query.pageSize,
    parser: PaginatedParserPresets.supabase,
    fromJson: (r) => AuditRecord(
      r['id'] as int,
      DateTime.parse(r['created_at'] as String).toLocal(),
      r['action'] as String,
      r['entity_type'] as String,
      r['entity_id'] as String?,
      r['user_id'] as String?,
      r['reason'] as String?,
      r['old_values'],
      r['new_values'],
    ),
  )).toEither().fold((f) => throw f, (v) => v);
}
