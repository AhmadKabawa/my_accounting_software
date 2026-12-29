import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';

import 'approved_exchange_rate.dart';
import 'purchase_entry_line.dart';
import 'purchase_invoice.dart';
import 'purchase_invoice_amounts.dart';
import 'purchase_invoice_draft.dart';
import 'purchase_invoice_reference_data.dart';

class PurchaseFormLine extends Equatable {
  PurchaseFormLine({
    required this.productId,
    required this.productName,
    required this.variantLabel,
    required this.variantId,
    required this.warehouseId,
    required this.quantity,
    required this.unitCost,
    this.needsCost = false,
    this.id,
    Decimal? discount,
    Decimal? tax,
    this.taxRateId,
    this.notes,
  }) : discount = discount ?? Decimal.zero,
       tax = tax ?? Decimal.zero;

  final int? id;

  /// Zero when the saved line has no resolvable parent product.
  final int productId;
  final String productName;
  final String variantLabel;
  final int variantId;
  final int warehouseId;
  final Decimal quantity;
  final Decimal unitCost;
  /// An unpriced proposal: zero is only an internal sentinel, never a price.
  final bool needsCost;
  final Decimal discount;
  final Decimal tax;
  final int? taxRateId;
  final String? notes;

  Money? previewTotal(int currencyId) {
    if (needsCost) return null;
    try {
      return PurchaseInvoiceAmounts.calculateLine(
        PurchaseInvoiceLineInput(
          quantity: quantity,
          unitCost: Money(unitCost, currencyId),
          discount: Money(discount, currencyId),
          tax: Money(tax, currencyId),
        ),
      ).total;
    } on ArgumentError {
      return null;
    }
  }

  PurchaseFormLine inWarehouse(int target) => PurchaseFormLine(
    id: id,
    productId: productId,
    productName: productName,
    variantLabel: variantLabel,
    variantId: variantId,
    warehouseId: target,
    quantity: quantity,
    unitCost: unitCost,
    needsCost: needsCost,
    discount: discount,
    tax: tax,
    taxRateId: taxRateId,
    notes: notes,
  );

  @override
  List<Object?> get props => [
    id,
    productId,
    productName,
    variantLabel,
    variantId,
    warehouseId,
    quantity,
    unitCost,
    needsCost,
    discount,
    tax,
    taxRateId,
    notes,
  ];
}

/// Editable, possibly incomplete purchase invoice. Nothing here is persisted
/// until [toDraft] succeeds and the repository accepts it.
class PurchaseInvoiceForm extends Equatable {
  PurchaseInvoiceForm({
    required this.branchId,
    required this.invoiceDate,
    this.invoiceId,
    this.supplierId,
    this.supplierName,
    this.currency,
    this.exchangeRate = '',
    this.exchangeRateReason = '',
    this.rateSelection,
    this.rateSelectionEdited = false,
    this.initialExchangeRate,
    this.initialExchangeRateReason,
    this.dueDate,
    this.invoiceNumber = '',
    this.notes = '',
    this.discount = '',
    this.warehouseId,
    this.lines = const [],
  });

  factory PurchaseInvoiceForm.fromInvoice(PurchaseInvoice invoice) =>
      PurchaseInvoiceForm(
        invoiceId: invoice.id,
        branchId: invoice.branchId,
        supplierId: invoice.supplierId,
        supplierName: invoice.supplierName,
        currency: invoice.currency,
        exchangeRate: invoice.exchangeRate.toString(),
        exchangeRateReason: invoice.exchangeRateReason ?? '',
        rateSelection: invoice.fxSelection,
        initialExchangeRate: invoice.exchangeRate.toString(),
        initialExchangeRateReason: invoice.exchangeRateReason ?? '',
        invoiceDate: invoice.invoiceDate,
        dueDate: invoice.dueDate,
        invoiceNumber: invoice.invoiceNumber ?? '',
        notes: invoice.notes ?? '',
        discount: invoice.discount.isZero
            ? ''
            : invoice.discount.toPlainString(),
        lines: [
          for (final item in invoice.items)
            PurchaseFormLine(
              id: item.id,
              productId: item.productId ?? 0,
              productName: item.productName ?? item.sku ?? '',
              variantLabel: item.variantLabel ?? item.sku ?? '',
              variantId: item.variantId,
              warehouseId: item.warehouseId,
              quantity: item.quantity,
              unitCost: item.unitCost!.amount,
              discount: item.discount.amount,
              tax: item.tax.amount,
              taxRateId: item.taxRateId,
              notes: item.notes,
            ),
        ],
      );

  final int? invoiceId;
  final int branchId;
  final int? supplierId;
  final String? supplierName;
  final PurchaseCurrencyOption? currency;
  final String exchangeRate;
  final String exchangeRateReason;
  final FxRateSelection? rateSelection;
  final bool rateSelectionEdited;
  final String? initialExchangeRate;
  final String? initialExchangeRateReason;
  final DateTime invoiceDate;
  final DateTime? dueDate;
  final String invoiceNumber;
  final String notes;
  final String discount;

