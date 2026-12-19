# تقرير توحيد منتقيات الاختيار وتنظيف المالية

- المستودع: `AhmadKabawa/my_accounting_software`
- الفرع الأساسي: `vscode`
- فرع العمل: `fix/picker-consolidation-finance-cleanup`
- Draft PR: [#248](https://github.com/AhmadKabawa/my_accounting_software/pull/248) — لم يُدمج.
- PR #140: [fix/product-type-entity-picker-migration](https://github.com/AhmadKabawa/my_accounting_software/pull/140) بقي مفتوحاً وغير مدموج؛ أُضيف إليه تنبيه بتداخل محتمل في ملف SizeSystem.
- SHA التنفيذ الذي فُحص في GitHub Actions: `79cdc1418fc5d5a044190e575f7bfe8c9d27288a`.

## الحالة قبل / بعد

| المكوّن / الشاشة | قبل | بعد |
|---|---|---|
| CoreEntityPickerField | واجهة Core فوق AppEntityPicker | لم يتغير توقيعه العام؛ Single/Multi، options/selected/onChanged، remote search، pagination، quick add، filters |
| AttributeUnitPicker | SearchableDropdown<AttributeUnitChoice> | CoreEntityPickerField<int> مع تحويل محلي إلى AppEntityOption |
| AttributeOptionSetPicker | SearchableDropdown<AttributeOptionSetChoice> | CoreEntityPickerField<int> مع FormField/required/locked/clearable والحفاظ على الخيار الحالي غير النشط |
| SizeSystem picker | SearchableDropdown<SizeSystem> | CoreEntityPickerField<int>؛ GetSizeSystemsUseCase وpageSize=100 وحالة active محفوظة |
| Pricing filter | AppEntityPickerAdapter<int> | CoreEntityPickerField<int> مع تمرير البحث البعيد |
| AppEntityPickerAdapter | adapter مستخدم في التسعير | أزيل بعد نقل المستهلكين الثلاثة: pricing_filter_pickers وprice_list_editor_dialog وpricing_rule_v2_editor_sections |
| AppLookupPicker | مكوّن قديم | أزيل مع ملفاته واختباره |
| LookupMultiPicker / LookupSinglePicker | wrappers قديمة | حُذفت الملفات والتصديرات والاختبارات المباشرة |
| CategorySelectionPicker / LookupFilterBar | مكونات قديمة | حُذفت؛ لم يظهر مستهلك متبقٍ في lib في Analyze |
| SearchableDropdown | مكوّن قائم | بقي كما هو، وكذلك app_searchable_dropdown_test.dart |
| Currency preview | try/catch يبتلع الخطأ وMoney.parse بمعرّف 0 | CurrencyRoundingPreview يتحقق أولاً من decimalPlaces/increment ثم يستخدم MoneyRounding.apply(Decimal)، دون معرّف وهمي أو استثناء مبتلع |
| Exchange rate equation | نص حرفي داخل list config | ExchangeRateEquation ومفتاح ترجمة بمتغيرات from/rate/to مع Bidi |
| Exchange rates list config | يتجاوز حد 250 سطراً | نقل data section وإجراءات الصف إلى exchange_rates_list_data_section.dart؛ الأعمدة والفلاتر لم تتغير |
| createdBy | أول 8 أحرف من UUID | بقي كما هو؛ يحتاج مصدر أسماء مستخدمين لاحقاً |

## الصلاحيات والنطاق

لم تتغير صلاحيات Master Data أو Catalog أو Finance أو FX، ولم تُنشأ migration أو dependency. لم تُلمس ملفات CAT-05 أو فرع docs/single-use-component-audit أو feat/picker-generalization. لم تُحرر ملفات docs/audits/*.

## ما حُذف

- LookupMultiPicker وLookupSinglePicker وCategorySelectionPicker وLookupFilterBar وAppLookupPicker.
- ملفات اختبار AppLookupPicker واختبارات wrappers القديمة.
- AppEntityPickerAdapter واختباره المباشر إن وجد؛ لم يبقَ له مستهلك بعد النقل.
- أزيلت التصديرات القديمة من barrels.
- حارس legacy_lookup_wrapper_usage_test يطابق الأسماء القديمة كمعرّفات كاملة وحدود كلمات، حتى لا يخلط LookupSinglePickerField المسموح به بالاسم المحذوف.

## ما بقي

- SearchableDropdown وapp_searchable_dropdown_test.dart.
- AppEntityPicker وCoreEntityPickerField.
- LookupPickerField وLookupSinglePickerField وLocalLookupPickerField.
- CatalogEntityPickerField وCatalogEntityPickerCubit.
- AppChipSelect وAppDropdownMenu.
- المستهلكون الستة الذين ظهروا في تقرير الحارس يستخدمون بالفعل LookupSinglePickerField؛ لم يكونوا مراجعاً للـwrapper المحذوف.

## الاختبارات

- محرر الخصائص: required/locked، الخيارات غير النشطة الحالية، clearable، والمصفوفة 360/600/900/1200 مع RTL/LTR وفاتح/داكن.
- SizeSystem: المصدر وحالة active وpageSize=100 والاختيار، مع المصفوفة نفسها.
- التسعير: تمرير البحث البعيد والمصفوفة نفسها.
- Currency preview: القيم الصحيحة، decimal places غير صالح، increment غير صالح، halfUp/up/down، وعدم ابتلاع الاستثناء.
- Exchange rate equation: العربية والإنجليزية وRTL/LTR.
- حارس المكونات القديمة والاختبارات المعمارية لم تُضعف.

## CI على SHA التنفيذ

[Flutter CI — Run #50414098540](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50414098540)

| الوظيفة | النتيجة | التفاصيل |
|---|---|---|
| Analyze | Success | نجح على SHA التنفيذ |
| Full tests shard 0/5 | Success | نجح |
| Full tests shard 1/5 | Failure | P-06 بسبب exchange_rate_editor_dialog.dart (399 lines) وproduct_pricing_dialogs.dart (313 lines) |
| Full tests shard 2/5 | Success | نجح |
| Full tests shard 3/5 | Failure | catalog_lookup_kind_consistency_test: إسقاط query المتوقع لا يطابق المصدر |
| Full tests shard 4/5 | Success | نجح |
| Targeted test | Skipped | لم يُطلب workflow_dispatch مستهدف |
| CI gate | Failure | نتيجة إخفاقي shard 1 و3 |

### مقارنة خط الأساس

[Flutter CI على vscode — Run #50404327865](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50404327865) يُظهر الإخفاقين نفسيهما:
- P-06 في exchange_rate_editor_dialog.dart وproduct_pricing_dialogs.dart.
- catalog_lookup_kind_consistency_test.

هذان الإخفاقان موجودان على vscode قبل هذه المهمة، والملفان غير داخل نطاق التعديل؛ لذلك لم أعدّلهما. كما ظهر إخفاق عابر مرة واحدة في lookup_picker_cubit_test على تشغيل وسيط، ثم مرّ الاختبار في التشغيل الأحدث دون تعديل له.

## بنود «يلزم قرار»

- createdBy يعرض 8 أحرف من UUID؛ يلزم مصدر أسماء مستخدمين لاحقاً.
- PR #140 مفتوح وغير مدموج؛ قد يتعارض تغييره مع ترحيل SizeSystem في هذا الفرع.
- لا توجد مستهلكات متبقية معروفة لـ CategorySelectionPicker أو LookupFilterBar في lib، لذلك لم يُعد أي منهما.

## ما لم يُتحقق منه

- لا توجد بيئة تشغيل محلية؛ لم أشغّل Flutter محلياً.
- dart format لم يُشغّل محلياً؛ لا أدّعي نجاحه.
- Chrome/runtime والتحقق البصري اليدوي غير متحققين.
- لا يوجد تشغيل Flutter CI أخضر على SHA التنفيذ بسبب إخفاقي خط الأساس المثبتين أعلاه.


## متابعة إصلاح CI

بعد قراءة سجلات Run #50415133302 ومقارنة خط الأساس، عولجت أسباب الإخفاق التي كانت تمنع البوابة من النجاح:

- تم فصل دوال التحقق والحفظ من `exchange_rate_editor_dialog.dart` إلى part file مستقل؛ الملف الأساسي أصبح 272 سطراً والجزء الجديد 135 سطراً، مع بقاءهما ضمن المكتبة نفسها.
- تم استخراج `ProductPriceForm` من `product_pricing_dialogs.dart` إلى `product_price_form.dart`؛ الملفان أصبحا 141 و182 سطراً.
- تم تحديث `catalog_lookup_kind_consistency_test.dart` لتوحيد المسافات البيضاء قبل فحص projection، بدلاً من ربط الاختبار بتنسيق الأسطر، مع الحفاظ على التحقق من نفس أعمدة الإسقاط.

هذه التغييرات لا تعطل P-06 ولا تتجاوز اختبار الكتالوج؛ إنها تعالج أسباب فشلها. أُرسلت إلى الفرع، ويجب اعتماد نتيجة CI التالية على آخر SHA قبل إعلان اكتمال الإصلاح. لم أشغّل Dart/Flutter محلياً.


## النتيجة النهائية بعد إصلاح CI

> هذا القسم هو المرجع النهائي لحالة CI، ويحل محل نتائج التشغيل التاريخية المذكورة أعلاه.

- آخر SHA تم التحقق منه: `c4792522476ec3b79b6b566375b5cdbabc1d2042`.
- التشغيل النهائي: [Flutter CI — Run #50425083237](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50425083237).
- النتيجة الإجمالية: **Success**.
- Analyze: Success.
- Full tests shards 0/5, 1/5, 2/5, 3/5, 4/5: **كلها Success**.
- CI gate: **Success**.
- Targeted test: Skipped وفق إعدادات الـworkflow؛ تغطية التحقق الأساسية جاءت من Analyze ومصفوفة الاختبارات الكاملة.

تم إصلاح ملاحظات P-06 بتقسيم الملفين المتجاوزين حد الأسطر، كما تم جعل فحص catalog projection غير حساس لتوزيع المسافات والأسطر. وظهر أثناء Analyze استخدام محمي لـ`State.setState` من extension بعد استخراج منطق الحفظ؛ تم تعديل الاستدعاء لتمرير callback من State subclass، ثم نجح Analyze والاختبارات الكاملة على SHA النهائي.

## حالة التسليم

- التنفيذ ورفع التغييرات مكتملان على فرع العمل.
- PR #248 ما زال Draft ومفتوحاً وغير مدموج، وقاعدته `vscode`.
- لم أدمج التغييرات في `vscode`، ولم أغير PR #140.
- لا تزال مراجعة بشرية وقرار دمج PR مطلوبين.
- لم يتم تشغيل Flutter محلياً أو إجراء تحقق Chrome/بصري يدوي؛ نجاح CI لا يُعد ادعاءً بإتمام هذه الفحوص.
