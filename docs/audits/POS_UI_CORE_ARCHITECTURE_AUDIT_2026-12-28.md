# تدقيق نقاط البيع POS — الواجهة والـCore والحالة وعقود البيانات

- المستودع: `AhmadKabawa/my_accounting_software`
- الفرع: `docs/audit-pricing-parties-2026-12-27`
- التاريخ: 2026-12-28
- المنهج: قراءة مصدرية لعينة ملفات من الفرع نفسه، ومقارنة مع خريطة التغطية والتقرير الأسبوعي وعقد Backend. لا تشغيل أو تعديل للكود.
- التغطية: L1/L2 جزئية لتدفقات الكاشير؛ ليست جرداً كاملاً للميزة.
- التصنيف: مؤكد = ظاهر في المصدر؛ خطر = أثر محتمل يحتاج اختباراً؛ مقترح = قرار تصميم غير معتمد. P1 أولوية عالية، P2 متوسطة. لا عيب P0 مثبت في هذه العينة.

## 1. الخلاصة التنفيذية

الكاشير ليس CRUD تقليدياً، ويستخدم PosLayout ومكونات Core للمنتجات والمسح والأموال والأزرار. لا يوصى بإجباره على قالب CRUD. أهم الفجوات في اتساق الحالة بين الجلسة والسلة، البحث المرقّم مع المفضلة، مسار استعادة التحميل، والفصل بين البيانات والعرض. توجد حماية جيدة من تكرار checkout عبر حفظ الطلب واستعادة حالته؛ يجب الحفاظ عليها.

## 2. خريطة التدفقات

| التدفق | الملفات المقروءة | حدود الفحص |
|---|---|---|
| اختيار الوردية | pos_controller.dart، pos_repository.dart | تحميل واختيار وصلاحيات محلية؛ واجهة الفتح غير مقروءة |
| البيع والسلة | pos_sale.dart، pos_sale_layout.part.dart، pos_basket_tabs.dart، pos_controller_tabs.part.dart | التخطيط والاختصارات والتبويبات؛ محررات السطور غير مقروءة |
| الكتالوج والمسح | pos_catalog.dart، pos_catalog_results.dart | البحث والفلترة والترقيم والعرض؛ تفاصيل variant والمسح غير مقروءة |
| الدفع | pos_payment.dart، pos_payment_preview.part.dart، pos_controller_checkout.part.dart | جزء من العرض والاستعادة؛ بقية أجزاء الدفع غير مقروءة |
| إغلاق الوردية | pos_close.dart، pos_repository.dart | العد والمراجعة والإغلاق؛ SQL غير مقروء |
| الإيصال والمبيعات المعلقة | pos_controller_checkout.part.dart، pos_sale.dart | قبول الإيصال وحفظ المسودة وعدّ المعلقات؛ واجهات التفاصيل غير مقروءة |
| Backend | docs/backend/POS_FINAL_BACKEND_VERIFICATION.md | قراءة سجل تحقق تاريخي فقط |

جميع ملفات Dart المذكورة تحت lib/app/features/pos/، في presentation/ أو data/ حسب الاسم.

## 3. سجل المشاكل

