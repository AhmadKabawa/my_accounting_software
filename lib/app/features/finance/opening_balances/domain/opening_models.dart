import 'dart:async';

import 'package:decimal/decimal.dart';

enum OpeningStep { stock, cash, customers, suppliers, readiness }

enum OpeningKind {
  customerReceivable('CUSTOMER_RECEIVABLE', OpeningStep.customers),
  customerAdvance('CUSTOMER_ADVANCE', OpeningStep.customers),
  supplierPayable('SUPPLIER_PAYABLE', OpeningStep.suppliers),
  supplierAdvance('SUPPLIER_ADVANCE', OpeningStep.suppliers);

  const OpeningKind(this.code, this.step);
  final String code;
  final OpeningStep step;
}

class OpeningOption {
  const OpeningOption(this.id, this.label, {this.currencyId, this.branchId});
  final int id;
  final String label;
  final int? currencyId, branchId;
}

class OpeningCurrency {
  const OpeningCurrency(this.id, this.code, this.decimalPlaces);
  final int id, decimalPlaces;
  final String code;
}

class OpeningVariant {
  const OpeningVariant(
    this.id,
    this.label,
    this.colorId,
    this.color,
    this.sizeId,
    this.size,
  );
  final int id;
  final String label;
  final int? colorId, sizeId;
  final String? color, size;
}

class OpeningLookups {
  const OpeningLookups(
    this.targets,
    this.currencies, {
    this.products = const [],
  });
  final List<OpeningOption> targets, products;
  final List<OpeningCurrency> currencies;
  OpeningCurrency? currency(int? id) =>
      currencies.where((item) => item.id == id).firstOrNull;
}

class OpeningReadiness {
  const OpeningReadiness({
    this.branch,
    this.ready,
    this.snapshot,
    this.missing = const [],
    required this.requireCostOnSale,
    required this.variantsTotal,
    required this.variantsWithoutCost,
    required this.variantsWithStockWithoutCost,
    required this.financialAccountsWithoutOpening,
    required this.openingStockMovements,
  });
  final int? branch;
  final bool? ready;
  final String? snapshot;
  final List<String> missing;
  final bool requireCostOnSale;
  final int variantsTotal, variantsWithoutCost, variantsWithStockWithoutCost;
  final int financialAccountsWithoutOpening, openingStockMovements;
}

enum OpeningEvidence { found, partial, inconclusive }

enum OpeningResult { posted, rejected, duplicate, unknown }

/// Cancellation for a single read, without leaking its transport to callers.
class OpeningRead {
  OpeningRead({this.branch});
  final int? branch;
  final _cancel = Completer<void>();
  bool get cancelled => _cancel.isCompleted;
  Future<void> get whenCancelled => _cancel.future;
  void cancel() {
    if (!cancelled) _cancel.complete();
  }
}

Decimal? openingPositiveDecimal(String input, {int fractionDigits = 4}) {
  final normalized = input.trim().replaceAll('٫', '.').replaceAllMapped(
    RegExp('[٠-٩۰-۹]'),
    (match) {
      final code = match[0]!.codeUnitAt(0);
      return (code >= 0x6f0 ? code - 0x6f0 : code - 0x660).toString();
    },
  );
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(normalized)) return null;
  final parts = normalized.split('.');
  if (parts.first.replaceFirst(RegExp(r'^0+'), '').length > 16 ||
      (parts.length == 2 && parts.last.length > fractionDigits)) {
    return null;
  }
  final value = Decimal.tryParse(normalized);
  return value != null && value > Decimal.zero ? value : null;
}
