# CAT-02 — جرد الفجوات قبل التنفيذ

- الأساس: vscode؛ فرع العمل: feat/cat02-product-details-v1؛ التاريخ: 2026-12-02.
- مصدر المواصفة الفعلي: docs/design/specs/CAT-02_product_details.md. رأسها يذكر docs/product/CAT-02_product_details.md كموقع رسمي، لكن ذلك المسار غير موجود على vscode؛ لم أنقل الملف.
- V1_SCOPE يحدد الويب منصة البناء والتحقق في V1. الهاتف وWindows هدفا قابلية نقل، ولا تُنسب إليهما نتائج بناء/اختبار أو دعم فعلي في V1.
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

## القرارات المحسومة وحدود الإثبات

1. تركيبة اللون product-specific ومرتبطة بـ`product_color`; لا كيان reusable بين المنتجات. `part_name` تسمية نصية اختيارية للجزء وليست FK؛ NULL تعني اللون للقطعة كاملة.
2. باركود المصدر محصور في `factory` و`internal`؛ لا package barcode. `barcode_type` يظل symbology مستقلاً. المصدران قابلان للعرض والتعديل.
3. المسح عبر HID مع إدخال يدوي؛ الكاميرا خيار مشروط بمراجعة مكتبة الويب والترخيص والتوافق. الطباعة والمسح ضمن V1، ودراسة الطباعة التفصيلية في نهاية المرحلة.
4. الويب منصة البناء والتحقق في V1؛ الهاتف وWindows قابلية نقل فقط حتى بناء/اختبار فعلي.
5. SKU policy ومصفوفة الحقول الإلزامية موضحتان في `CAT-02_live_preview_wireframe.md` §10–11 كاقتراح مفوض للفريق. لا تُعاملان كقيود Backend قبل مطابقة DATA_MODEL والعقود الحية.
6. ما يزال مطلوباً قبل بعض أجزاء التنفيذ: سياسة تعديل متغير مستخدم في حركة مخزون؛ REST/JWT لـB-57 وB-60 واختبار Storage upload/cleanup؛ والتحقق من مكتبة الكاميرا والطباعة/GS1. B-57/B-60 مطبقان ومختبران SQL، فلا تعاد طلب migrations لهما.
7. تصنيف QuickCreate أدناه أولي للكيانات المرجعية في تدفق CAT-02، وليس جرداً شاملاً لكل حقول ERP.
8. لا تُعد الجداول أو RPC دليلاً على اكتمال UI أو API/JWT.


## قرار التنفيذ

- لا إعادة بناء CrudListScreen أو AppFormDialog أو QuickCreate الحالي.
- لا بناء UI للمعاينة قبل اعتماد CAT-02_live_preview_wireframe.md.
- لا تنفيذ SQL/migrations. أي نقص DB يضاف إلى BACKEND_REQUESTS.md.
- لا تُعتبر وجود الجداول أو RPC دليلاً على اكتمال UI أو API/JWT.


## سياسة SKU والحقول الإلزامية

الاقتراح التنفيذي المفصل موجود في `CAT-02_live_preview_wireframe.md` §10–11: SKU بصيغة MODEL-COLOR-SIZE، مع NC/NS وfallback ثابت للمنتج عند غياب model_code، قابل للتعديل اليدوي مع عدم إعادة توليد الصفوف المعدلة يدوياً. الحقول الإلزامية المقترحة: اسم المنتج، النوع، تصنيف واحد على الأقل، متغير واحد على الأقل، SKU فريد لكل متغير، والحقول التي تنطبق عليها قواعد النوع/الجنس/الخاصية المطلوبة. الباركود والصور والوصف اختيارية. هذه سياسة منتج مقترحة تحتاج مطابقة مع قيود Backend قبل اعتبارها شرط حفظ.


## تحديث Backend بعد تطبيق B-57 وB-60 — 2026-12-02

- B-57 `save_product_definition_full` مطبق على مشروع الاختبار ومختبر SQL؛ REST/JWT لم يُتحقق بعد. يغطي الأقسام الأساسية والمتغيرات والباركود وmetadata الصور في RPC واحدة.
- B-60 trigger مطبق ومختبر SQL: يمنع إنشاء/تغيير ارتباط إلى لون غير فعال، ولا يمس الروابط التاريخية التي لم يتغير color_id فيها.
- لم تُلغَ امتيازات DML المباشرة على جداول الأبناء؛ لذلك CAT-02 ملزمة باستخدام B-57 فقط، ولا تستعمل REST table writes أو attach/delete منفصلة.
- يبقى مفتوحاً: REST/JWT وERP16، اختبار Storage upload/cleanup، وسياسة الاستخدامات الأخرى للكتابة المباشرة قبل أي تضييق ACL.
