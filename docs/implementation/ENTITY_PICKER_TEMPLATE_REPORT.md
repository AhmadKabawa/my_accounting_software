# تقرير حالة قالب منتقي الكيانات في الكتالوج

## بيانات التنفيذ

- الفرع: `feat/picker-generalization`
- الفرع الأساس: `vscode`
- Base SHA: `8e1846bf53cc0afb036647ae66432007b4f52bab`
- Draft PR: https://github.com/AhmadKabawa/my_accounting_software/pull/131
- لا يوجد دمج تلقائي.
- لم تُشغّل أوامر Flutter محلياً في هذه الجلسة.
- لا migrations أو تغييرات schema أو service_role.

## قواعد الحالة

- `DONE`: اكتمل التنفيذ وثبت نجاح CI على SHA المعني.
- `PARTIAL`: نُفذ جزء، أو بقي تحقق/اعتماد مطلوب.
- `NOT_VERIFIED`: لم يثبت التنفيذ أو التحقق بعد.

لا تُستخدم `DONE` لأي بند قبل نجاح CI على رأس PR النهائي.

## 1. الاستقرار وPRs السابقة

الحالة: **PARTIAL**.

- رأس `vscode` عند إنشاء الفرع: `8e1846bf53cc0afb036647ae66432007b4f52bab`.
لم تُنسب إخفاقات CI التاريخية إلى سبب جذري من دون سجلات موثقة؛ لا يعتمد هذا التقرير على تشغيلات baseline قديمة لإثبات الحالة النهائية.

### مراجعة PR #96 وPR #130

