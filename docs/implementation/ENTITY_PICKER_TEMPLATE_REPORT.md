# تقرير استكمال قالب منتقي الكيانات

## 1. بيانات التنفيذ

- الفرع: `feat/picker-template-stream-1`
- الفرع الأساس: `feat/product-page-completion`
- Base SHA: `f0204778fccee2936d7beab5e876a1e391660fa6`
- آخر SHA موثق عند إعداد هذا التقرير: `5271df1e2a4dbb77f2183e4ebbbd1054a95d1eed`
- Draft PR: https://github.com/AhmadKabawa/my_accounting_software/pull/124
- التاريخ: 2026-12-08
- التحقق المحلي: `NOT_VERIFIED` — لا توجد بيئة Flutter محلية في هذا المسار.
- تشغيل CI للـSHA التنفيذي أعلاه: https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599 — كان قيد التنفيذ عند إعداد التقرير؛ لا توجد نتيجة خضراء مثبتة بعد.

## 2. حالة عناصر العمل

| العنصر | الحالة | Commit SHA | رابط CI | الاختبارات |
|---|---|---|---|---|
| Core picker: زر المسح، الأيقونات، التحميل، tokens | PARTIAL | `70a83a2c0d5b926b97a771196a26fd41e07ee309`, `1bfa68d4ce803a8dd373416117f5f6688dea9def`, `5271df1e2a4dbb77f2183e4ebbbd1054a95d1eed` | [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599) | زر المسح كان يستخدم `AppIconButton` و`CatalogUiKeys.clearSelection` قبل هذا التنفيذ؛ أضيف token لتأخير البحث واستبدل مؤشر التحميل الخام في لوحة الألوان. لم تثبت CI بعد. |
| دعم القوائم المحلية داخل القالب | PARTIAL | `b4e2f06af1c88b08e45cbb0b5dc4de9f6fd5f832`, `316338a929d8c794e2c70f648b54140baaa8ce16` | [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599) | أضيف `LookupPickerCubit.fromItems` و`LocalLookupPickerField`؛ أضيف اختباران لتحديث snapshot والاحتفاظ بالاختيار، ووُحّد debounce مع Core token. لم تثبت CI بعد. |
| ترحيل اختيار اللون المرجعي | PARTIAL | `8230e74755f2d83ea4cb10229971735d51b3d213`, `7c254f5378cd22518ecbab51c51769c78f542e3a`, `3d9141640375247afecc85def1066e0950831722` | [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599) | يستخدم المحرر ومؤلف التركيبة `ProductColorReferencePicker` فوق `LocalLookupPickerField` مع spec اللون الموجود والفلاتر والترتيب والإضافة السريعة. لم تثبت CI بعد. |
| ترحيل مجموعات ومقاسات المنتج | PARTIAL | — | [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599) | متوقف عند اعتماد نوعي lookup غير الموجودين حالياً: `CatalogLookupKind.sizeGroups` و`CatalogLookupKind.sizes`. لم يُستخدم نوع بديل مضلل ولم تُحذف إمكانية اختيار المقاسات. |
| التصنيفات في شاشة التفاصيل | PARTIAL | `74b0225a9f38f464ba9d80644bc9e7d55cc09f70` | [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599) | الحقل يستخدم القالب المشترك، مع مسار هرمي متعدد المستويات وإضافة سريعة تمر عبر `ProductDetailsQuickAdd`. لم تثبت CI بعد. |
| Wizard | PARTIAL | `51c2749858fca5104d102fb2f23bd1e98ff8cb91`, `235e37d29b3e6fc8043ec16d8c8a6a3d31e800e0`, `5271df1e2a4dbb77f2183e4ebbbd1054a95d1eed` | [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599) | حقول الأساس والتصنيف تستخدم Lookup template؛ أصلح تمرير QuickAdd للتصنيفات والأجناس، وعرض المسار الهرمي الكامل باستخدام العناصر المعروفة. لم تثبت CI بعد. |
| حارس الاستخدام المباشر | PARTIAL | `627a63b06eddcbf67621973e1697343294de08e8` | [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599) | لا يسمح باستخدام مباشر جديد خارج تنفيذ القالب وحقلي المقاسات المسمّيين في الاستثناء التقني. لم تثبت CI بعد. |
| مؤلف تركيبة اللون | PARTIAL | `52c7eb83015f9cceed318dbdbc26a3ec3493ffa7`, `5900a56bc1b9e9ce4291f80565dc05253d61947a` | [CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47984176599) | أضيف تكرار الجزء مع نسخ نسب الألوان، وعدم نسخ الروابط التاريخية غير الفعالة، وتوليد اسم فريد عند تكرار الجزء أكثر من مرة؛ أضيفت ثلاثة اختبارات payload واختبار widget للإضافة والحذف داخل الجزء. لم تثبت CI بعد. |
| تدقيق المستهلكين والحذف | PARTIAL | — | لا ينطبق | لم يُحذف أي مكوّن. لم توفر عمليات البحث المتاحة نتائج شاملة قابلة للتحقق في `lib` و`test` و`docs`؛ لذلك لم يُدّعَ انعدام المستهلكين. |
| تحقق Chrome/runtime | NOT_VERIFIED_RUNTIME | — | غير متاح | لم تُنفذ جلسة تشغيل Chrome في هذا المسار. |

## 3. جرد الاستخدام المباشر وتدقيق المستهلكين

### الملفات التي ما زالت تستدعي `AppEntityPicker<` مباشرة

