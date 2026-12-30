import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

abstract interface class DiscountCaps {
  Future<void> set(int? branch, String? percent);
}

class ChangeDiscountCap {
  ChangeDiscountCap(this.repo, this.allowed);
  final DiscountCaps repo;
  final bool Function(int?) allowed;
  bool _busy = false;

  static String? parse(String input) {
    final text = input.trim().replaceAll('٫', '.');
    if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(text)) return null;
    final value = Decimal.tryParse(text);
    return value != null && value <= Decimal.fromInt(100)
        ? value.toString()
        : null;
  }

  Future<bool> call(int? branch, String? input) async {
    if (_busy) return false;
    if (!allowed(branch)) throw const PermissionFailure();
    final value = input == null ? null : parse(input);
    if (value == null && (branch == null || input != null))
      throw const ValidationFailure();
    _busy = true;
    try {
      await repo.set(branch, value);
      return true;
    } finally {
      _busy = false;
    }
  }
}
