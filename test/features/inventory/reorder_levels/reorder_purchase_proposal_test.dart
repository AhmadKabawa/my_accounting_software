import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_entry_plan.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_form.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  test('unpriced seeded lines cannot save or show totals; reentry requires explicit cost',(){
    final line=PurchaseFormLine(productId:1,productName:'Product',variantLabel:'Blue',variantId:2,
      warehouseId:3,quantity:Decimal.fromInt(5),unitCost:Decimal.zero,needsCost:true);
    final form=PurchaseInvoiceForm(branchId:1,invoiceDate:DateTime(2026,12,26),
      supplierId:9,currency:PurchaseCurrencyOption(id:1,code:'USD',name:'Dollar',isBase:true,
        rounding:MoneyRounding(decimalPlaces:2)),exchangeRate:'1',warehouseId:3,lines:[line]);
    expect(form.previewTotal,isNull);
    expect(form.toDraft(),isNull);
    expect(form.moveToWarehouse(4).lines.single.needsCost,isTrue);
    final plan=PurchaseEntryPlan(variants:const [PurchaseVariantOption(id:2,productId:1,sku:'S')],
      costDecimals:2,defaultWarehouseId:3);
    plan.prefill([PurchaseEntryLine(variantId:2,warehouseId:3,quantity:line.quantity,unitCost:line.unitCost)],
      missingCostVariantIds:{2});
    final group=plan.groups(PurchaseEntryField.cost).keys.single;
    expect(plan.value(PurchaseEntryField.cost,group),isEmpty);
    expect(plan.build(),isNull);
    plan.setValue(PurchaseEntryField.cost,group,'0');
    // Existing purchase contract requires a positive cost for nonzero quantity.
    expect(plan.build(),isNull);
    plan.setValue(PurchaseEntryField.cost,group,'2.50');
    final priced=form.applyProduct(productId:1,productName:'Product',variantLabels:{2:'Blue'},entries:plan.build()!);
    expect(priced.lines.single.needsCost,isFalse);
    expect(priced.lines.single.unitCost,Decimal.parse('2.50'));
    expect(priced.toDraft(),isNotNull);
  });
}
