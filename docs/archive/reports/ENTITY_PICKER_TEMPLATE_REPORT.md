ملاحظة: الحالة الحالية في `PICKER_CONSOLIDATION_REPORT.md`.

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

| Commit | المحتوى |
|---|---|
| `0c2c6f2dc634d90507877a6af15b792f5a9d5b75` | مفاتيح ترجمة عربية/إنجليزية للأنواع الثمانية |
| `f31f4bc784d27c279a315ba920c581a3a26cff3d` | LookupFieldSpecs للأنواع الثمانية |
| `2b6a205443706d8791640d2cd7c010f5f647ff12` | اختبارات specs والقدرات وقيود quick-create |
| `f5f93c5414ec7f0792a799563e2a1d8ee53a3c17` | تحديث اختبار اتساق quick-create |
| `48e33e017e6af807e36a909c804d78fa487a1ebe` | توسيع حارس AppEntityPicker إلى كامل features |
| `18bf4c833e9a3979051d691382b394dbd5318fb5` | توثيق نطاق options في حقل السمات دون تغيير الحفظ |
| `30baaa8cb73156f3e3c8a83b976c23da6d0829a4` | تفعيل quick-add للأنواع الثمانية بعد إثبات وجود full editor handlers |
| `1f6bc35681d234cfe8ef2e30f82af45022ba9732` | مفاتيح إجراء quick-add للأنواع الثمانية |
| `ead151fe60a5787e1e3af8c6e9835621be2ce824` | ربط lookup specs بمحررات quick-add الكاملة |
| `748a456b4de56e52ea965e5f6cceea0466086070` | إبقاء sizeGroups/sizes وحدهما بلا quick-create في اختبار الاتساق |
| `8ba1ce8471decc6f4a1d742f2736758b5a126f0e` | تحديث اختبار منسق quick-add |
| `1c790ad5cb6b6e134532c05fc54cd5f06ab1a489` | إضافة قالب منتقي الكيانات العام بمستوى catalog |
| `8d8a22c3fc1a99899f647c7cb6288e72f6b50440` | تحويل LookupPickerField لاستخدام القالب العام |
| `4a81b2e7932a767a5ab6c8505a8d3ad20dab2bc7` | استخدام منتقي catalog العام لخيارات Attributes scoped |
| `e71b62cf21bbf62edd02e97677cb1ff7b25bb094` | إضافة CatalogEntityPickerCubit المستقل عن CatalogLookupKind |
| `73307cab0142c3bf3e5cad7ba38ec46a7ce73432` | إضافة adapter Stateful للقالب العام |
| `e239216529c5b1c3ce52d34f9d67f241a457d5d0` | ربط حقول Attributes بالـCubit العام |
| `4c3c27b390df723b0a70af3f60205bda4a31825f` | تحديث حارس AppEntityPicker لملكية catalog العامة |
| `f1964ee18ca8ac70503f8719a20765c433ecae3e` | اختبار Cubit العام |
| `1bb063368032cea6b29521facb2176091d9d23b3` | انتظار إغلاق Cubit في الاختبارات |
| `954bc0a4c28f13f5cdc683cb8a6c4c6827049851` | توثيق القالب العام وخيارات Attributes |
| `af57807ce2cdc42dbab245a79fea96e44cc22d61` | اختبار عزل خيارات Attributes حسب `option_set_id` |
| `5eb10aa1c6c8f25e2e6050ff0e5c848f74f38658` | إزالة تكرار تسمية حقل Attribute فوق القالب المشترك |
| `3efb29e8e8005673729e010c261d0812c6e42fbf` | استثناء CAT-02 الضيق لعقدة القالب المشترك مع اختبار سماح/رفض |
| `be9839206f132bb502cced8cab3d99172f6411e5` | تدقيق دليل الجداول ومقارنة نطاق PR #96 مع baseline الحالي |
| `d6c35b1b40b447de84f1a9cfd3f6b051d847ff6d` | اختبار وجود محررات quick-add للأنواع الثمانية |
| `cfee9d36a0b25aaafb4f66be9df231a07c9827dd` | تصحيح تقرير quick-create وإثبات handlers الكاملة |
| `95e20b4ef65c91dc15444acca20ac0b6f055f024` | تنسيق اختبار quick-add |


## 8.1 مزامنة vscode بعد PR #132

- دُمج رأس `vscode` عند `58284690ef180b9a884b01f0adfcbb4154b3ecb7` داخل فرع القالب بدمج Git حقيقي (merge commit، دون rebase أو force-push).
- Merge commit: `6300197a0fb3ab1c428c73348c6222b8382ef12f`، والأب الأول هو رأس القالب السابق `e10a5962b168afab5fbd6ac8f2d7344001a57c1d` والأب الثاني رأس vscode أعلاه.
- حُفظت تغييرات #132 كما هي في SKU والباركود والوصف واختباراتها. ملفات التغييرات المدمجة: `docs/audits/ENTITY_PICKER_CONSUMERS_AUDIT.md`, `docs/archive/reports/PRODUCT_PAGE_FINAL_REPORT.md`, `lib/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart`, `test/features/catalog/products/details/barcodes/barcode_variant_card_responsive_test.dart`, `test/features/catalog/products/details/description/product_description_block_test.dart`, `test/features/catalog/products/details/images_publish/product_detail_placeholders_responsive_test.dart`, `test/features/catalog/products/details/shell/product_details_shell_responsive_test.dart`, `test/features/catalog/products/details/variants/sku_generator_test.dart`.
- حُفظ حذف upstream للملف `supabase/migrations/20261208000000_cat02_product_description.sql` كما هو، بناءً على موافقة المستخدم الصريحة على إدخال تغييرات #132 المتعارضة مع الحظر السابق. لم تُنشأ migration جديدة أو تُنفذ على قاعدة بيانات.
- لا توجد ملفات مشتركة بين تغييرات #132 وملفات تغييرات القالب؛ لذلك لم يلزم حل تعارض نصي يدوي. لم يتغير أي ملف آخر من المسارات المحمية خارج تغييرات #132 الواردة أعلاه.

## 9. التحقق والقيود

- **الدليل المطلوب لتشغيل CI الملغى [48199880244](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48199880244):** سجلات وظيفة Analyze وshards تُظهر `The operation was canceled` أثناء إعداد Flutter قبل خطوة Analyze أو `Run test shard`. سجل CI gate يطبع `QUALITY_RESULT: cancelled` و`TESTS_RESULT: cancelled` ثم `Quality job did not succeed: cancelled`. لذلك حالة gate `failure` نتيجة إلغاء الوظائف التابعة، وليست فشل اختبار أو فشل Analyze.
- لم يُشغّل Flutter محلياً في بيئة العمل هذه.
- التحقق من قاعدة بيانات حية غير منفذ، ولم تُنفذ migrations أو تغييرات schema.
- تحقق Chrome/runtime: `NOT_VERIFIED_RUNTIME`.
- رأس المزامنة الحالي `6300197a0fb3ab1c428c73348c6222b8382ef12f`. تشغيل CI بدأ على هذا الرأس؛ لا يُعد التشغيل السابق على `e10a5962b168afab5fbd6ac8f2d7344001a57c1d` دليلاً على الرأس المدمج. تُسجل نتيجة CI النهائية فقط بعد اكتمال Analyze وshards 0–4 وCI gate على SHA واحد مطابق لرأس PR.
- لا يُعلن `DONE` لأي بند قبل CI أخضر على رأس PR النهائي؛ البنود التي تعتمد على تشغيل التطبيق أو Chrome تبقى `NOT_VERIFIED_RUNTIME` حتى اختبارها فعلياً.