| المعرف | الأولوية | الملاحظة | الدليل | الحالة |
|---|---|---|---|---|
| POS-01 | P1 | اختيار وردية يغيّر shift قبل اكتمال التحميل | pos_controller.dart: _select | مؤكد بنيوياً؛ أثر محتمل |
| POS-02 | P1 | المفضلة تُفلتر بعد pagination | pos_catalog.dart: build، _load | مؤكد |
| POS-03 | P1 | لا زر إعادة محاولة لتحميل بيانات إغلاق الوردية | pos_close.dart: _load، actions | مؤكد |
| POS-04 | P1 | تبديل السلة ينتظر سياق العميل دون قفل busy خاص | pos_controller_tabs.part.dart: switchBasketTab | خطر تزامن |
| POS-05 | P2 | عدّ المعلقات بجلب قائمة المسودات كاملة | pos_sale.dart: _heldCount | مؤكد؛ تكلفة تحتاج قياساً |
| POS-06 | P2 | واجهة الكتالوج تستدعي RPC خام رغم وجود عقد typed | pos_catalog.dart، pos_repository.dart | مؤكد |
| POS-07 | P2 | البحث يمحو النتائج قبل وصول البديل | pos_catalog.dart: _search، _load | مؤكد؛ أثر بصري غير مختبر |
| POS-08 | P2 | إغلاق الوردية يستخدم AlertDialog محلياً | pos_close.dart: _buildDialog | مؤكد؛ ملاءمة Core تحتاج مقارنة |
| POS-09 | P1 | التحقق الخارجي HTTP والتزامن والأجهزة غير مثبت في سجل Backend | POS_FINAL_BACKEND_VERIFICATION.md | فجوة تحقق وليست عيباً مثبتاً |
| POS-10 | P2 | رسالة uncertain قد تُستبدل برسالة Failure | pos_controller_checkout.part.dart: submit | مؤكد بنيوياً؛ أثر UX يحتاج اختباراً |

## 4. تفاصيل المشاكل والمعالجة

### POS-01 — انتقال الوردية غير ذري
_select يعيّن shift ثم يمسح priceLists وينتظر repo.lists ثم يقرأ التخزين ويحمّل policy وسياق العميل. perform يمسك الاستثناء ويعرض notice لكنه لا يعيد الحالة السابقة. عند فشل الطلب قد تبقى وردية جديدة مع سلة سابقة أو حالة ناقصة. لا ندّعي حصول بيع خاطئ فعلياً.
**المقترح:** تحميل سياق الوردية في snapshot مؤقت ثم نشره دفعة واحدة؛ عند الفشل إبقاء السياق السابق أو حالة خطأ غير قابلة للبيع.
**القبول:** فشل كل خطوة منفردة لا يسمح بعرض سلة وردية أخرى أو إرسال طلب لها؛ اختبار إعادة المحاولة.

### POS-02 — المفضلة والترقيم
_load يطلب 60 منتجاً في الصفحة مع offset. favoritesOnly يفلتر products محلياً ولا يدخل في RPC. قد لا تظهر مفضلة موجودة في صفحة لاحقة حتى يضغط المستخدم More. PosCatalogResults يسمح بالمزيد عند hasMore حتى لو كانت النتائج المعروضة فارغة.
**المقترح:** عقد بحث يدعم المفضلة قبل pagination أو جلب مفضلات محددة بعقد مستقل مع نفس الصلاحيات والتسعير. لا تغيير SQL قبل اعتماد العقد.
**القبول:** مفضلة في الصفحة الثالثة تظهر عند تفعيل الفلتر دون المرور بصفحات غير مطابقة؛ تمييز الفراغ الحقيقي عن نتائج لم تُحمّل.

### POS-03 — فشل تحميل إغلاق الوردية
_load ينتظر cashCurrencies ثم shiftSummary؛ catch يستدعي report وfinally يزيل busy. عند الفشل الأول تبقى counts فارغة ويُعطّل preview، ولا يوجد retry داخل الحوار؛ الإلغاء وإعادة الفتح هو المسار الظاهر.
**المقترح:** حالة خطأ صريحة وزر إعادة محاولة للتحميل الأولي، مع عدم فقد العد المدخل في المراحل اللاحقة. الحفاظ على blind count وعدم كشف المتوقع قبل تسجيل العد.
**القبول:** فشل أي طلب أولي ثم نجاح retry دون إغلاق الحوار؛ لا كشف للمبالغ قبل العد.

### POS-04 — تبديل السلة أثناء طلب سياق العميل
switchBasketTab ينتظر scans.drained ثم يبدل basket ويصفّر customerContext وينتظر repo.customerContext دون perform أو revision خاص. قد يصل رد عميل لسلة لم تعد نشطة إذا حدث تبديل آخر أثناء الانتظار. closeBasketTab له مسار مشابه.
**المقترح:** token مرتبط بـ UUID السلة والعميل والعملة أو قفل انتقال قصير؛ تجاهل الرد القديم.
**القبول:** اختبار A→B→A مع تأخير الردود بترتيب معكوس؛ لا يتسرب سياق عميل بين السلال.

