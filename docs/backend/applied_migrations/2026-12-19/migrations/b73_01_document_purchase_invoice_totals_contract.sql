-- B-73: تثبيت وتوثيق صيغة مجاميع فاتورة الشراء كما هي فعلياً في post_purchase_invoice. لا تغيير في المنطق.
-- القياس الحي (2026-12-19، مشروع الاختبار) أثبت أن خصم البند لا يُخصم مرتين، وأن المخزون والذمة والقيد و total_base متطابقة.
comment on column public.purchase_invoices.subtotal is
  'مجموع البنود الصافي من خصومات البنود: sum(round(quantity*unit_cost,4) - item.discount). لا يتضمن خصم الرأس ولا الضريبة. يفحصه post_purchase_invoice بفارق 0.01 (ERP22 إن اختلف). إرسال إجمالي قبل خصم البنود يُرفض ERP22 ولا يُرحَّل.';
comment on column public.purchase_invoices.discount is
  'خصم رأس الفاتورة فقط (لا يشمل خصومات البنود). يُوزَّع مرة واحدة على صافي البنود بنسبة (صافي البند / subtotal).';
comment on column public.purchase_invoices.tax is
  'مجموع tax_amount للبنود. يُفحص بفارق 0.01. لا يدخل في تكلفة المخزون (يُرحَّل إلى TAX_INPUT).';
comment on column public.purchase_invoices.total_amount is
  'total_amount = subtotal - discount + tax (القيد ck_purchase_inv_total). هو الدائن على ذمة المورد (AP) والقيد في party_ledger_entries.';
comment on column public.purchase_invoices.total_base is
  'round(total_amount * exchange_rate, 4)، يُحسب عند الترحيل بسعر الصرف المحسوم وقتها.';
comment on column public.purchase_invoice_items.discount is
  'خصم البند بمبلغ (لا نسبة)، يجب أن لا يتجاوز round(quantity*unit_cost,4). يُطرح من صافي البند مرة واحدة.';
comment on column public.purchase_invoice_items.total_cost is
  'يُكتب عند الترحيل = (quantity*unit_cost - discount) + tax_amount. لا يتضمن حصة البند من خصم الرأس؛ تكلفة المخزون الفعلية للبند = صافي البند - حصته من خصم الرأس وتُسجَّل في stock_movements.unit_cost.';
comment on function public.post_purchase_invoice(bigint) is
  'ترحيل فاتورة شراء. صافي البند = qty*unit_cost - item.discount. حصة البند من خصم الرأس = round(header.discount * net / subtotal, 4). تكلفة المخزون = net - alloc. مخزون المدين = sum(cost)، ضريبة المدين = tax، ذمة المورد الدائنة = total_amount (plug). فرق تقريب حتى 0.0001*كمية لكل بند ممكن بين قيمة حركة المخزون (qty*round(cost/qty,4)) وقيمة القيد.';
