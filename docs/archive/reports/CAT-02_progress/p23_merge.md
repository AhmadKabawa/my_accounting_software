# CAT-02 P2+P3 integration progress

## الحالة الحالية المثبتة

- فرع التكامل النهائي: `cat02/p23-integrated`، وPR #220 نحو `integration/pricing-ui-cat02-sales-units`.
- PR #216 (P3) وPR #217 (P2) حالتهما `merged` في GitHub. لا تعتمد الفقرات القديمة أدناه التي كانت تقول إن P2 لم يُدمج؛ هذا الملف هو سجل الحالة الأحدث.
- PR #220 مفتوح وغير Draft، وآخر head عند تحديث هذا السجل: `974a7bbb51129744ba994348e29cf9a4d4f77337`.
- لم يتم دمج PR #220 بعد. لا يوجد ادعاء بأن CI أخضر.
- لا توجد بيئة Flutter محلية في هذه الجلسة؛ جميع نتائج الاختبار من GitHub Actions فقط.
- PR #218 و#219 خاصان بالطباعة، ولم يتم تعديلهما أو دمجهما.

## جدول خطوات التنفيذ

| # | الخطوة | الحالة | الدليل / المتبقي |
|---|---|---|---|
| 1 | إنشاء فرع P23 من فرع integration بعد P1 | ☑ | `cat02/p23-integrated` |
| 2 | دمج P3 أولاً | ☑ | PR #216 مدموج |
| 3 | دمج P2 بعده | ☑ | PR #217 مدموج؛ PR #220 يجمع P2+P3 |
| 4 | إصلاح CI الموروث من P2 | ☑ جزئياً | إصلاحات P2 المدمجة + الإصلاح الحالي لعمود تاريخ الانتهاء؛ يلزم نجاح CI على آخر head |
| 5 | مشاركة ProductPricingCubit بين السعر والكمية (P9) | ☑ | `ProductQuantitySalesUnitsBlock` يستخدم `BlocProvider.value(value: ProductPricingCubitProvider.obtain(scope))`; يوجد اختبار lifecycle للمزوّد |
| 6 | إكمال تبويب الكمية | ☑ جزئياً | read-only، صلاحية inventory.view، المسودات وخلاياها المعطلة save-first، وprimary action معطل في spec؛ يلزم اختبار/تحقق واجهة شامل |
| 7 | توحيد الجدول والتبويبات | ☑ جزئياً | الأجسام تستخدم `SalesUnitsTable`؛ يوجد اختبار تنقل/جدول. لا تزال مراجعة حفظ كل حالات التبويب/اللوحة مطلوبة |
| 8 | أفعال المتغيرات والباركود واللوحة | ☑ جزئياً | توجد عمليات bulk وتوليد وrename وbarcode preflight؛ لا تزال بنود parity المتبقية أدناه مفتوحة |
| 9 | تاريخ الانتهاء ومؤشر الحالة | ☑ | `manualValidTo` موجود في العقد والموديل والعمود؛ statusLabel موجود في شريط التبويبات. إصلاح CI الأخير أبقى عمود validTo مرئياً |
| 10 | مراجعة قوائم التكافؤ الأربع | ☐ جزئياً | تمت قراءة القوائم الأربع؛ لم تُعلّم كل البنود Tested، وما زالت بنود legacy غير مثبتة |
| 11 | PR موحد، CI أخضر، الدمج | ☐ | PR #220 مفتوح؛ Analyze والشاردات الخمسة وCI gate على آخر head لم تُحسم بعد |
| 12 | فحص #218/#219 | ☑ جزئياً | لا تداخل مسارات معروف مع #218؛ يوجد تداخل ملف واحد مع #219 في `pricing/presentation/localization/product_pricing_keys.dart`. هذا تداخل مسار وليس إثباتاً لتعارض نصي؛ لم ندمج أو نعدل أي PR طباعة |

## إصلاح CI الأخير