| الملف | الغرض | الحالة |
|---|---|---|
| `lib/app/core/presentation/widgets/app_entity_picker/app_entity_picker_field.dart` | تنفيذ Core الفعلي للمكوّن | موضع التنفيذ المسموح؛ يجب أن يبقى المصدر الوحيد داخل القالب |
| `lib/app/features/catalog/products/details/sizes/presentation/sections/sizes_group_picker.dart` | اختيار مجموعة مقاسات مفردة | استثناء تقني مؤقت؛ ينتظر إضافة نوع lookup للمجموعات |
| `lib/app/features/catalog/products/details/sizes/presentation/sections/sizes_selected_group_card.dart` | اختيار متعدد للمقاسات داخل المجموعة | استثناء تقني مؤقت؛ هذا عنصر تفاعلي يختار المقاسات فعلياً، وليس بطاقة عرض فقط |

أزيل الاستخدام المباشر من:
- `colors/presentation/components/product_color_editor_component_fields.dart`
- `colors/presentation/sections/product_color_reference_picker.dart`

ولا تستخدم ملفات Wizard و`basic_categories_field.dart` المنتقي مباشرة؛ تستخدم `LookupPickerField` أو `LookupSinglePickerField`. الحارس يفحص شجرة `details/` كاملة، ويستثني فقط تنفيذ القالب نفسه وحقلي المقاسات المحددين أعلاه.

### تدقيق المستهلكين للمكونات التي عُدّل تنفيذها

| الصنف | نتيجة البحث/المستهلكون المعروفون | قرار الحذف |
|---|---|---|
| `ProductColorEditorComponentFields` | تعريف الصنف + استدعاء من `ProductColorEditorComposition`؛ لم يثبت البحث الشامل لكل `lib/test/docs` | لم يُحذف |
| `ProductColorReferencePicker` | تعريف الصنف + استخدام من `ProductColorComponentRow` ومن `ProductColorEditorComponentFields` | لم يُحذف |
| `LookupPickerField` | مستهلك مركزي للقالب؛ توجد مستهلكات في تفاصيل المنتج | لم يُحذف |
| مكونات المقاسات القديمة | ما زالت تنفذ اختياراً فعلياً ولا يوجد بديل مطابق في القالب قبل إضافة أنواع المقاسات | لم تُحذف |

لا توجد عملية حذف لأي ملف قديم في هذا المسار. نتائج بحث GitHub غير الكاملة لا تُستخدم كدليل على صفر مستهلكين.

## 4. القرارات R20–R27

- **R20:** تُرحّل اختيارات الألوان والمقاسات إلى القالب وفق طبيعة العلاقة؛ أُنجز ترحيل الألوان، وتأجلت المقاسات لغياب نوعي lookup في domain.
- **R21:** عنصر العرض فقط يستخدم Core display widget؛ بطاقة المقاسات الحالية تظل تفاعلية لأنها تختار المقاسات فعلياً.
- **R22:** يحتفظ مؤلف تركيبة اللون ببنيته؛ الاختيار المفرد للون المرجعي وحده يستخدم lookup template.
- **R23:** لا استثناءات عامة؛ الاستثناء التقني الوحيد المسمى هو حقلا المقاسات إلى حين توفير نوعي lookup الصحيحين.
- **R24:** القراءة للمستخدم المسجل، والكتابة تتطلب `catalog.manage`؛ الإضافة السريعة في اللون وWizard تمر عبر منسق الصلاحيات المشترك أو المنسق المتخصص.
- **R25:** لا حذف للمكونات القديمة دون إثبات انعدام مستهلكيها في `lib` و`test` و`docs`.
- **R26:** عند غياب مكوّن Core مطابق يستخدم أقرب بديل قائم وتوثق الفجوة؛ أضيف `LocalLookupPickerField` للقوائم المملوكة للميزة بدلاً من نسخ منتقي جديد.
- **R27:** تحقق Chrome/runtime حالته `NOT_VERIFIED_RUNTIME` ولا يمنع إكمال الأعمال الأخرى.

## 5. طلبات للمسارات الأخرى

1. **طلب إلى مالك طبقة Catalog Lookup:** إضافة `CatalogLookupKind.sizeGroups` و`CatalogLookupKind.sizes` إلى `lib/app/features/catalog/products/domain/entities/catalog_lookup.dart`، مع تحديد قدرات كل نوع وربط الجدول/العمود والترتيب واختبارات repository/use-cases. هذا الملف خارج ملكية Executor 1؛ لا يمكن ترحيل المقاسات بأمان قبله.
2. بعد إضافة النوعين، يضاف `LookupFieldSpecs.sizeGroup` و`LookupFieldSpecs.size` وتُرحّل الحقول في مجلد `sizes/` ثم تزال استثناءات الحارس.
3. لا توجد تعديلات مطلوبة من Executor 2 على تبويبات المنتج؛ لم تُلمس ملفات attributes أو description أو product_type أو sku أو barcode.

## 6. الفجوات المعروفة

1. لا يمكن إغلاق ترحيل المقاسات قبل توفير نوعي lookup الصحيحين في domain خارج نطاق ملكية هذا المنفذ.
2. `sizes_selected_group_card.dart` ليست display-only: تحتوي اختيار مجموعة واختياراً متعددّاً للمقاسات؛ تحويلها إلى عرض فقط سيزيل وظيفة تحرير مطلوبة.
3. لم تُثبت نتيجة CI النهائية؛ لا تصنف أي بند تنفيذي على أنه `DONE` قبل نجاح format وanalyze وشظايا الاختبارات الخمس وCI gate على SHA النهائي.
4. لا يوجد تحقق Chrome/runtime.
5. تدقيق صفر المستهلكين لم يكتمل؛ لم تحذف مكونات قديمة.
6. لم تُنفذ migrations أو تغييرات schema أو تطبيق SQL؛ لا يضيف مؤلف التركيبة أي عمود جديد.
