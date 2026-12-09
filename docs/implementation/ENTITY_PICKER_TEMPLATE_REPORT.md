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
- آخر Push CI معروف على هذا الرأس: [Run 48183927823](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48183927823) — `success`.
- تشغيل Pull Request للـbaseline: [Run 48183275329](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48183275329) — `success`.
- لم تظهر في نتائج التشغيلين أعلاه إخفاقات shards 0 أو 3؛ ولا توجد سجلات فشل حديثة تدعم تشخيص سبب جذري. لذلك لا يُنسب سبب إلى إخفاقات `e8c8a38` القديمة.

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
- التشغيل الحالي [Run 48198574174](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48198574174) على SHA `3efb29e8e8005673729e010c261d0812c6e42fbf` قيد التنفيذ، ولا يعد نجاحاً حتى اكتماله.

## 5. خيارات سمات المنتج

الحالة: **PARTIAL** — أصبح العرض يستخدم قالب catalog العام، لكن المصدر والملكية بقيا في Product Attributes كما ينبغي.

- `type_attributes_block.dart` يقرأ خيارات كل تعريف من `_section.options[definition.optionSetId]`؛ لا تُخلط هذه الصفوف مع `CatalogLookupKind`.
- تعرض الخيارات عبر `CatalogEntityPickerCubitField<int>` و`CatalogEntityPickerCubit<int>` العامين، وهما مستقلان عن `CatalogLookupKind` وProducts domain.
- مصدر البيانات يبقى مقيداً بـ`option_set_id` المحدد، وبـ`is_active=true` والترتيب `sort_order,name` في ProductAttributesSection. أضيف اختبار يثبت عزل الخيارات حسب option set واستبعاد غير النشطة.
- لم يتغير `_section.update` أو payload أو حفظ `option_id` و`option_set_id`; لا migrations ولا تغييرات schema.
- حالة هذا البند PARTIAL حتى يكتمل CI النهائي ومراجعة السلوك على التطبيق.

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
| `808982498fafe84c35cd626a2b73e8b1368c1506` | تعطيل quick-add لغياب محررات كاملة |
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
| `30baaa8cb73156f3e3c8a83b976c23da6d0829a4` | تفعيل quick-add للأنواع الثمانية بعد إثبات وجود full editor handlers |
| `1f6bc35681d234cfe8ef2e30f82af45022ba9732` | مفاتيح إجراء quick-add للأنواع الثمانية |
| `ead151fe60a5787e1e3af8c6e9835621be2ce824` | ربط lookup specs بمحررات quick-add الكاملة |
| `748a456b4de56e52ea965e5f6cceea0466086070` | إبقاء sizeGroups/sizes وحدهما بلا quick-create في اختبار الاتساق |
| `8ba1ce8471decc6f4a1d742f2736758b5a126f0e` | تحديث اختبار منسق quick-add |

## 9. التحقق والقيود

- CI baseline على `vscode`: [48183927823](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48183927823) — نجاح قبل تغييرات هذا الفرع.
- CI PR baseline: [48183275329](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48183275329) — نجاح قبل تغييرات هذا الفرع.
- التشغيل السابق [48192166065](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48192166065) على SHA `3665bd086aa2359559d3d137fd6d66e67e298078` — `success`: Analyze وshards 0–4 وCI gate كلها SUCCESS؛ targeted test job كان skipped. هذا يثبت CI على الرأس السابق فقط.
- التشغيل [48196053760](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48196053760) بدأ على SHA `af57807ce2cdc42dbab245a79fea96e44cc22d61`، ثم أُلغي أثناء دفع commit لاحق؛ لا يُحتسب نتيجة نجاح أو فشل للاختبارات.
- كشف Analyze في [48196205744](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48196205744) نقص import لـ`AppKey` على SHA `495767430e9b4877a8464431ab3f94c3fb0789e1`؛ أُصلح في commit `e16bd5afed59ff7ce1d41094401226be9b96b1f9`.
- التشغيل [48196569605](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48196569605) على SHA `a3638853b3ca658daaea5c2e986f01e774bb0e51` كشف فشل CAT-02 في shard 0: الاختبار منع استيراد عقدة القالب المشتركة من مستهلكي details. Analyze وأربعة shards نجحت، وshard 0 فشل؛ لا يُعد التشغيل نجاحاً.
- أُصلح حد CAT-02 في commit `3efb29e8e8005673729e010c261d0812c6e42fbf` باستثناء مستهلكين محددين فقط، مع اختبار إيجابي وسلبي.
- **CI النهائي على رأس الفرع `a1739579d122d433eff2885ab67d71625fd4f4cf`:** [Run 48198825630](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48198825630) — `success`. Analyze وshards 0–4 وCI gate كلها SUCCESS؛ targeted test job كان `skipped` وفق إعداد الـworkflow. هذا التشغيل على نفس SHA الحالي للفرع وPR #131.
- التشغيل [48198666815](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48198666815) كان على synthetic merge SHA أقدم؛ لا يحل محل نتيجة الرأس النهائي.
- لم تُشغّل Flutter محلياً.
- لم يتم فحص قاعدة البيانات الحية أو تنفيذ migrations.
- لا يوجد تحقق Chrome/runtime.
- تم توسيع نطاق الملكية بموافقة المستخدم لنقل واجهة الاختيار المشتركة وإضافة Cubit عام وخدمة اختيار محلية. لم تُنقل orchestration الخاصة بـCatalogLookup إلى shared لأن اعتمادها على Products domain حقيقي.
- **تحديث الحالة بعد CI النهائي:** اجتاز الرأس `a1739579d122d433eff2885ab67d71625fd4f4cf` Analyze وshards 0–4 وCI gate. تبقى مراجعة runtime على التطبيق غير متحققة، كما أن جرد جميع استعمالات `SearchableDropdown` و`AppDropdownMenu` و`AppLookupPicker` على مستوى جميع features غير مكتمل؛ لذلك تبقى البنود المرتبطة بهذين الأمرين `PARTIAL`.
- ملفات wrapper القديمة غير موجودة في شجرة الفرع واختبار عدم وجود مستهلكين اجتاز؛ لم يتم حذف ملفات أخرى بناءً على بحث غير مكتمل.