- CI run `49715831252` على head `2609c9c8`: Analyze نجح، أربعة shards نجحت، وshard 0/5 فشل.
- الفشل المحدد: `product_pricing_overview_cost_columns_test.dart` لم يجد عنوان `ساري حتى`. العمود كان موجوداً في column set لكنه سقط من العرض responsive عند 1200px لأن جميع الأعمدة غير الهوية كانت تعامل كأعمدة ثانوية.
- أصلحت ذلك بإضافة أولوية عرض قابلة للضبط في `SalesUnitsColumn`، وتمريرها إلى `DataTableColumn`، وإعطاء عمود `validTo` أولوية العرض الأساسية. لم يتغير مصدر البيانات أو عقد backend.
- commits الإصلاح: `930398ff`, `4fe7ce4c`, `974a7bbb`.
- CI run `49717113655` على head `974a7bbb` بدأ؛ Analyze وshards 0–4 كانت قيد التنفيذ عند تحديث هذا السجل. يجب مراجعة النتائج النهائية قبل الدمج.

## ما تأكد من P9 والكمية والتاريخ والشارات

- `ProductPricingCubitProvider.obtain(scope)` يعيد نفس Cubit للنطاق ويغلقه مع انتهاء أحداث النطاق؛ اختبار `product_pricing_cubit_provider_test.dart` يغطي ذلك.
- كتلة الكمية تستخدم المزوّد المشترك مع `BlocProvider.value`، وتعرض read-only notice، وتحتفظ بصفوف المسودات وتُعطل خلية الكمية مع سبب save-first.
- `ProductVariantPricing.manualValidTo` موجود اختيارياً في العقد المشترك، ويقرأه `ProductVariantPricingModel` من `manual_valid_to`; عمود السعر يعرض التاريخ عند وجوده. لا يتطلب ذلك تعديل backend في هذا الفرع.
- شارات التبويب تمرر `statusLabel` لحالة السعر المحفوظ فورياً، ولحالة المسودات غير المحفوظة في تبويبات المتغيرات/الباركود/الكمية.

## الفجوات المتبقية في قوائم التكافؤ

- **Variants:** بعض إجراءات legacy لا تزال غير مثبتة باختبارات UI؛ منها default variant، بعض عمليات صفوف الاسم/SKU/status، stale-reference validation، helper copy، وحالات loading/error/permission/dirty. اختبار rename Cubit موجود، لكن تأكيد واجهة الحوار يحتاج اختباراً.
- **Barcode:** ما زالت اختبارات/تأكيدات scan focus/queued scans، manual add/edit، promotion/retirement، matrix/print، وبعض حالات duplicate/permission/unsupported/failure غير مكتملة. uniqueness على مستوى قاعدة البيانات/RPC مؤجلة عمداً لمرحلة backend مستقلة.
- **Quantity:** لا تعديل مخزون عمداً؛ تبقى اختبارات حالات empty/error/retry/loading وبعض حالات toolbar/filters/scroll retention بحاجة إلى تدقيق شامل. المصفوفة معطلة حسب D1.
- **Price:** وظائف P3 الأساسية مضافة واختباراتها موجودة، لكن Tested لا يُعلّم إلا بعد نجاح CI على آخر head. سلوك طباعة بطاقات السعر يبقى مرتبطاً بمسار الطباعة المستقل.

## تعارضات الطباعة

- #218 `feat/print-core-foundation`: لم نرصد تداخلاً في مسارات الملفات مع P23 في المقارنة السابقة؛ لم نعدله.
- #219 `feat/print-migration`: مسار مشترك واحد معروف مع P23 هو `lib/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart`. يجب مراجعة الدمج اليدوي لهذا الملف عند بدء دمج الطباعة؛ لا يوجد دليل على تعارض نصي حتى الآن.
- PR #219 يعتمد على #218، وكلاهما يبقى Draft حسب وضعهما الحالي؛ لا تدمجهما ضمن CAT-02.

## الاختبارات المعدّلة/المضافة ذات الصلة

- P3: `product_pricing_cubit_test.dart`, `product_pricing_header_test.dart`, `product_pricing_matrix_section_test.dart`, `product_pricing_overview_cost_columns_test.dart`, `product_pricing_rules_section_test.dart`, `product_pricing_dialogs_test.dart`, `product_pricing_cubit_provider_test.dart`.
- P2: `variant_combination_calculator_test.dart`, `variant_matrix_panel_test.dart`, `variants_section_cubit_test.dart`، واختبارات الباركود والكمية/التنقل ذات الصلة.
- Regression fixes في هذا الفرع: `app_tabs_test.dart` لتحميل الترجمات، `product_details_sales_navigation_test.dart` للتمرير إلى التبويب قبل النقر، واختبار أعمدة السعر الذي كشف اختفاء validTo responsive.
- لا تعلّم أي مجموعة Tested قبل نجاح Analyze والخمسة shards وCI gate على head النهائي.

