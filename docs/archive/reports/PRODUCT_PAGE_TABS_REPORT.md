# تقرير تبويبات صفحة المنتج — Phase C

## 1. بيانات التنفيذ

- الفرع: `feat/catalog-stream-2`
- فرع الأساس: `feat/product-page-completion`
- Base SHA: `f0204778fccee2936d7beab5e876a1e391660fa6`
- Merge commits من Executor 1: `ed0ef3d156bd30d2a96bac26248ab4344509ba6c` ثم `9408c51cf30221d379d1ce0ebf381bf9a7f094ba` (أحدث HEAD `03ce8f87360cfd6418db4041cfd511d82130a95d`).
- Final code/test SHA بعد إصلاحات مراجعة CI: `d3e883ff72bf493ad31d8a0e655ba75e38b44927`.
- Draft PR: https://github.com/AhmadKabawa/my_accounting_software/pull/125
- التاريخ: 2026-12-08
- آخر CI متاح وقت تحديث التقرير: [Flutter CI #47987107786](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47987107786) على SHA `678b3c1c8a3221710481bc042462651a16cf297e`؛ انتهى بالفشل. أُصلحت أخطاء هذا المسار بعده، لكن لم يظهر تشغيل CI جديد على SHA النهائي بعد.

## 2. بوابة المزامنة مع Executor 1

- HEAD الذي جرى فحصه ودمجه من `feat/picker-template-stream-1`: `5271df1e2a4dbb77f2183e4ebbbd1054a95d1eed`.
- وُجدت commits مؤهلة تبدأ بـ`feat(picker)` و`refactor(picker)`، ومنها `21c322a38e15eb831bd3f32ee46d29f69a92fe33`.
- HEAD الأخير من Executor 1: `03ce8f87360cfd6418db4041cfd511d82130a95d`. تشغيل CI [#5726](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47985311902) انتهى بالفشل: Analyze نجح، لكن shard 2/5 و3/5 فشلا. لا توجد نتيجة خضراء نهائية.
- دُمج HEAD الأول كـmerge commit مستقل `ed0ef3d156bd30d2a96bac26248ab4344509ba6c`، ثم دُمج التحديث اللاحق HEAD `03ce8f8` كـmerge commit مستقل `9408c51cf30221d379d1ce0ebf381bf9a7f094ba`. لم يوجد أي ملف متداخل بين تغييرات كل تحديث وتغييراتنا اللاحقة، ولم تُسجل تعارضات.
- تم احترام ملكية Executor 1: لم تُعدّل ملفات Core أو shared أو colors أو sizes أو wizard أو basic sections.

## 3. حالة العناصر

| العنصر | الحالة | التنفيذ والاختبارات |
|---|---|---|
| الوصف | PARTIAL | الحقل موجود ومربوط بـProductHeaderSection، حد 2000 مع عداد حي واتجاه RTL/LTR. أضيفت خمسة Widget tests: فارغ، 2000، منع 2001، payload، تحميل القيمة. CI لم يثبت بعد |
| الخصائص | PARTIAL | تمت إضافة مسح للقيم غير المنتمية لتعريفات النوع الحالي، وتفريغ الحالة عند typeId فارغ/صفر. أضيفت اختبارات empty type وtype switch، مع اختبار payload والتحقق المطلوب الموجود. أضيف snapshot للحمولة حتى لا تضيع تعديلات المستخدم أثناء الحفظ. CI مطلوب |
| نوع المنتج | PARTIAL | أضيف `ProductTypeBlock` يستخدم `LookupSinglePickerField` و`LookupFieldSpecs.productType`، ويحافظ على confirmation dialog وسبب typeLocked. لم يُربط كـtab لأن تسجيله يتطلب تعديل enum/registry خارج ملكية Phase C |
| مولد SKU | PARTIAL | أضيف `details/sku/domain/ProductSkuGenerator` و`ProductSkuDraft` مع اختبارات التوليد، تخطي الأجزاء الفارغة، وحفظ manual override. لم أعدّل `details/variants/**` لأنها خارج ملكية Phase C؛ لذلك معاينة SKU الحالية لم تُربط بعد بالمولد الجديد، وما زالت تحتاج إزالة fallback `X` وربط color/size Cubit state وعرض slug في Advanced بواسطة المسار المالك أو بعد توسيع الملكية |
| الباركود | PARTIAL | أضيف `ProductBarcodesSection` وواجهة قائمة متغيرات تعرض factory/internal، مع إضافة factory barcode، وطلب internal عبر B-57، ومنع التكرار، والتعطيل عبر `is_active=false`. أضيف fake-client tests للحالة الفارغة والتكرار وB-57 وتطابق variant_id. الحمولة ترسل العناصر الجديدة/المعدلة/الموقوفة فقط، وتزامن temp IDs وgenerated_barcode_map مع الحفاظ على تغييرات أثناء الحفظ. التوليد الداخلي pending يظهر للمستخدم قبل الحفظ، وإيقاف عنصر غير محفوظ يحذفه محلياً. الواجهة تستقبل scope اختيارياً، لكن builder الحالي لا يمرره؛ لذلك تبقى الشاشة الفعلية placeholder حتى wiring خارجي |
| ترتيب التبويبات والحفاظ على التعديلات | NOT_DONE | يحتاج تعديل ProductDetailsTab والـblock registry والحارس/التنقل؛ هذه الملفات خارج ملكية Phase C المحددة. لم يُنشأ unsaved-changes guard جديد |

## 4. فحص المخطط والباركود

- `products.description` موجود؛ لم تُنشأ migration للوصف.
- جدول `barcodes` مرتبط بـ`product_variants.variant_id`، ويدعم عدة factory barcodes للمتغير، وباركود internal فعالاً واحداً لكل متغير.
- `barcode_type` موجود بالفعل ويمثل symbology؛ لذلك لم تُضف migration أو عمود نوع جديد.
- لا توجد علاقة بين barcode ووحدة تغليف، ولم يُضف أي ربط بالعبوة.
- uniqueness على `barcodes.barcode` على مستوى النظام، وتُجرى المطابقة المحلية على كامل قائمة المنتج قبل الحفظ.
- لم تُطبق أي migration.

## 5. القرارات R33–R39

- **R33 — حد الوصف:** 2000 حرف، مع عداد حي وRTL-safe.
- **R34 — migration مفقودة:** تكتب كملف جديد فقط ولا تطبق؛ لم تظهر حاجة migration في هذا التنفيذ.
- **R35 — نوع الباركود:** لا يضاف عمود؛ `barcode_type` موجود في schema ويدعم تعدد factory barcodes.
- **R36 — بوابة المزامنة:** تم دمج HEAD المسجل من Executor 1 بعد فحص عدم تداخل الملفات. لا يُعلن نجاح الاختبارات قبل CI أخضر.
- **R37 — تعارض التنفيذ:** لم يظهر تعارض في الدمج؛ تم الحفاظ على تنفيذ المواصفة الحالي.
- **R38 — تحقق Runtime:** `NOT_VERIFIED_RUNTIME`؛ لا توجد جلسة تشغيل Flutter محلية.
- **R39 — تكامل التبويبات:** لا يغيّر هذا المسار ملفات shared أو shell/registry خارج الملكية. يُسلّم wiring المطلوب للمسار المالك بدلاً من تعديلها من هذا الفرع.

## 6. Pending migrations

- لا توجد migrations جديدة.
- لا توجد migrations مطبقة.

## 7. Requests for other streams

1. يلزم تمرير `ProductDetailsScope` إلى `BarcodesBlock` من builder الحالي في `lib/app/features/catalog/products/di/product_details_blocks_di.dart` (حالياً builder ينشئ `const BarcodesBlock()`). الملف خارج ملكية Phase C؛ لذلك أضيفت طبقة البيانات والواجهة والـpayload والاختبارات دون تعديل registry.
2. Executor 1: إصلاح [CI #5726](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47985311902) في الملفات المملوكة له، دون تعديل من هذا الفرع:
   - Job `Full tests (shard 3/5)`: `test/core/presentation/widgets/app_entity_picker_test.dart`، اختبار `quick add cancellation is inert and multi add preserves draft` — لم يظهر النص `2 Selected`.
   - Job `Full tests (shard 2/5)`: `test/features/catalog/products/details/colors/product_color_composer_widget_test.dart`، اختبار `adds and removes a color within one composite part` — 3 tooltips متوقعة وظهر 2، مع أخطاء Material أثناء بناء TextField/InkWell.
   - Job `Full tests (shard 2/5)`: `test/features/catalog/products/details/basic/presentation/sections/basic_brand_field_test.dart`، اختبار `open picker adapts from phone to desktop when resized` — `StateError: No element` عند السطر 372.
2. يلزم إضافة Product Type tab إلى `ProductDetailsTab` وترتيب التنقل، وتسجيل `ProductTypeBlock` في `product_details_blocks_di.dart`. تعريف enum داخل `details/shared` خارج ملكية Phase C؛ لم أعدّل هذا المسار.
3. يلزم من مالك `details/variants/**` ربط `ProductSkuDraft` الجديد بمعاينة SKU الحالية، أو توسيع ملكية هذا المسار. تمت إعادة الملفات الثلاثة في `details/variants/**` إلى محتواها الأصلي لتجنب تعديل ملفات خارج الملكية.
4. بعد wiring، يجب التأكد أن وجود product type field في BasicInfoBlock لا يؤدي إلى تكرار غير مقصود، وأن كلا المدخلين يشتركان في نفس `ProductHeaderSection`.

## 8. الفجوات المعروفة

- لم تُشغّل Flutter format/analyze/tests محلياً؛ لا توجد بيئة Flutter محلية.
- لا يصنف أي عنصر DONE قبل CI أخضر على SHA نهائي يغطي الاختبارات الجديدة.
- واجهة الباركود وتسجيل تبويب نوع المنتج ما زالا يحتاجان wiring في ملفات خارج ملكية هذا المنفذ.
- لا يوجد تحقق REST/JWT أو Runtime؛ نتائج الاختبارات لا تثبت صلاحيات قاعدة البيانات.


## 9. مراجعة CI والإصلاحات اللاحقة

- فشل Analyze وبدأت جميع shards على SHA `678b3c1`. أخطاء التجميع في اختبار الوصف كانت بسبب تعريف getter محلي غير صالح ومراجع لم تستدعِ accessor؛ أُصلحت في commitين منفصلين: `2b5f0386d566db5a3e3d00ad390b297bdb195d5b` و`825b293d747eff57252846d941466c08a2dba65d`.
- كشف CI أيضاً مخالفة حدود الملكية: ProductTypeBlock استورد Basic owner مباشرة؛ أُعيد تصميمه كواجهة تستقبل الحالة والتحديث عبر callback وتستخدم shared contracts فقط (`5fe0b41f7352a27782c000f5b34731086b81c782`).
- كشف CI مفتاح ترجمة غير مسجل؛ أزيل enum `ProductTypeKeys` غير المسجل وأعيد استخدام `ProductBasicKeys` المشتركة والمسجلة (`b28db11653d5f98c0643c50976cdd23b124ef896`).
- تجاوز ملف الخصائص حد 250 سطراً؛ نُقلت نماذج `AttributeDefinition` و`AttributeOption` إلى `attribute_value_models.dart` مع الحفاظ على exports، وأصبح الملف 248 سطراً (`fcd0c5c9cd56e62f1c7ce60117e98f613dceaa1f`, `51c0348c251d0a2240a08591eec8141344697715`, `d3e883ff72bf493ad31d8a0e655ba75e38b44927`).
- إخفاقات CI الأخرى في SHA القديم خارج ملكية Phase C وتُسلم للمالكين: `app_entity_picker_test.dart` (لا يظهر `2 Selected`)، `product_color_composer_widget_test.dart` (2 tooltips بدلاً من 3)، و`basic_brand_field_test.dart` (`Bad state: No element` في اختبار resize).
- لم أعدّل Core أو colors أو basic أو architecture tests. لم يُثبت نجاح الإصلاحات بعد؛ يلزم CI أخضر على HEAD النهائي.
