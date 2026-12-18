# تقرير توحيد منتقيات الاختيار وتنظيف المالية

- المستودع: `AhmadKabawa/my_accounting_software`
- الفرع الأساسي: `vscode`
- فرع العمل: `fix/picker-consolidation-finance-cleanup`
- الحالة: تنفيذ جزئي؛ لا يُعد هذا التقرير إعلان اكتمال قبل CI أخضر.

## الحالة قبل / بعد

| المكوّن / الشاشة | قبل | بعد هذا التغيير |
|---|---|---|
| CoreEntityPickerField | façade فوق AppEntityPicker | بقي التوقيع والسلوك دون توسيع؛ استخدم مباشرةً في المستهلكين الجدد |
| AttributeUnitPicker | SearchableDropdown<AttributeUnitChoice> | CoreEntityPickerField<int> مع تحويل محلي إلى AppEntityOption |
| AttributeOptionSetPicker | SearchableDropdown<AttributeOptionSetChoice> | CoreEntityPickerField<int> مع حفظ FormField/required/locked/clearable |
| SizeSystem picker | SearchableDropdown<SizeSystem> | CoreEntityPickerField<int>؛ GetSizeSystemsUseCase وpageSize=100 محفوظان |
| Pricing filter | AppEntityPickerAdapter<int> | CoreEntityPickerField<int> مع onQueryChanged |
| AppEntityPickerAdapter | adapter مستخدم في التسعير | أزيل بعد نقل جميع مستهلكيه الثلاثة المكتشفين في CI |
| AppLookupPicker | مكوّن قديم | أزيل مع ملفاته واختباره |
| LookupMultiPicker / LookupSinglePicker | wrappers قديمة | حُذفت الملفات والتصديرات والاختبارات المباشرة |
| CategorySelectionPicker / LookupFilterBar | مكونات قديمة | حُذفت مبدئياً؛ إن كشف CI مستهلكاً في lib تُعاد كما كانت على vscode ويُسجل «يلزم قرار» |
| SearchableDropdown | مكوّن قائم | لم يُحذف ولم يُعدّل |
| Currency preview | try/catch يبتلع الخطأ وMoney.parse بمعرّف 0 | تحقق مسبق من decimalPlaces/increment ثم MoneyRounding.apply(Decimal)، ونص مترجم بمتغيرات مع Bidi |
| Exchange rate equation | نص حرفي في list config | ExchangeRateEquation ومفتاح ترجمة بمتغيرات مع Bidi |
| createdBy | أول 8 أحرف من UUID | بقي كما هو؛ يحتاج مصدر أسماء مستخدمين لاحقاً |

## الصلاحيات والنطاق

لم تتغير صلاحيات Master Data أو Catalog أو Finance أو FX. لم تُنشأ migration أو dependency. لم تُلمس ملفات CAT-05 أو فرع docs/single-use-component-audit أو feat/picker-generalization.

## ما حُذف

- LookupMultiPicker وLookupSinglePicker وCategorySelectionPicker وLookupFilterBar وAppLookupPicker.
- ملفات اختبار AppLookupPicker واختبارات wrappers القديمة.
- AppEntityPickerAdapter أزيل بعد نقل مستهلكي pricing_filter_pickers وprice_list_editor_dialog وpricing_rule_v2_editor_sections إلى CoreEntityPickerField.
- حارس legacy_lookup_wrapper_usage_test سيمنع عودة الأسماء المحذوفة في lib.

## ما بقي

- SearchableDropdown وapp_searchable_dropdown_test.dart.
- AppEntityPicker وCoreEntityPickerField.
- LookupPickerField وLookupSinglePickerField وLocalLookupPickerField.
- CatalogEntityPickerField وCatalogEntityPickerCubit.
- AppChipSelect وAppDropdownMenu.

## بنود «يلزم قرار»

- إذا أظهر CI مستهلكاً لـ CategorySelectionPicker أو LookupFilterBar في lib، يجب إعادة الملف المعني إلى حالته الأصلية على vscode مع barrel export والاختبار؛ لا يُخترع ترحيل.
- createdBy يعرض 8 أحرف من UUID؛ يلزم مصدر أسماء مستخدمين لاحقاً.
- PR #140 مفتوح وغير مدموج وقت بدء العمل؛ ترحيل SizeSystem مستقل وقد يتعارض معه.

## التحقق

- لا يوجد تحقق محلي لـ Flutter أو dart format.
- لا يُعلن نجاح إلا لنتائج GitHub Actions على SHA النهائي.
- Chrome/runtime والتحقق البصري غير متحققين.
- SHA النهائي: يُحدّث بعد آخر commit.
- CI: يُضاف رابط التشغيل والنتائج بعد اكتمال GitHub Actions.