### POS-05 — عدّ المعلقات
_heldCount يستدعي heldDrafts ويستخدم rows.length. هذا ليس استعلام count مخصصاً.
**المقترح:** قياس حجم الاستجابة أولاً، ثم count أو summary إذا ثبتت الحاجة.
**القبول:** تطابق العدد مع المعلقات المسموح بها، وتسجيل حجم الطلب وزمنه قبل وبعد.

### POS-06 — عقد البيانات
PosCatalog يستخدم repo.rows مع أسماء RPC وحقول product_id مباشرة، بينما PosRepository يوفر catalogProducts وcatalogCategories typed. العقد التاريخي يسمح بالخام؛ لذا ليست مخالفة Backend مثبتة.
**المقترح:** توحيد الاستهلاك تدريجياً خلف repository typed مع اختبارات mapper، والحفاظ على lookup المرجعي للـvariant والسعر.
**القبول:** تغيير اسم حقل أو قيمة ناقصة يعالج في mapper لا في Widget؛ لا تغيير للسعر المرجعي.

### POS-07 — حالات التحميل
_search يمحو products فوراً ويبدأ debounce 250ms؛ _load يمحوها مجدداً عند البحث الجديد؛ النتائج الفارغة تعرض AppLoadingIndicator. توجد revision لمنع الردود القديمة، وهي نقطة جيدة.
**المقترح:** فصل التحميل الأولي عن التحديث والتحميل الإضافي؛ إبقاء النتائج القديمة غير قابلة للاختيار عند تغير الاستعلام إن لزم، مع مؤشر واضح. مراجعة نمط Core قبل بناء مكوّن جديد.
**القبول:** اختبار شبكة بطيئة وسريعة، عدم اختيار نتيجة قديمة وعدم تبدل التخطيط دون داع.

### POS-08 — الحوار المركب
PosClose يركب AlertDialog وScrollView وإجراءات محلية مع توكنز ومكونات Core. لا دليل كافٍ على وجود قالب بديل يحقق blind count.
**المقترح:** مقارنة مع وصفة المستند المركب وحوارات المعاملات قبل استخراج مكوّن؛ عدم فرض CRUD.
**القبول:** RTL، تكبير النص، لوحة المفاتيح، الهاتف، تعدد العملات، أسباب الفروق، وحالة الخطأ.

### POS-09 — التحقق التشغيلي
سجل Backend المؤرخ 2026-12-27 يذكر تطبيق 57 و58 على مشروع تجريبي ونجاح اختبارات SQL وأدوار وCI مستهدف 52144013660. يصرح بأن HTTP خارجي مع JWT حقيقي والتزامن والطابعة لم تُختبر، وأن Full Flutter CI ألغي على ذلك commit. لا يجوز إسقاط النجاح على بيئة الإنتاج أو HEAD الحالي.
**المقترح:** مصفوفة بيئة/commit/migration/role/HTTP/device؛ اختبار تكرار الطلب وانقطاع الشبكة وتزامن العد والدفع، دون بيانات إنتاج.
**القبول:** إثبات النتائج لكل بيئة، وعدم اعتبار ملفات migration وحدها دليلاً على التطبيق.

### POS-10 — حالة الدفع غير المحسومة
submit يحفظ pending قبل الاتصال، وعند الاستثناء العام يعيّن uncertain ثم يستدعي report(e) إذا كان Failure، وreport يبدل notice. يبقى pending موجوداً في هذا المسار ويظهر إجراء recover في التخطيط.
**المقترح:** فصل حالة المعاملة غير المحسومة عن رسالة الخطأ التفصيلية؛ عدم السماح ببيع جديد قبل حسمها.
**القبول:** محاكاة timeout بعد نجاح السيرفر؛ تظهر حالة عدم الحسم ويستعيد النظام الإيصال نفسه دون تكرار الأثر.

