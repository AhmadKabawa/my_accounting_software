import 'dart:convert';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import './audit_query.dart';

class AuditRecord {
  const AuditRecord(
    this.id,
    this.date,
    this.kind,
    this.entity,
    this.entityId,
    this.user,
    this.reason,
    this.old,
    this.current,
  );
  final int id;
  final DateTime date;
  final String kind, entity;
  final String? entityId, user, reason;
  final Object? old, current;
  String get label => '#$id · $entity ${entityId ?? ""}';
  String get summary => user ?? '—';
  static final _secret = RegExp(
    r'password|secret|token|pin|credential|api_key|hash|salt',
    caseSensitive: false,
  );
  static String _render(Object? value) =>
      jsonEncode(value, toEncodable: (v) => v.toString());
  Map<String, String> _fields(Object? value) {
    final fields = <String, String>{};
    void visit(String key, Object? item) {
      if (_secret.hasMatch(key)) {
        fields[key] = '••••';
        return;
      }
      if (item is Map && item.isNotEmpty) {
        for (final e in item.entries) {
          visit(key.isEmpty ? e.key.toString() : '$key.${e.key}', e.value);
        }
      } else if (item is List && item.isNotEmpty) {
        for (final e in item.indexed) {
          visit('$key[${e.$1}]', e.$2);
        }
      } else {
        fields[key] = item is String ? item : _render(item);
      }
    }

    if (value != null) visit('', value);
    return fields;
  }

  List<(String, String, String)> get changes {
    final before = _fields(old), after = _fields(current);
    return [
      for (final key in {...before.keys, ...after.keys})
        if (before[key] != after[key])
          (key, before[key] ?? '—', after[key] ?? '—'),
    ];
  }
}

abstract interface class AuditRepository {
  Future<PaginatedResult<AuditRecord>> list(AuditQuery query, int? branch);
}

class AuditReads {
  AuditReads(this.repo, this.allowed);
  final AuditRepository repo;
  final bool Function() allowed;
  final _pending = <AuditQuery, Future<PaginatedResult<AuditRecord>>>{};
  Future<PaginatedResult<AuditRecord>> fetch(AuditQuery q) {
    if (!allowed()) return Future.error(const PermissionFailure());
    return _pending.putIfAbsent(
      q,
      () => _load(q).whenComplete(() {
        _pending.remove(q);
      }),
    );
  }

  Future<PaginatedResult<AuditRecord>> _load(AuditQuery q) async {
    final page = await repo.list(q, null);
    if (!allowed()) throw const PermissionFailure();
    return page;
  }
}
