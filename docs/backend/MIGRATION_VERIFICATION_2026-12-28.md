# تحقق مزامنة الترحيلات — 2026-12-28
الفرع `integration/b10-b11-c1-c2-d1@fd685ce`، مشروع الاختبار `mgtkjmkaydqrugvhplci`.

- قراءة `supabase_migrations.schema_migrations` أثبتت كل الإصدارات في [جدول الدفعة](applied_migrations/2026-12-28/README.md) بما فيها 72/74/75/80.
- فحص `pg_proc` أثبت التواقيع الـ19 وEXECUTE لـauthenticated وغياب EXECUTE لـanon. لا توجد دالة get_product_market_costs في نتيجة الفحص.
- 60/61 قورنا مع النص المسجل: 60 detail ثابت، 61 record + cost view؛ غلاف المعاملة اليدوي ليس جزءاً من النص المسجل. 55b/56b/91/92 استخرجت دون تعديل. 56b لا يستبدل v_low_stock.
- SQL مختبَر بحسب نتائج المالك والأدلة المسجلة السابقة؛ لم نعد تنفيذ SQL السلوكي أو أي DDL/DML/rollback في هذا التحقق. REST/JWT غير متحقق؛ اختبار Flutter mock ليس بديلاً.
- 13/14 و62 غير مطبقة. لا إغلاق لـB-37/B-61/B-74/ACC-01/02/03. الإنتاج لم يُمس.

- فحص صلاحيات الأعمدة أثبت غياب SELECT لتكلفة purchase_return_items عن authenticated ووجود SELECT على v_purchase_items_costs، وعدم وجود عرض تكلفة مرتجع. v_low_stock وv_reorder_levels موجودان بالأعمدة المتوقعة.