## حدود النطاق

لا backend، لا migrations، لا تغييرات Supabase، ولا تعديلات على #218/#219. لا تُعتبر CAT-02 مكتملة أو PR #220 قابلاً للدمج قبل CI أخضر ومراجعة الفجوات أعلاه.


## تحقق متابعة PR #220 — 2026-12-16

- head قبل إصلاح الاختبار: `ff22b5e57a4c4deb580cd65b6df615fb977722fb`.
- CI run `49717305829`: Analyze وshards 1–4 نجحت؛ shard 0 فشل في `product_pricing_overview_cost_columns_test.dart` لأن الاختبار لم يجد عنوان `ساري حتى`.
- فحص مصدر الاختبار وضّح أنه لم يمرر `SalesUnitsTableController`، وبالتالي كان يختبر مسار `AppDataView` القديم الذي لا يعرض عمود `validTo`، بدلاً من مسار `SalesUnitsTable` الذي يحتوي العمود.
- إصلاح الاختبار دُفع في commit `06d3654801f70ab0bf600bbbd107a05087489a74`: إنشاء `SalesUnitsViewController` و`SalesUnitsTableController` في تجهيز الاختبار، تمرير المتحكم إلى القسم، والتخلص من المتحكمين في teardown. لم يُحذف اختبار أو يُضعف تأكيد.
- CI run `49721249310` على commit الإصلاح بدأ؛ لا توجد نتيجة نهائية حتى لحظة هذا التحديث. لا يُسمح بالدمج قبل اكتمال Analyze والشاردات الخمسة وCI gate بنجاح.

## قرارات اتخذتها

- اعتُبر فشل عنوان `ساري حتى` خللاً في مسار تجهيز اختبار widget لا نقصاً في عمود الإنتاج: الكود المشترك يعرّف عمود `validTo` بأولوية العرض الأساسية، بينما الاختبار كان يتجنب الجدول المشترك لعدم تمرير المتحكم. لذلك عُدّل إعداد الاختبار ليختبر المسار الفعلي المقصود بدلاً من تعديل سلوك الإنتاج أو إسقاط التأكيد.
- لا أعلّم أي بند parity إضافياً على أنه Tested لمجرد وجود اختبار باسمه؛ تبقى علامات Tested كما هي حتى اكتمال CI النهائي والتحقق من تغطية السلوك.
- لا أدمج PR #220 ولا ألمس PR #218/#219 قبل نجاح CI النهائي؛ لا تتوفر في هذه الجلسة بيئة Flutter محلية، لذلك يعتمد إثبات الاختبار على GitHub Actions.


## متابعة التنفيذ الثانية — إصلاحات responsive والتحقق من rename

- PR head عند آخر مراجعة: `3c079cf875b6d25863175ea516123e65dfd24d8b`. PR #220 ما زال مفتوحاً وقابلاً للدمج من ناحية GitHub metadata، لكن CI لم ينجح بعد.
- CI run `49721335118` على commit `21c170c208098db375e32ed87e98347d499edcb9` انتهى بفشل shard 0 وCI gate. Analyze وshards 1–4 نجحت.
- سجل shard 0 حدّد الفشل الفعلي: `product_pricing_overview_cost_columns_test.dart`، اختبار `main price table includes cost columns for cost viewers`، assertion عند السطر 130؛ لم يظهر عنوان `هامش الربح`.
- السبب الجذري الثاني: أعمدة السعر/التكلفة/العملة/الصلاحية الإضافية كانت `secondary`، فكان responsive `DataTableLayout` يخفيها في عرض 1200px رغم أن صلاحية عرض التكلفة موجودة والصف يحتوي البيانات.
- أصلحت ذلك في commit `7bebf62ac2e0402221b9258a9c8d19ce71f6b232` بإعطاء أعمدة `effectiveCurrency`, `validFrom`, `hasFuturePrice`, `averageCost`, `lastPurchaseCost`, `margin` أولوية `primary`. عمود `validTo` كان primary مسبقاً. اختبار widget نفسه يؤكد ظهور العناوين والقيمة في الجدول المشترك، لا مجرد وجودها في column set.
- أضفت حالة اختبار duplicate case-fold صريحة `' rEd '` في `product_colors_cubit_test.dart` إلى جانب التحقق السابق من trim والاسم الفارغ، في commit `3c079cf875b6d25863175ea516123e65dfd24d8b`.
- CI run `49722589505` على commit `7bebf62...` أُلغي عند تحديث فرع PR؛ Analyze والشاردات الخمسة أظهرت `cancelled` وCI gate فشل بسبب الإلغاء. هذا ليس نجاحاً ولا نتيجة على آخر head. لم يظهر تشغيل مرتبط بعد بالـ head `3c079cf...` عند آخر استعلام.
- لا توجد بيئة Flutter محلية. يلزم تشغيل Flutter CI كاملاً على head الحالي والتحقق من جميع الوظائف قبل الدمج.

