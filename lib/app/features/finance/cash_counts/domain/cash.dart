import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import './cash_query.dart';

class CashAccount {
  const CashAccount(
    this.id,
    this.name,
    this.currency,
    this.code,
    this.rounding,
  );
  final int id, currency;
  final String name, code;
  final MoneyRounding rounding;
  String format(Money m) => AmountFormatter.format(
    m,
    currency: CurrencyDisplay.fromRounding(
      rounding,
      currencyId: currency,
      label: code,
    ),
  );
  Money? parse(String text) {
    try {
      if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(text.trim())) return null;
      return Money.parse(text.trim(), currency).rounded(rounding);
    } catch (_) {
      return null;
    }
  }
}

class CashCountRecord {
  const CashCountRecord(
    this.id,
    this.account,
    this.date,
    this.kind,
    this.expected,
    this.counted,
    this.reason,
    this.reversal,
  );
  final int id;
  final CashAccount account;
  final DateTime date;
  final String kind, reason;
  final Money expected, counted;
  final bool reversal;
  String get label => '#$id · ${account.name}';
  String get summary => account.format(counted - expected);
  bool get valid =>
      !counted.isNegative && (expected == counted || reason.trim().isNotEmpty);
}

abstract interface class CashCountRepository {
  Future<PaginatedResult<CashCountRecord>> list(
    CashCountQuery query,
    int? branch,
  );
  Future<List<CashAccount>> accounts(int branch);
  Future<Money> balance(int branch, CashAccount account);
  Future<CashCountRecord?> find(int branch, CashCountRecord row);
  Future<void> create(CashCountRecord draft, String user);
  Future<void> post(int id);
  Future<void> reverse(int id, String reason);
}

class RecountRequired implements Exception {}

class CountUnconfirmed implements Exception {}

class SubmitCount {
  SubmitCount(this.repo, this.branch, this.user, this.allowed);
  final CashCountRepository repo;
  final int branch;
  final String user;
  final bool Function() allowed;
  bool _busy = false;
  CashCountRecord? _pending;
  void _check() {
    if (!allowed()) throw const PermissionFailure();
  }

  Future<CashCountRecord?> call(
    CashCountRecord row, {
    String? reversalReason,
  }) async {
    if (_busy) return null;
    _busy = true;
    try {
      _check();
      if (_pending != null) return await _recover();
      final reverse = row.kind == 'POSTED';
      if (row.reversal ||
          (reverse
              ? (reversalReason ?? '').trim().isEmpty
              : row.kind != 'DRAFT' || !row.valid))
        throw const ValidationFailure();
      if (row.id > 0) {
        final live = await repo.find(branch, row);
        _check();
        if (live == null ||
            live.kind != row.kind ||
            live.account.id != row.account.id ||
            live.counted != row.counted ||
            live.expected != row.expected ||
            live.reason != row.reason ||
            live.reversal)
          throw CountUnconfirmed();
      }
      if (!reverse && await repo.balance(branch, row.account) != row.expected)
        throw RecountRequired();
      _check();
      _pending = row;
      try {
        if (row.id == 0) {
          await repo.create(row, user);
        } else if (reverse) {
          await repo.reverse(row.id, reversalReason!.trim());
        } else {
          await repo.post(row.id);
        }
      } catch (_) {
        return await _recover();
      }
      return await _recover();
    } finally {
      _busy = false;
    }
  }

  Future<CashCountRecord> _recover() async {
    _check();
    final original = _pending!;
    final result = await repo.find(branch, original);
    _check();
    if (result == null) throw CountUnconfirmed();
    _pending = null;
    if (original.id > 0 && original.kind == result.kind)
      throw CountUnconfirmed();
    return result;
  }
}