  /// Default receiving warehouse for newly added products.
  final int? warehouseId;
  final List<PurchaseFormLine> lines;

  /// Replaces one product's lines with [entries]. Line identity, discount,
  /// tax and notes survive for the same variant in the same warehouse.
  PurchaseInvoiceForm applyProduct({
    required int productId,
    required String productName,
    required Map<int, String> variantLabels,
    required List<PurchaseEntryLine> entries,
    Set<int>? editableVariantIds,
  }) {
    final previous = {
      for (final line in lines)
        if (line.productId == productId)
          (line.variantId, line.warehouseId): line,
    };
    final added = [
      for (final entry in entries)
        PurchaseFormLine(
          id: previous[(entry.variantId, entry.warehouseId)]?.id,
          productId: productId,
          productName: productName,
          variantLabel: variantLabels[entry.variantId] ?? '${entry.variantId}',
          variantId: entry.variantId,
          warehouseId: entry.warehouseId,
          quantity: entry.quantity,
          unitCost: entry.unitCost,
          discount: previous[(entry.variantId, entry.warehouseId)]?.discount,
          tax: previous[(entry.variantId, entry.warehouseId)]?.tax,
          taxRateId: previous[(entry.variantId, entry.warehouseId)]?.taxRateId,
          notes: previous[(entry.variantId, entry.warehouseId)]?.notes,
        ),
    ];
    final at = lines.indexWhere((line) => line.productId == productId);
    final others = [
      for (final line in lines)
        if (line.productId != productId ||
            (editableVariantIds != null &&
                !editableVariantIds.contains(line.variantId)))
          line,
    ];
    others.insertAll(at < 0 ? others.length : at, added);
    return copyWith(lines: others);
  }

  /// False when one variant is split over warehouses: the entry dialog holds
  /// one line per variant and would otherwise merge them silently.
  bool canReenter(int productId) {
    if (productId <= 0) return false;
    final ids = [
      for (final line in lines)
        if (line.productId == productId) line.variantId,
    ];
    return ids.length == ids.toSet().length;
  }

  PurchaseInvoiceForm removeLine(PurchaseFormLine line) =>
      copyWith(lines: [...lines]..remove(line));

  PurchaseInvoiceForm removeProduct(int productId) => copyWith(
    lines: [
      for (final line in lines)
        if (line.productId != productId) line,
    ],
  );

  Decimal get totalQuantity =>
      lines.fold(Decimal.zero, (sum, line) => sum + line.quantity);

  /// Preview only; the server owns persisted totals. Null without a currency
  /// or while the discount is invalid.
  Money? get previewTotal {
    final option = currency;
    final value = discount.trim().isEmpty
        ? Decimal.zero
        : Decimal.tryParse(discount.trim());
    if (option == null || value == null || lines.any((line) => line.needsCost)) return null;
    try {
      return PurchaseInvoiceAmounts.calculateInvoice(
        currencyId: option.id,
        invoiceDiscount: Money(value, option.id),
        lines: [
          for (final line in lines)
            PurchaseInvoiceLineInput(
              quantity: line.quantity,
              unitCost: Money(line.unitCost, option.id),
              discount: Money(line.discount, option.id),
              tax: Money(line.tax, option.id),
            ),
        ],
      ).total;
    } on ArgumentError {
      return null;
    }
  }

  /// Estimate only: the server writes total_base when it posts.
  Money? previewBaseTotal(PurchaseCurrencyOption base) {
    final total = previewTotal;
    final rate = Decimal.tryParse(exchangeRate.trim());
    if (total == null || rate == null || rate <= Decimal.zero) return null;
    return Money(base.rounding.apply(total.amount * rate), base.id);
  }

  PurchaseInvoiceForm moveToWarehouse(int id) =>
      copyWith(lines: [for (final line in lines) line.inWarehouse(id)]);