## قرارات اتخذتها

- لا يكفي وجود عمود في `SalesUnitsColumnSet`: يجب أن يبقى مرئياً وفق أولويات responsive في سطح العرض المدعوم. لذلك أعطيت الأعمدة التي يطلبها اختبار السعر/التكلفة أولوية أساسية بدلاً من إضعاف assertions.
- اختبار السعر الحالي هو regression test للـ shared adapter: يثبت عرض الأعمدة عند 1200px، ويثبت اختفاء أعمدة التكلفة عند غياب الصلاحية. تبقى نتائج هذا الاختبار غير معتمدة حتى نجاح CI.
- أضفت اختباراً صريحاً لحالة اختلاف حالة الأحرف بعد trim في أسماء الألوان؛ لم أغيّر قواعد التسمية نفسها لأن `ProductColorsCubit.renameColor` يطبق trim وcase-fold بالفعل.
- تبقى كل أعمدة Tested في قوائم التكافؤ دون تغيير إلى أن ينجح Analyze والشاردات الخمسة وCI gate على آخر head، ولا تُعتبر وظائف legacy غير المنفذة مكتملة لمجرد وجود adapter.


## متابعة اختبار المسودات ونتيجة CI النهائية لهذه الجولة

- أضيف اختبار عرض مسودة فعلية في جدول المتغيرات إلى `variants_responsive_test.dart`: إنشاء لون/مقاس جديدين، إضافة صف مسودة عبر Cubit، ثم التحقق من خلية الهوية `Blue · Medium · Piece`.
- أضيف اختبار عرض صف مسودة في جدول الباركود إلى `barcodes_block_content_view_test.dart` باستخدام `ProductBarcodeVariant(tempId: 'draft-red-m')`، والتحقق من ظهور SKU المسودة بجانب صفوف المحفوظ.
- التشغيل الأول لهذه الاختبارات `49723969388` فشل في الشاردات 2 و3 و4 (وكذلك بقية الشاردات بعد تكرار نفس الاختبار) بسبب assertion فضفاض `find.textContaining('Blue')` الذي طابق خلية الهوية واسم اللون والاسم التلقائي معاً. لم يكن فشل عرض مسودة.
- أصلحت assertion ليطابق خلية الهوية المحددة `Blue · Medium · Piece` في commit `4e5ee240a2e29835b67bbd6febe7f3a00d02a1eb`.
- CI run `49725001120` / #11364 على head `4e5ee240a2e29835b67bbd6febe7f3a00d02a1eb`: Analyze نجح، shards 0–4 نجحت، CI gate نجح. هذه أول نتيجة خضراء كاملة بعد إصلاح اختبار responsive وإضافة تغطية المسودات في التبويبين.
- الاختبارات التي أضيفت في هذه الجولة: case-fold duplicate في `product_colors_cubit_test.dart`؛ draft row في variants responsive test؛ draft row في barcode table widget test. اختبار السعر الموجود يغطي الأعمدة والصلاحيات والمسودات، واختبار الكمية يغطي المسودة والقراءة فقط.
- لا تزال اختبارات UI لحوار تأكيد إعادة تسمية اللون، homogeneous bulk rename، وبعض حالات side panel preview/rowEdit/bulkEdit والجوال غير مكتملة. لذلك لا تُعلّم هذه العناصر Tested ولا يُدّعى اكتمال كل legacy parity.
- حالة الدمج: PR #220 ما زال مفتوحاً؛ يلزم تحديث قوائم التكافؤ/التقرير على هذا head ثم CI جديد على آخر commit قبل الدمج.


## ما بعد دمج PR #220 — 2026-12-16