- [PR #96](https://github.com/AhmadKabawa/my_accounting_software/pull/96) ما زال مفتوحاً وغير مدمج، وقاعدته `8b85b2494e641d840f5507c15f3a4f232c610354`. نطاقه أوسع: تغيير موضع overlay، التعامل مع التمرير وتغيّر metrics، وترحيل مسارات quick-add.
- [PR #130](https://github.com/AhmadKabawa/my_accounting_software/pull/130) ما زال مفتوحاً وغير مدمج، وقاعدته `8e1846bf53cc0afb036647ae66432007b4f52bab`. نطاقه أضيق: إعادة تقييم موضع overlay بعد تغير الارتفاع وإضافة اختبار لهذا الانتقال.
- **التوصية:** المقارنة بين رأس `vscode` ورأس #96 أظهرت أن الفرق المتبقي فعلياً ملف واحد هو `app_entity_picker.dart`؛ في `vscode` أصبح هذا الملف barrel يقسم التنفيذ إلى parts، بينما #96 يحمل النسخة الأحادية القديمة. #130 يستهدف `app_entity_picker_field.dart` في البنية المقسمة. لذلك #96 **مرجح أنه متجاوز/مكرر عملياً** على baseline الحالي، بما في ذلك أغلب ترحيلات quick-add التي دخلت بالفعل إلى `vscode`. أبقِ التوصية بالمراجعة اليدوية، ولا تغلق أي PR تلقائياً. لم يُغلق أي PR.

## 2. LookupFieldSpecs للأنواع الثمانية

الحالة: **PARTIAL** — أضيفت التعريفات والترجمات والقيود، وثبت نجاح CI على SHA `3665bd086aa2359559d3d137fd6d66e67e298078` (Run `48192166065`). لا يوجد تحقق من قاعدة بيانات حية؛ الدليل هو snapshot التصميم وdatasource.

تحقق الجداول والإسقاطات: أسماء الجداول الثمانية موجودة في snapshot `docs/backend/DATA_MODEL.md`، ولكل نوع projection صريح في `CatalogLookupRemoteDataSourceImpl._selectFor` مع اسم endpoint من `CatalogLookupKind.table`. هذا يثبت وجودها في snapshot التصميم/الاستخراج وفي إعداد datasource؛ لم يُجرَ استعلام على قاعدة بيانات حية.

| النوع | الجدول | Projection في datasource | QuickCreateKind موجود؟ / QuickAdd مفعّل؟ |
|---|---|---|---|
| ageGroups | `age_groups` | `id,name,min_age,max_age,sort_order` | نعم — handler كامل |
| seasons | `seasons` | `id,name,code,season_type` | نعم — handler كامل |
| collections | `collections` | `id,name,code` | نعم — handler كامل |
| sports | `sports` | `id,name,code,sort_order` | نعم — handler كامل |
| tags | `tags` | `id,name,code` | نعم — handler كامل |
| materials | `materials` | `id,name,code,material_type` | نعم — handler كامل |
| fabricTypes | `fabric_types` | `id,name,code,fabric_category` | نعم — handler كامل |
| careInstructions | `care_instructions` | `id,name,code,care_type,sort_order` | نعم — handler كامل |

أضيفت مفاتيح عربية وإنجليزية للتسمية ولإجراء Quick Add، وربطت الـspecs بالأنواع الثمانية. أثبت فحص `AppQuickCreateLauncher._defaultHandlers` وجود handler كامل لكل نوع؛ كما أن `QuickCreateDialogHandler` معرف كـ`Future<int?> Function(BuildContext, String?)`. لذلك رُبطت الأنواع بـ`QuickCreateKind` وفُعّل Quick Add لها. `QuickCreateSpecs.values` يخص direct adapters (brand/productType) ولا ينفي وجود full-editor handlers في مسار picker.

القدرات تُقرأ من `CatalogLookupKind.capabilities` ولا تُتجاوز في الـspecs:
- `units` و`ageGroups` و`tags`: لا فلتر رمز ولا ترتيب بالرمز؛ يبقى ترتيب الاسم مدعوماً.
- الأنواع الستة الأخرى أعلاه تدعم فلتر الرمز وترتيبه وفق القدرات المعرفة.
- `ageGroups` يخفي حقل الرمز لأن projection لا يحتوي عمود رمز.

الاختبارات التي أضيفت/عُدلت تغطي تعريفات الأنواع، مفاتيح الترجمة، وجود quick-create للأنواع التي لها full editor، ومصفوفة القدرات. وقد تم دفع أول commit لهذا البند قبل بقية التغييرات كي يمكن للمسار C البناء عليه.

## 3. نقل الطبقة المشتركة إلى مستوى catalog

الحالة: **PARTIAL** — نُقلت طبقة تركيب Core picker العامة إلى `lib/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart`، وأضيف `CatalogEntityPickerCubit<T>` مستقل عن `CatalogLookupKind` تحت `catalog/shared/presentation/cubit/`. أصبح `LookupPickerField` الخاص بالمنتجات يستخدم المكوّن المشترك بدلاً من استدعاء `AppEntityPicker` مباشرة، وأصبح guard يفرض أن الاستدعاء المباشر مملوك لقالب catalog العام.

بقيت `LookupPickerCubit` و`LookupFieldSpec` ومرشحات/ترتيب/quick-add داخل `products/details/shared/presentation` لأنها تعتمد فعلياً على `CatalogLookupKind` وuse cases و`ProductDetailsQuickAdd` ومفاتيح ترجمة المنتجات. نقلها كما هي إلى catalog سيكسر حدود الاعتماد بين Features؛ لا تُعد هذه العناصر طبقة عامة. النقل الكامل لهذه orchestration يتطلب عقد lookup مستقل في `catalog` ثم adapter داخل products، وهو تغيير أكبر من نقل واجهة الاختيار المشتركة. لذلك تم نقل الـUI composition والـCubit المحلي العام فقط، مع إبقاء orchestration المملوك للمنتجات داخل الميزة.

## 4. الحارس وجرد واجهات الاختيار

الحالة: **PARTIAL**.

- وُسّع `lookup_picker_template_guard_test.dart` إلى كامل `lib/app/features`، ويسمح باستدعاء `AppEntityPicker<` داخل قالب catalog العام فقط.
- حارس CAT-02 يمنع الاستيراد من feature implementations الأخرى. أضيف استثناء دقيق لاستيراد `catalog_entity_picker_field.dart` من مستهلكين اثنين فقط: `lookup_picker_field.dart` و`type_attributes_block.dart`. الاختبار الجديد يتحقق من السماح لهذين المستهلكين ورفض مستهلك ثالث من details.
- الاستخدامات المؤكدة:
  - `details/pickers/presentation/widgets/lookup_multi_picker.dart` و`lookup_single_picker.dart`: يستخدمان `AppLookupPicker<CatalogLookup>` في سيناريوهات الاختيار المتعدد والمفرد.
  - `details/attributes/presentation/sections/type_attributes_block.dart`: خيارات محلية scoped بـ`option_set_id`، وتحولت الآن إلى `CatalogEntityPickerCubitField<int>`.
  - `details/sizes/presentation/sections/sizes_group_picker.dart`: يستخدم `LookupSinglePickerField`.
  - `details/sizes/presentation/sections/sizes_selected_group_card.dart`: يستخدم `LookupPickerField` متعدد الاختيار.
- لم يكتمل جرد جميع استعمالات `SearchableDropdown` و`AppDropdownMenu` و`AppLookupPicker` على مستوى features؛ لا أعتبر هذا البند DONE ولا أقدم قائمة مستهلكين شاملة من دون دليل كامل.

## 5. خيارات سمات المنتج

الحالة: **PARTIAL** — أصبح العرض يستخدم قالب catalog العام، لكن المصدر والملكية بقيا في Product Attributes كما ينبغي.

- `type_attributes_block.dart` يقرأ خيارات كل تعريف من `_section.options[definition.optionSetId]`؛ لا تُخلط هذه الصفوف مع `CatalogLookupKind`.
- تعرض الخيارات عبر `CatalogEntityPickerCubitField<int>` و`CatalogEntityPickerCubit<int>` العامين، وهما مستقلان عن `CatalogLookupKind` وProducts domain. الـCubit adapter يثبت `selectionMode=single`؛ يقبل قيمة مختارة واحدة كحد أقصى، بينما يبقى `CatalogEntityPickerField` المباشر هو واجهة الاختيار المتعدد.
- مصدر البيانات يبقى مقيداً بـ`option_set_id` المحدد، وبـ`is_active=true` والترتيب `sort_order,name` في ProductAttributesSection. أضيف اختبار يثبت عزل الخيارات حسب option set واستبعاد غير النشطة.
- لم يتغير `_section.update` أو payload أو حفظ `option_id` و`option_set_id`; لا migrations ولا تغييرات schema.
- حالة هذا البند PARTIAL حتى يكتمل CI النهائي ومراجعة السلوك على التطبيق.

### أثر استبدال الشرائح بمنتقٍ منسدل

استُبدل `AppChipSelect` الذي كان يعرض جميع قيم option كشرائح ظاهرة بمنتقٍ منسدل مبني على `CatalogEntityPickerCubitField<int>`. هذا تغيير مرئي في تجربة الاستخدام: أصبحت القيم تظهر داخل قائمة الاختيار عند فتح الحقل بدلاً من استهلاك مساحة الصفحة كشرائح دائمة. لم يُغيّر هذا العمل سلوك الحفظ أو مصدر الخيارات أو نطاق `option_set_id` أو اختيار قيمة واحدة. أضيفت اختبارات widget لمصفوفة العرض 390/768/1366 مع RTL/LTR والفاتح/الداكن، ولحالات required بلا زر مسح، وreadOnly، والقائمة الطويلة. اقتراح مستقبلي فقط: يمكن دراسة عرض القوائم القصيرة (حتى 8 خيارات) كشرائح لتقليل النقرات؛ لم يُنفّذ ذلك ولم يتغير السلوك الحالي.

## 6. Wrappers القديمة

الحالة: **DONE (لا يوجد حذف مطلوب في هذا الفرع)**.

شجرة الملفات على الفرع لا تحتوي ملفات تعريف `basic_lookup_field.dart` أو `basic_brand_field.dart` أو `basic_product_type_field.dart`، واختبار `legacy_lookup_wrapper_usage_test.dart` اجتاز ضمن CI النهائي على SHA `3665bd086aa2359559d3d137fd6d66e67e298078`. لا توجد ملفات wrapper مطابقة متبقية يمكن حذفها بأمان أو حاجة إلى حذف جديد.

## 7. المقاسات وREADME

الحالة: **PARTIAL**.

- `sizes_group_picker.dart` يستخدم `LookupSinglePickerField`.
- `sizes_selected_group_card.dart` يستخدم `LookupPickerField` و`LookupPickerCubit.fromItems`. البطاقة ما زالت تفاعلية وتتيح تحديد المقاسات؛ ليست display-only، لكنها لم تعد استدعاءً مباشراً لـ`AppEntityPicker`.
- تم تحديث README في commit `37347eb73e2c67280686ab7689f11ebc682eef2f` لتوضيح أن callback الإضافة يملكه المستهلك.
- أضيف توثيق قالب الكتالوج العام و`CatalogEntityPickerCubitField` وخيارات السمات المقيدة بـ`option_set_id` في commit `954bc0a4c28f13f5cdc683cb8a6c4c6827049851`.

## 8. Commits على الفرع
## 9. التحقق والقيود

- **الدليل المطلوب لتشغيل CI الملغى [48199880244](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48199880244):** سجلات وظيفة Analyze وshards تُظهر `The operation was canceled` أثناء إعداد Flutter قبل خطوة Analyze أو `Run test shard`. سجل CI gate يطبع `QUALITY_RESULT: cancelled` و`TESTS_RESULT: cancelled` ثم `Quality job did not succeed: cancelled`. لذلك حالة gate `failure` نتيجة إلغاء الوظائف التابعة، وليست فشل اختبار أو فشل Analyze.
- لم يُشغّل Flutter محلياً في بيئة العمل هذه.
- التحقق من قاعدة بيانات حية غير منفذ، ولم تُنفذ migrations أو تغييرات schema.
- تحقق Chrome/runtime: `NOT_VERIFIED_RUNTIME`.
- بعد تحديثات اختبارات widget وتوثيق عقد single-selection والمزامنة المطلوبة، لا يُعد أي تشغيل CI سابق دليلاً على الرأس النهائي. حالة الرأس النهائي تُسجل هنا فقط بعد اكتمال Analyze وshards 0–4 وCI gate على SHA واحد مطابق لرأس PR.
- لا يُعلن `DONE` لأي بند قبل CI أخضر على رأس PR النهائي؛ البنود التي تعتمد على تشغيل التطبيق أو Chrome تبقى `NOT_VERIFIED_RUNTIME` حتى اختبارها فعلياً.
