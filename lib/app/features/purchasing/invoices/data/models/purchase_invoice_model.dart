import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';

import 'purchase_invoice_reference_models.dart';
import '../../domain/purchase_invoice_reference_data.dart';

class PurchaseInvoiceModel {
  const PurchaseInvoiceModel(this.invoice);

  final PurchaseInvoice invoice;

  factory PurchaseInvoiceModel.fromJson(
    Map<String, Object?> json, {
    required int baseCurrencyId,
    PurchaseCurrencyOption? baseCurrency,
  }) {
    final selection = json['fx_selection'] as Map<String, Object?>?;
    final id = _requiredInt(json['id']);
    final supplierId = _requiredInt(json['supplier_id']);
    final branchId = _requiredInt(json['branch_id']);
    final currencyId = _requiredInt(json['currency_id']);
    final currencyRow = json['currency'] as Map<String, Object?>?;
    final currency = currencyRow == null
        ? null
        : PurchaseInvoiceReferenceModels.currency(currencyRow);
    final supplier = json['supplier'] as Map<String, Object?>?;
    final party = supplier?['party'] as Map<String, Object?>?;
    final companyName = (supplier?['company_name'] as String?)?.trim();
    final partyName = party?['name'] as String?;
    final supplierCode = supplier?['supplier_code'] as String?;
    final supplierName = companyName == null || companyName.isEmpty
        ? partyName ?? supplierCode
        : companyName;
    final raw = json['purchase_invoice_items'] as List<Object?>?;
    final items = raw == null
        ? const <PurchaseInvoiceItem>[]
        : [
            for (final item in raw)
              _item(item as Map<String, Object?>, currencyId),
          ];

    return PurchaseInvoiceModel(
      PurchaseInvoice(
        id: id,
        supplierId: supplierId,
        branchId: branchId,
        currencyId: currencyId,
        baseCurrencyId: baseCurrencyId,
        currency: currency,
        baseCurrency:
            baseCurrency ?? (currencyId == baseCurrencyId ? currency : null),
        exchangeRate: Money.fromRaw(json['exchange_rate'], currencyId).amount,
        invoiceDate: DateTime.parse('${json['invoice_date']}'),
        dueDate: DateTime.tryParse('${json['due_date'] ?? ''}'),
        invoiceNumber: json['invoice_number'] as String?,
        supplierName: supplierName,
        notes: json['notes'] as String?,
        exchangeRateReason: json['exchange_rate_reason'] as String?,
        fxSelection: selection == null
            ? null
            : FxRateSelection(
                FxRateSide.fromCode(selection['side'] as String),
                formatFxRate(selection['quote']!),
              ),
        postedAt: DateTime.tryParse('${json['posted_at'] ?? ''}'),
        status: _status('${json['doc_status']}'),
        paymentStatus: _paymentStatus('${json['payment_status']}'),
        subtotal: Money.fromRaw(json['subtotal'], currencyId),
        discount: Money.fromRaw(json['discount'], currencyId),
        tax: Money.fromRaw(json['tax'], currencyId),
        total: Money.fromRaw(json['total_amount'], currencyId),
        totalBase: Money.fromRaw(json['total_base'], baseCurrencyId),
        items: List.unmodifiable(items),
      ),
    );
  }

  static PurchaseInvoiceItem _item(Map<String, Object?> row, int currencyId) {
    final variant = row['variant'] as Map<String, Object?>?;
    return PurchaseInvoiceItem(
      id: _requiredInt(row['id']),
      variantId: _requiredInt(row['variant_id']),
      warehouseId: _requiredInt(row['warehouse_id']),
      quantity: Decimal.parse('${row['quantity']}'),
      unitCost: _optionalMoney(row['unit_cost'], currencyId),
      discount: Money.fromRaw(row['discount'], currencyId),
      tax: Money.fromRaw(row['tax_amount'], currencyId),
      taxRateId: row['tax_rate_id'] == null
          ? null
          : _requiredInt(row['tax_rate_id']),
      totalCost: _optionalMoney(row['total_cost'], currencyId),
      variantLabel: variant?['variant_name'] as String?,
      productId: variant?['product_id'] == null
          ? null
          : _requiredInt(variant!['product_id']),
      productName:
          (variant?['products'] as Map<String, Object?>?)?['name'] as String?,
      sku: variant?['sku'] as String?,
      notes: row['notes'] as String?,
    );
  }

  /// A hidden cost stays unknown; it is never shown as zero.
  static Money? _optionalMoney(Object? value, int currencyId) =>
      value == null ? null : Money.fromRaw(value, currencyId);

  static PurchaseInvoiceStatus _status(String value) => switch (value) {
    'DRAFT' => PurchaseInvoiceStatus.draft,
    'POSTED' => PurchaseInvoiceStatus.posted,
    'CANCELLED' => PurchaseInvoiceStatus.cancelled,
    _ => throw const FormatException('Unknown purchase invoice status'),
  };

  static PurchaseInvoicePaymentStatus _paymentStatus(String value) =>
      switch (value) {
        'UNPAID' => PurchaseInvoicePaymentStatus.unpaid,
        'PARTIAL' => PurchaseInvoicePaymentStatus.partial,
        'PAID' => PurchaseInvoicePaymentStatus.paid,
        _ => throw const FormatException('Unknown invoice payment status'),
      };

  static int _requiredInt(Object? value) {
    final id = value is int ? value : int.tryParse('$value');
    if (id == null || id <= 0) {
      throw const FormatException('Invalid purchase invoice identity');
    }
    return id;
  }
}