## 5. نقاط يجب الحفاظ عليها

- AppScanInput وPosLayout وAppProductCard ومكونات المال والأزرار من Core.
- debounce وrevision في الكتالوج؛ مفاتيح العرض تشمل الجلسة والسلة وقائمة السعر والعملة.
- حفظ السلة بتسلسل _persistTail، وتخزين pending قبل checkout، ورفض إيصال غير POSTED.
- منع الدفع دون اتصال أو صلاحيات sales.post وfinance.payments، ومنع تعديل السلة pending.
- blind count وإلزام سبب فرق النقد وإعادة العد عند POS_RECOUNT_REQUIRED.
- هذه ملاحظات مصدرية وليست شهادة صحة تشغيلية أو أمنية.

## 6. خطة التنفيذ المقترحة

1. POS-01 وPOS-04: اختبارات حالة وتزامن قبل تغيير الواجهة.
2. POS-03 وPOS-10: معالجة الاستعادة وحالات الفشل مع الحفاظ على سلامة النقد والدفع.
3. POS-02 وPOS-06: عقد الكتالوج والمفضلة والـmapper.
4. POS-07 وPOS-08 وPOS-05: تحسين UX وقياس الأداء ومراجعة Core.
5. POS-09: تحقق تشغيلي بالتوازي قبل اعتماد جاهزية الميزة.

كل مرحلة PR مستقل عند التنفيذ؛ هذا التقرير لا يعتمد تغييراً في Design System أو المهارات.

## 7. مصادر الفحص وحدوده

- [خريطة التغطية](BRANCH_AUDIT_COVERAGE_AND_SCREEN_INVENTORY_2026-12-28.md)
- [التقرير الأسبوعي](WEEKLY_UI_CORE_SKILLS_AUDIT_2026-12-28.md)
- [سجل Backend](../backend/POS_FINAL_BACKEND_VERIFICATION.md)
- [Controller](../../lib/app/features/pos/presentation/pos_controller.dart)
- [Tabs controller](../../lib/app/features/pos/presentation/pos_controller_tabs.part.dart)
- [Tabs UI](../../lib/app/features/pos/presentation/pos_basket_tabs.dart)
- [Catalog](../../lib/app/features/pos/presentation/pos_catalog.dart)
- [Catalog results](../../lib/app/features/pos/presentation/pos_catalog_results.dart)
- [Close](../../lib/app/features/pos/presentation/pos_close.dart)
- [Sale](../../lib/app/features/pos/presentation/pos_sale.dart)
- [Sale layout](../../lib/app/features/pos/presentation/pos_sale_layout.part.dart)
- [Payment](../../lib/app/features/pos/presentation/pos_payment.dart)
- [Payment preview](../../lib/app/features/pos/presentation/pos_payment_preview.part.dart)
- [Checkout](../../lib/app/features/pos/presentation/pos_controller_checkout.part.dart)
- [Repository](../../lib/app/features/pos/data/pos_repository.dart)

لم تُقرأ route registry أو guards كاملة، أو ملفات SQL/RLS نفسها، أو جميع أجزاء الدفع والمرتجعات وسجل المبيعات والأجهزة وإدارة terminals ومحررات السطور والإيصال والاختبارات. لم يُشغّل Flutter أو CI أو Supabase ولم يُجرَ فحص بصري. لذلك تبقى هذه المجالات خارج التغطية، ولا يُدّعى اكتمال L3 أو L4. لا تغييرات تنفيذية ضمن هذا التقرير.


**تحديث مزامنة الباك إند 2026-12-28:** 72/73/74/75/80 مثبتة ومختبرة SQL؛ REST/JWT غير متحقق. لا تغيير لحالات مشاكل دورة الحياة أو الطباعة أو التزامن غير المثبتة. [دليل التطبيق والتحقق](../backend/MIGRATION_VERIFICATION_2026-12-28.md).