- PR #220: `merged` في GitHub، squash merge commit `7f20542b81dc102f042726d9a521de5960b48b3c` على `integration/pricing-ui-cat02-sales-units`.
- CI قبل الدمج على آخر head `830d61081884dc6118402010ea843fa2548553f9`: run `49726071788` / #11367، Analyze + shards 0–4 + CI gate كلها `success`.
- CI بعد الدمج على الفرع التكاملي: run `49727017628` / #11368، Analyze + shards 0–4 + CI gate كلها `success`.
- لا يوجد فشل بعد الدمج يحتاج إصلاحاً.
- #218: ما زال مفتوحاً وDraft، لا توجد ملفات مشتركة مع تغييرات #220؛ لم يتم تعديله.
- #219: ما زال مفتوحاً وDraft ويستهدف `feat/print-core-foundation`؛ يوجد مسار مشترك واحد فقط مع #220: `lib/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart`. Patch #219 يضيف `priceCardsRoll` قرب مفاتيح طباعة البطاقات، بينما تغييرات #220 تضيف مفاتيح عملة السعر والصلاحية/الأسعار الجماعية في مواضع منفصلة من enum. لا يوجد تداخل hunk أو تعارض نصي ظاهر في patch الحالي؛ يظل فحص الدمج النهائي مطلوباً عندما يُعاد توجيه #219 إلى الفرع التكاملي. لم نعدل #219.
- D2 المعدّل محفوظ: إعادة تسمية لون محفوظ مسموحة مع تأكيد وتحذير، دون تغيير SKU/الباركود/الأسعار/المعرّفات/isProtected؛ الاستبدال يظل للمسودة فقط.
- D9 محفوظ: جدول واحد، التبويبات الأربعة، عمود الهوية/الاختيار ثابتان، المسودات ظاهرة في الأربعة، السعر والكمية معطلان للمسودة برسالة save-first، والحالة المشتركة للاختيار/البحث/الفلاتر/التمرير واللوحة لا تُمسح عند تبديل التبويب.

## حالة التسليم

| # | الخطوة | الحالة بعد الدمج |
|---|---|---|
| 1 | إصلاح shard 0 | ☑؛ عولج فشل العمود responsive، ثم نجح shard 0 في CI النهائي |
| 2 | مراجعة التكافؤ | ☑ جزئياً؛ تم تحديث القوائم الأربع، وبنود legacy غير المختبرة ظلت مفتوحة |
| 3 | مراجعة الجدول والتبويبات واللوحة | ☑ جزئياً؛ الجدول الموحد والمسودات الأربعة مثبتة باختبارات؛ بعض حالات اللوحة والجوال لا تزال بلا اختبار end-to-end |
| 4 | اختبارات rename/combination/barcode/price | ☑ جزئياً؛ اختبارات Cubit/calculator/widget موجودة وCI أخضر؛ تأكيد اللون الجماعي وحوار التحذير بحاجة إلى widget regression مستقل |
| 5 | CI قبل الدمج | ☑؛ run #11367 أخضر بالكامل |
| 6 | تحديث التقرير والقوائم | ☑؛ التقرير وقوائم التكافؤ وسجل P23 محدثة |
| 7 | دمج PR #220 والتحقق بعده | ☑؛ merged، وrun #11368 أخضر على الفرع التكاملي |
| 8 | فحص #218/#219 | ☑؛ لا تداخل مع #218؛ تداخل موضعي غير متعارض حالياً مع #219؛ لم يتم تعديل أي منهما |

## ما بقي مفتوحاً ولا يمنع صحة الدمج

- UI regression لحوار تحذير إعادة تسمية اللون المحفوظ، والعدّاد/نص أثر العرض والطباعة، ومسار bulk rename للون المتجانس.
- end-to-end للوحة preview/rowEdit/bulkEdit والورقة السفلية للجوال عبر التبويبات الأربعة، مع إثبات الاحتفاظ بالحالة خلال التبديل.
- بعض عمليات legacy في قوائم variants/barcode/price/quantity، كما هو محدد بعلامات ☐ في قوائم التكافؤ؛ لم نعلّمها منفذة/مختبرة دون دليل.
- D3: نطاق uniqueness لباركود المصنع، تطبيع القيم وتدقيق البيانات قبل أي قيد قاعدة بيانات — بانتظار المالك.
- D8: تأكيد توصية الحفظ الفوري المنفصل — بانتظار المالك.
- لا backend أو migrations أو Supabase تغييرات ضمن هذا العمل.
