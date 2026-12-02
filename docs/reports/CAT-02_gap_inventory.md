# CAT-02 — جرد الفجوات قبل التنفيذ

- الأساس: vscode؛ فرع العمل: feat/cat02-product-details-v1؛ التاريخ: 2026-12-02.
- مصدر المواصفة الفعلي: docs/design/specs/CAT-02_product_details.md. رأسها يذكر docs/product/CAT-02_product_details.md كموقع رسمي، لكن ذلك المسار غير موجود على vscode؛ لم أنقل الملف.
- V1_SCOPE يجعل الويب منصة البناء والتحقق الأولى، مع كتابة الكود ليقبل الهاتف وWindows دون ادعاء دعمهما قبل البناء والاختبار. مطلب المهمة الحالي سيُعامل كهدف تصميمي للمنصات الثلاث، وتُسجل نتائج التحقق لكل منصة منفصلة.
- الحالة تعني تنفيذ Flutter، لا مجرد وجود جداول أو RPC.

## الجرد

| # | البند | الحالة | الأدلة والمسارات | الفجوة |
|---|---|---|---|---|
| 1 | المعاينة الحية المنفصلة | غير منفّذ | docs/design/specs/CAT-02_product_details.md §1 (H/W1/W2/T1..T9)، R1؛ lib/app/features/catalog/products/data/datasources/products_remote_data_source.dart (قائمة فقط) | لم يُعثر على شاشة تفاصيل/محرر أو معاينتين حيّتين. |
| 2 | الألوان المركبة وربطها بالقطع | جزئي | docs/backend/DATA_MODEL.md §8 و§17: product_colors وproduct_color_components؛ docs/design/specs/CAT-07_colors.md يذكر أن ألوان المنتج والمركب خارج CAT-07 | القاعدة تدعم المكونات والنسب، لكن محرر التركيبة وربط كل قطعة ومعاينتها غير منفذ في Flutter. |
| 3 | الإضافة السريعة العامة | جزئي | lib/app/core/foundation/quick_create/quick_create_launcher.dart؛ docs/architecture/CORE_MAP.md وCORE_USAGE.md؛ docs/architecture/ADR/0004-feature-imports-through-routes-only.md | الموجود عقد إطلاق QuickCreateKind/QuickCreateLauncher فقط؛ لا يثبت عقد اختيار كامل ببحث/فلترة/ترتيب/مختار/إضافة/استعادة النموذج. |
| 4 | الباركود وSKU والمسح والطباعة | جزئي | docs/backend/DATA_MODEL.md §4.3 و§8 و§17؛ docs/backend/BACKEND_REQUESTS.md B-49؛ CAT-02 T4/T5/N3 | المصدر والنوع والتفرد والتوليد الداخلي موجودة بنيوياً؛ لم يُعثر على واجهة إدارة أو مسح أو طباعة أو مولد SKU في Flutter. |
| 5 | توليد المتغيرات الانتقائي | جزئي | docs/backend/DATA_MODEL.md §8 و§17: product_variants وvariant_key وSKU الفريد وUNIQUE(product_id, variant_key)؛ CAT-02 T4/N2 | القاعدة تمنع التكرار، لكن مصفوفة الاختيار والمولد وتعديل الصفوف حسب الاستخدام ورسالة 23505 غير مثبتة. |
| 6 | مجموعات المقاسات المركزية | جزئي | docs/backend/DATA_MODEL.md §8 و§17: size_groups وproduct_type_size_groups وproduct_size_groups وproduct_sizes؛ docs/design/specs/CAT-07_master_data_common.md C1 | الجداول موجودة، لكن واجهة CAT-02 لاختيار مجموعة ومقاسات جزئية/خارج الاقتراح والوراثة حسب الجنس غير مثبتة. |
| 7 | الإنجاز والنواقص | جزئي | docs/backend/DATA_MODEL.md §8 و§17: product_missing_required وERP28؛ CAT-02 T9 وR10/R11 | لا يوجد مؤشر محسوب من State أو تقرير بالحالات الخمس وروابط الحقول وخطوات الإنجاز الثماني في الواجهة التي تم العثور عليها. |

## الملفات المفحوصة

AGENTS.md ثم CLAUDE.md؛ docs/architecture/ARCHITECTURE_RULES.md؛ docs/architecture/DESIGN_SYSTEM.md؛ docs/architecture/CORE_MAP.md؛ docs/architecture/CORE_USAGE.md؛ docs/backend/DATA_MODEL.md؛ docs/backend/BACKEND_REQUESTS.md؛ docs/product/V1_SCOPE.md؛ docs/design/specs/CAT-02_product_details.md؛ docs/design/specs/CAT-07_colors.md؛ docs/design/specs/CAT-07_brands.md؛ docs/design/specs/CAT-07_master_data_common.md؛ docs/design/SCREEN_BUILD_PLAYBOOK.md؛ docs/architecture/KNOWN_PITFALLS.md؛ docs/architecture/ADR/0004-feature-imports-through-routes-only.md؛ lib/app/core/foundation/quick_create/quick_create_launcher.dart؛ lib/app/core/presentation/widgets/crud_list/crud_list_screen.dart؛ lib/app/core/presentation/widgets/crud_list/crud_list_config.dart؛ lib/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart؛ lib/app/features/catalog/products/data/datasources/products_remote_data_source.dart.

## أسئلة مفتوحة

1. هل التركيبة المركبة كيان كتالوج مستقل reusable أم تركيبة مرتبطة بكل product_color؟ DATA_MODEL الحالي يوثق مكونات مرتبطة بـ product_color_id ولا يثبت جدول كيان تركيب مستقل.
2. قواعد SKU: التطبيع والفواصل، تعدد اللون/المقاس، والحقول الفارغة؛ مؤقتاً اقتراح قابل للتعديل فقط ولا إرسال لقيمة مشتقة قبل اعتماد القواعد.
3. الباركود الداخلي: داخلي فقط أم تداول خارجي؟ لا GTIN/GS1 دون بادئة منشأة مرخصة وتحديد النطاق.
4. الطباعة: حجم الملصق ومحتواه وطرازات/مسارات الطابعات لكل منصة غير محددة.
5. المسح: قارئ HID أم كاميرا هاتف أم كلاهما؟ مؤقتاً عقد إدخال مستقل عن Adapter المنصة.
6. ما تعريف المتغير المستخدم في حركة مخزون والحقول الحرجة المحمية؟
7. ما قائمة الحقول الإلزامية والمنطبقة التي تغذي النسبة؟
8. تصنيف QuickCreate أدناه أولي للكيانات المرجعية في تدفق CAT-02، وليس جرداً شاملاً لكل حقول ERP.
9. save_product_definition/create_product_draft موجودتان، لكن لا أفترض أن RPC الحالية تحفظ كل تبويبات الصفحة دفعة واحدة؛ يلزم عقد payload موحد.
10. هل الهاتف وWindows بوابات قبول V1 أم يقتصر V1 على الويب مع جاهزية معمارية؟ 

## قرار التنفيذ

- لا إعادة بناء CrudListScreen أو AppFormDialog أو QuickCreate الحالي.
- لا بناء UI للمعاينة قبل اعتماد CAT-02_live_preview_wireframe.md.
- لا تنفيذ SQL/migrations. أي نقص DB يضاف إلى BACKEND_REQUESTS.md.
- لا تُعتبر وجود الجداول أو RPC دليلاً على اكتمال UI أو API/JWT.
