<!-- Sales Portal: تعديلات الباك · مقتطع حرفياً من الخطة الملزمة، الفهرس: sales-portal-00-index.md -->

## 8. تعديلات الباك

### الجداول

| الجدول | أهم الأعمدة |
| --- | --- |
| `sales_carts` | `id`، `uuid`، `order_no` (رقم قصير يومي لكل فرع)، `branch_id`، `created_by`، `customer_id`، `price_list_id`، `currency_id`، `status`، `note`، `return_reason`، `claimed_by`، `claimed_session_id`، `claimed_sale_uuid`، `sale_id`، `sent_at`، `expires_at`، `created_at`، `updated_at` |
| `sales_cart_items` | `cart_id`، `variant_id`، `quantity`، `seen_unit_price`، `note`، مع منع تكرار الصنف في السلة |

القراءة والكتابة عبر الدوال فقط، بلا وصول مباشر للجداول (RLS مغلق).

### الدوال

| الدالة | الوظيفة | الصلاحية |
| --- | --- | --- |
| `portal_catalog_products` | قائمة بالبحث والفلاتر والترتيب والصفحات، للمنشور فقط | access |
| `portal_catalog_facets` | خيارات الفلاتر | access |
| `portal_product_details` | إسقاط آمن للعميل: صور، ألوان، مقاسات، سعر، توفر حسب الإعداد | access |
| `portal_scan` | باركود إلى منتج وصنف | access |
| `portal_branch_stock` | توفر الفروع الأخرى حسب الإعداد | other\_branches |
| `portal_customer_search` | اسم ورقم هاتف فقط، بلا أرصدة | order |
| `portal_save_cart`، `portal_send_cart`، `portal_cancel_cart`، `portal_my_carts` | دورة طلب الموظف | order |
| `portal_cart_inbox` | طلبات الفرع المرسلة | `sales.create` مع وردية |
| `portal_claim_cart` | قفل الطلب لكاشير واحد وإرجاع البنود بالسعر والتوفر الحاليين | `sales.create` مع وردية |
| `portal_release_cart`، `portal_return_cart` | إعادة الطلب للطابور أو للموظف | `sales.create` مع وردية |
| `portal_settings_get`، `portal_settings_save` | الإعدادات | access / settings |

### الربط مع الفاتورة

عند الاستلام ينشئ الكاشير تبويب سلة جديداً ويرسل `uuid` الخاص به إلى `portal_claim_cart`. بعدها يعمل `pos_save_draft` و`pos_checkout` **بلا أي تعديل**. trigger على `sales` يحوّل الطلب إلى CONVERTED عندما تُرحَّل فاتورة بنفس `uuid`. إذا أُلغيت السلة أو أُغلقت الوردية قبل الدفع يعود الطلب إلى SENT.

### ضمانات يجب اختبارها

- كاشيران يضغطان «استلام» معاً: ينجح واحد فقط.
- إعادة الإرسال بسبب ضعف الشبكة لا تنشئ طلباً ثانياً (نفس `uuid`).
- لا يرى المستخدم طلبات فرع آخر.
- عند وضع «مخفي» أو «مستوى» لا يخرج أي رقم كمية من الخادم.
- لا يظهر أي حقل تكلفة في أي دالة `portal_*`.

الـ migrations تأخذ الأرقام التالية بعد آخر رقم في المستودع (ظهر لي 106)، ومعها rollback وtest لكل واحدة، وتُطبق على قاعدة الاختبار بعد موافقتك.
