# Sales Portal — تقرير P0 (باك)

الفرع `backend/sales-portal` من `main` عند `571ad7c` · 30 ديسمبر 2026 · قاعدة الاختبار `mgtkjmkaydqrugvhplci` (قراءة فقط، وتجربة واحدة داخل معاملة ملغاة).

## ما نُفذ

1. الخطة مقسمة حرفياً في `docs/briefs/sales-portal-00..09-*.md` (أطولها 54 سطراً). الأقسام 1–16 بترقيمها وقراراتها دون تغيير.
2. تحقق `quantity_reserved` و`quick_add_customer` (أدناه).
3. العقد: [SALES_PORTAL_CONTRACT.md](../backend/SALES_PORTAL_CONTRACT.md) (قواعد، كتالوج، إعدادات) و[SALES_PORTAL_CONTRACT_CARTS.md](../backend/SALES_PORTAL_CONTRACT_CARTS.md) (طلبات واستلام)، لأن حد 150 سطراً لا يتسع لملف واحد.

لا كود تطبيق ولا migrations ولا تعديل على ملفات presentation.

## التحقق 1: من يكتب `quantity_reserved`؟

**لا أحد.** الأدلة:

- مسح كل الدوال في كل المخططات غير النظامية: الكاتبان الوحيدان لـ `inventory_balances` هما `erp.apply_stock_movement` (يرفع `quantity_on_hand` فقط) و`public.post_stock_adjustment` (يُدرج صفاً بـ `on_hand = 0`). لا دالة تسند `quantity_reserved`.
- الـ trigger الوحيد على الجدول `trg_set_updated_at`. الدور `authenticated` له SELECT فقط، والكتابة لـ `service_role`.
- القراءة فقط في: `branch_stock_lookup`، `get_inventory_product_balances`، `pos_catalog_lookup`، `pos_checkout`.
- بيانات القاعدة: 75 صفاً، `quantity_reserved` غير صفرية في 0 منها. في المستودع لا يظهر إلا تصفير في fixtures الاختبار.

النتيجة: قرار D4 صحيح. `available = on_hand − reserved` يساوي `on_hand` عملياً، والعقد يحتفظ بالمعادلة كي لا يتغير شيء إذا أُضيف حجز لاحقاً.

## التحقق 2: هل تعمل `quick_add_customer` بـ `parties.quick_add` وحدها؟

**نعم.** `erp.require_perm(array['parties.quick_add','parties.manage'])` يقبل أي واحدة. التجربة داخل DO تنتهي بـ `RAISE` (rollback مؤكد: لا دور ولا طرف متبقٍّ بعدها) بالحساب `t_jwt_114_…` (غير مدير) بدور مؤقت يملك `parties.quick_add` فقط، تحت `set local role authenticated`:

| الحالة | النتيجة |
| --- | --- |
| زبون جديد | نجاح: `existing = false` |
| تكرار نفس الهاتف | نجاح: `existing = true` بنفس `customer_id` |
| هاتف فارغ | `ERP22` |
| قراءة مباشرة من `parties` بنفس الدور | 0 صفوف (RLS) |
| الدور بلا الصلاحية (ضابط سلبي) | `ERP16` |

ملاحظات: `CASHIER` يملك `parties.quick_add` أصلاً؛ `MANAGER` يمر بـ `parties.manage`؛ `SUPER_ADMIN` يمر بـ `is_super_admin`. الصلاحية موجودة (id 46) وEXECUTE لـ `authenticated`. في P1 يأخذها `SALES_STAFF` بلا أي تعديل على الدالة.

## اكتشافات تؤثر على التنفيذ (لا تغيّر قراراً)

1. **ترقيم الـ migrations:** الخطة تقول آخر رقم 106، لكن أعلى ملف في المستودع 117 وآخر migration مطبّق في القاعدة `131_pos_favorites_before_pagination`. أرقام 118–131 مطبّقة ولا ملفات لها في المستودع. سأبدأ من **132** تجنباً للتصادم. ويُوصى بأن يسدّ المالك فجوة الملفات لاحقاً.
2. **تجاوز الإعداد (D8):** `portal.*` غير مصنّفة policy keys، وRLS يسمح لأي مستخدم بكتابة صف `USER` لنفسه. لذلك تقرأ دوال `portal_*` نطاق `BRANCH`/`GLOBAL` مباشرة بدل `erp.get_setting`، ولا أعدّل `erp.is_policy_setting_key` (دالة قائمة خارج المذكور).
3. **`branch_stock_lookup`** تشترط `inventory.view_other_branches` (ممنوعة لموظف البيع، D9) وتعيد أرقاماً دقيقة، فلا تُستدعى من `portal_branch_stock`.
4. **لا جدولة** في القاعدة: انتهاء الطلب (EXPIRED) كسول عند القراءة والاستلام.
5. أثر باقٍ لتجربة سابقة (ليس مني): الدور والمستخدم `t_jwt_114_ee9e2443e3f9`. لم ألمسه.

## توضيحات في العقد تحتاج انتباهك (ضمن القرارات المعتمدة)

- `p_audience` (`staff`/`customer`) في دوال الكتالوج ليطبّق الخادم إعدادات وضع العميل (القسم 5 و7).
- الإرسال يعيد تحذيرات توفر دون أرقام ولا يمنع (D4 و§11-4). الاستلام كذلك بلا أرقام.
- الإلغاء بالمدير = من يملك `sales_portal.settings` على الفرع.
- قائمة السعر = الافتراضية المسموحة للفرع (D7)؛ يتأكد P2 من `erp.allowed_price_list_ids` عند الكتابة.

## مراجعة المالك على P0 (تعديلات العقد، وثائق فقط)

1. `portal_claim_cart(p_session, p_uuid, p_sale_uuid, p_list)`: يعيد لكل بند `product_id` و`variant_id` والكمية المطلوبة بلا أرقام مخزون. الفرونت يبني `PosVariant` عبر `pos_catalog_lookup` (`p_product`، `p_available = false`، صفحات 60 بـ `p_offset`). تحققت من توقيعه وحده الأقصى في القاعدة.
2. `price_changed`: المقارنة بعملة الطلب، مع `price_compare` (`SAME_CURRENCY`/`CONVERTED`/`NO_RATE`/`NO_PRICE`) و`null` عند تعذر التحقق. التحويل بنفس دالة `pos_catalog_lookup`.
3. `portal_product_details.fabrics` من `product_fabrics` مع `fabric_types.name` (الجدول يحمل `fabric_type_id` وليس الاسم؛ 5 صفوف في القاعدة).
4. اكتشاف: `erp.allowed_price_list_ids` تشترط `user_price_lists` للمستخدم، فلا تصلح لتحديد قائمة موظف البيع؛ وُثّق في العقد وP2 يثبّت المصدر.

## ما لم يُختبر

دوال `portal_*` غير موجودة بعد؛ العقد نظري حتى P1/P2/P4. لم يُشغَّل Flutter/CI محلياً (الأداة غير متاحة هنا)؛ تحقق حد الأسطر محلياً بسكربت يطابق منطق `docs_size_test` (أقل من 150 سطراً)، ويُحسم الباقي في CI.

## طلبات للمنفّذ الآخر (الفرونت)

- عند P3 اقرأ `reason` من `DETAIL` (`reason=<KEY>`) لعرض الأخطاء؛ المفاتيح مدرجة في العقد.
- أضف الصلاحيات الأربع إلى `known_permission_codes.dart` عند P1.
- في وضع العميل مرّر `p_audience = 'customer'`.