  /// Null while a required value is missing or the amounts are inconsistent.
  PurchaseInvoiceDraft? toDraft({
    int? baseCurrencyId,
    ApprovedExchangeRate? approvedRate,
    bool allowUnreferencedManual = false,
  }) {
    final option = currency;
    final supplier = supplierId;
    final rate = Decimal.tryParse(exchangeRate.trim());
    final discountValue = discount.trim().isEmpty
        ? Decimal.zero
        : Decimal.tryParse(discount.trim());
    if (lines.any((line) => line.needsCost) ||
        option == null ||
        supplier == null ||
        rate == null ||
        discountValue == null ||
        discountValue.scale > option.rounding.decimalPlaces) {
      return null;
    }
    final baseId =
        baseCurrencyId ??
        (option.isBase ? option.id : approvedRate?.toCurrencyId);
    if (!option.isBase && baseId == null && invoiceId == null) return null;
    if (baseId != null) {
      if (option.id == baseId && rate != Decimal.one) return null;
      if (option.id != baseId) {
        if (approvedRate == null &&
            invoiceId == null &&
            !(allowUnreferencedManual && rateSelectionEdited))
          return null;
        if (approvedRate != null &&
            (approvedRate.fromCurrencyId != option.id ||
                approvedRate.toCurrencyId != baseId)) {
          return null;
        }
        final initialRate = initialExchangeRate == null
            ? null
            : Decimal.tryParse(initialExchangeRate!.trim());
        final persistedRateUnchanged =
            invoiceId != null &&
            initialRate == rate &&
            initialExchangeRateReason?.trim() == exchangeRateReason.trim();
        final options = approvedRate?.options;
        final selection = rateSelection;
        if (rateSelectionEdited) {
          if (selection == null) return null;
          final valid =
              options?.accepts(selection, canManual: true) ??
              (approvedRate == null &&
                  allowUnreferencedManual &&
                  selection.isValidManual);
          if (!valid) return null;
        } else if (options == null &&
            approvedRate != null &&
            rate != approvedRate.rate &&
            exchangeRateReason.trim().isEmpty &&
            !persistedRateUnchanged) {
          // Older deployments still require a reason for legacy manual rates.
          return null;
        }
      }
    }
    Money money(Decimal value) => Money(value, option.id);
    try {
      return PurchaseInvoiceDraft(
        supplierId: supplier,
        branchId: branchId,
        currencyId: option.id,
        exchangeRate: rate,
        invoiceDate: invoiceDate,
        dueDate: dueDate,
        invoiceNumber: invoiceNumber,
        notes: notes,
        exchangeRateReason: exchangeRateReason.trim(),
        fxSelection: rateSelectionEdited ? rateSelection : null,
        fxRateId: rateSelectionEdited ? approvedRate?.options?.rateId : null,
        invoiceDiscount: money(discountValue),
        lines: [
          for (final line in lines)
            PurchaseInvoiceLineDraft(
              id: line.id,
              variantId: line.variantId,
              warehouseId: line.warehouseId,
              quantity: line.quantity,
              unitCost: money(line.unitCost),
              discount: money(line.discount),
              tax: money(line.tax),
              taxRateId: line.taxRateId,
              notes: line.notes,
            ),
        ],
      )..validate();
    } on ArgumentError {
      return null;
    }
  }

  PurchaseInvoiceForm copyWith({
    int? invoiceId,
    int? branchId,
    int? supplierId,
    String? supplierName,
    PurchaseCurrencyOption? currency,
    String? exchangeRate,
    String? exchangeRateReason,
    FxRateSelection? Function()? rateSelection,
    bool? rateSelectionEdited,
    String? initialExchangeRate,
    String? initialExchangeRateReason,
    DateTime? invoiceDate,
    DateTime? Function()? dueDate,
    String? invoiceNumber,
    String? notes,
    String? discount,
    int? Function()? warehouseId,
    List<PurchaseFormLine>? lines,
  }) => PurchaseInvoiceForm(
    invoiceId: invoiceId ?? this.invoiceId,
    branchId: branchId ?? this.branchId,
    supplierId: supplierId ?? this.supplierId,
    supplierName: supplierName ?? this.supplierName,
    currency: currency ?? this.currency,
    exchangeRate: exchangeRate ?? this.exchangeRate,
    exchangeRateReason: exchangeRateReason ?? this.exchangeRateReason,
    rateSelection: rateSelection == null ? this.rateSelection : rateSelection(),
    rateSelectionEdited: rateSelectionEdited ?? this.rateSelectionEdited,
    initialExchangeRate: initialExchangeRate ?? this.initialExchangeRate,
    initialExchangeRateReason:
        initialExchangeRateReason ?? this.initialExchangeRateReason,
    invoiceDate: invoiceDate ?? this.invoiceDate,
    dueDate: dueDate == null ? this.dueDate : dueDate(),
    invoiceNumber: invoiceNumber ?? this.invoiceNumber,
    notes: notes ?? this.notes,
    discount: discount ?? this.discount,
    warehouseId: warehouseId == null ? this.warehouseId : warehouseId(),
    lines: lines ?? this.lines,
  );

  @override
  List<Object?> get props => [
    invoiceId,
    branchId,
    supplierId,
    supplierName,
    currency,
    exchangeRate,
    exchangeRateReason,
    rateSelection,
    rateSelectionEdited,
    initialExchangeRate,
    initialExchangeRateReason,
    invoiceDate,
    dueDate,
    invoiceNumber,
    notes,
    discount,
    warehouseId,
    lines,
  ];
}
