# الأعمال المتبقية بعد دمج V2 Intake + Print + Picker

هذا الملف يصف ما لم يُنفذ في الفروع المصدرية، ولا يوسّع نطاق الدمج. ملفات الحالة الأصلية `V2_INTAKE_A_STATUS.md` و`V2_INTAKE_B_STATUS.md` محفوظة كما هي.

## 1. فرع A — `feat/v2-intake-a`

### المنفذ والموجود في فرع التكامل
A0–A4 فقط: توثيق/إعدادات النظام، الهيكل التنظيمي (الفروع/المستودعات)، الأطراف، البنوك، الصناديق، والحسابات المالية وفق الحالة المسجلة في `V2_INTAKE_A_STATUS.md`.

### المتبقي: A5–A9

| المرحلة | المتبقي | الاعتماديات |
|---|---|---|
| A5 | فئات وأسباب الدفع: مواصفات الحقول والقيم والصلاحيات، Domain/Data/Presentation/DI/Routes، وربطها بسندات الدفع دون افتراض قيم Backend غير موثقة. | A3 Parties وA4 Financial Accounts، وعقود Payment من B3، وقرارات/طلبات Backend ذات الصلة. |
| A6 | أرصدة الأطراف والحسابات المالية: قراءة الرصيد، معنى الإشارة، العملات، النطاق والصلاحيات، دون جمع عملات مختلفة أو تفسير غياب الصف كصفر. | A3 Parties، A4 Financial Accounts، عقد `v_party_balances` وبيانات الحسابات، وB3 Payments. |
| A7 | كشوف الحساب: قائمة الحركات، الرصيد الافتتاحي/الختامي، الفلاتر والتصدير، مطابقة الطرف والحساب والعملة. | A6، وحركات B3، وعقد ترتيب/تصفية الخادم. |
| A8 | تسويات الأرصدة: معاينة قبل/بعد، سبب إلزامي، صلاحيات، ترحيل/عكس عبر RPC موثوقة فقط، وإعادة قراءة النتيجة. | A6/A7، صلاحيات الحساب والطرف، عقد RPC والفترات المغلقة. |
| A9 | دليل الحسابات والقيود والفترات: شجرة الحسابات، أنواع الحسابات، القيود المتوازنة، دفاتر اليومية، فتح/إغلاق الفترات ومنع الترحيل في فترة مغلقة. | A4، A6–A8، وBackend ledger/RPC وERP08/ERP13/ERP16 موثقة ومختبرة. |

### برومت جاهز لمنفّذ A5–A9

> أكمل A5 ثم A6 ثم A7 ثم A8 ثم A9 على فرع مستقل من أحدث فرع التكامل، ولا تعِد تنفيذ A0–A4. قبل كل مرحلة اقرأ `V2_INTAKE_A_STATUS.md` وملفات المواصفات و`BACKEND_REQUESTS.md` و`DATA_MODEL.md`. نفّذ مرحلة واحدة فقط في كل PR، مع Domain/Data/Presentation/DI/Routes واختبارات الوحدات والتكامل وResponsive. لا تخترع أعمدة أو RPC أو معاني أرصدة؛ إذا كان العقد غير موثق فوثّق طلب Backend ولا تكتب SQL أو migration دون موافقة. استخدم Money/Decimal، افحص get_my_access ونطاق الفرع، امنع الكتابة المباشرة لحالات الترحيل، واختبر JWT للأدوار السبعة وERP16 والفترات المغلقة. لا تفتح المرحلة التالية قبل CI أخضر كامل على SHA واحد.

## 2. فرع B — `feat/v2-intake-b`

### الحالة المنفذة
- B1 Core مكتمل.
- B2 جزئي: منطق Domain/Data لحساب فاتورة الشراء وحفظ المسودة والقراءات الأساسية موجود، كما توجد شاشة قائمة وتفاصيل للقراءة فقط. محرر الإنشاء/التعديل/التكرار غير جاهز، وتدفق الدفع عند الاستلام وإعادة المحاولة غير مكتمل.
- B3 جزئي: عقود Domain وData للسندات والتخصيص، التخطيط للأقدم أولاً، وواجهات RPC/Repository الأولية موجودة؛ واجهة السندات وتدفقها المتكامل غير مكتمل.

### المتبقي في B2 — فواتير الشراء
- محرر new/edit/duplicate للرأس والبنود، diff للبنود، المصفوفة/الباركود، واختيار المورد والمنتج والمتغير والمستودع والعملة وسعر الصرف المعتمد.
- صلاحيات القراءة/الإنشاء/التعديل/الترحيل، readOnly، رسائل الأخطاء المترجمة، ومعاينة Money rounding والإجماليات الخادمية.
- تأكيد الترحيل، حذف المسودة فقط، حماية المستند المرحّل، وتدفق الدفع عند الاستلام كخطوة دفع منفصلة مع إعادة محاولة الدفع وحده دون إعادة شراء.
- روابط الحركة/المورد/الحساب، اختبارات القائمة والمحرر والتفاصيل والتدفق الكامل وREST/JWT.
- لا تسمح بخصم السطر حتى معالجة B-73؛ لا تحسب المتوسط المرجح في Flutter.

**اعتماديات B2:** B1، A3 Parties لاختيار المورد، A4 Financial Accounts للدفع، B3 لتدفق الدفعة، وطلبات B-70/B-71/B-73.

## 3. المتبقي في B3 — سندات الدفع/القبض

- إكمال list/editor/details، اختيار الطرف والحساب المالي والعملة، أنواع السندات المسموحة، والتحقق من اتجاه المبلغ.
- ربط تخطيط التخصيص بالوثائق المفتوحة، عرض المتبقي كسلفة، وربط `apply_advance` دون إنشاء ADVANCE_APPLICATION مباشرة من Flutter.
- حفظ المسودة، الترحيل، العكس بسبب إلزامي، الحماية من التكرار والتعديل الجزئي، وربط الدفع عند استلام فاتورة الشراء.
- إكمال DI/Routes والصلاحيات والاختبارات وREST/JWT، ومطابقة سجل الطرف والحساب المالي والقيود.

**اعتماديات B3:** A3 Parties، A4 Financial Accounts، B2 Purchase Invoices، وعقود `post_payment`, `reverse_payment`, `apply_advance`. B-70/B-71 ما زالت مفتوحة.

## 4. مراحل B4–B11 غير المنفذة

| المرحلة | المطلوب | الاعتماديات |
|---|---|---|
| B4 الأرصدة والحركة | شاشات أرصدة المخزون وحركة المتغير/المستودع، الرصيد المتاح والمحجوز/قيد النقل، وتفسير التكلفة عبر Views المحمية. | B2 وB5–B10، A4 للمستودعات، B1 للمكونات. |
| B5 المرتجعات | مرتجعات الشراء وبنودها، مرجع بند الفاتورة، إعادة المخزون/رد النقد، وربط دفعة refund منفصلة عند الحاجة. | B2، B3، B-70/B-71، عقود `post_purchase_return`. |
| B6 التحويلات | إنشاء/اعتماد/شحن/استلام/إلغاء التحويل، كميات المستلم/التالف/المفقود، والفروقات والصلاحيات حسب المستودع. | B4، A4 warehouses، RPC التحويلات، B-71. |
| B7 الجرد | تسويات الجرد وأسبابها، بنود الكمية والتكلفة، المعاينة والترحيل/العكس عبر RPC. | B4، أسباب الجرد الموثقة، `post_stock_adjustment` و`reverse_stock_adjustment`. |
| B8 التالف | إدارة التالف وحركاته ومواقع التخزين ومنع دخوله في الرصيد المتاح، مع صلاحيات ونطاق المستودع. | B4 وB6 وB7، أنواع المستودعات الموثقة. |
| B9 إعادة الطلب | إعداد مستويات إعادة الطلب لكل variant/warehouse، عرض منخفض المخزون، وقيود UNIQUE/الحدود غير السالبة. | B4، `variant_reorder_levels`, `v_low_stock`, `v_stock_available`. |
| B10 الأرصدة الافتتاحية | معالج افتتاحي للمخزون والنقد وأرصدة الأطراف، `opening_readiness()`, معاينة، منع التكرار، وترحيل RPC. | A3/A4، B1، `opening_readiness()`, `post_opening_stock/cash/party_balance`, B-72/B-74/B-75. |
| B11 الربط والإغلاق | الربط النهائي مع Routes A، الصلاحيات، sidebar، قبول المالك، REST/JWT، مطابقة المخزون والمتوسط والقيود، CI نهائي. | A5–A9، B2–B10، وطلبات Backend B-70..B-75. |

### طلبات Backend المفتوحة ذات الصلة

- B-70: حفظ ذري لمسودات الرأس والبنود/الأسطر مع معالجة التعارضات والrollback.
- B-71: منع تغيير الحالات النهائية مباشرة عبر REST؛ الدفع يبدأ DRAFT، والترحيل/العكس/الإلغاء عبر RPC موثوقة فقط.
- B-72: فرض `unit_cost > 0` في `post_opening_stock` داخل الخادم.
- B-73: إصلاح عقد خصم أسطر فاتورة الشراء كي لا يُخصم مرتين عند الترحيل؛ لذلك خصم السطر محجوب حالياً.
- B-74: توثيق عقد `opening_readiness()` وجاهزية الإعدادات والتحقق الخادمي.
- B-75: عقد ذري لحفظ الطرف والدور والعناوين، وتوثيق معنى رصيد الطرف.
  
لا توجد migrations لهذه الطلبات في فرع التكامل، ولا يجوز تنفيذ workaround بكتابة مباشرة على الجداول.

### برومت جاهز لمنفّذ B2–B11

> استأنف B2 ثم B3 قبل بدء B4–B11، وفق `V2_INTAKE_B_STATUS.md` وملفات `docs/design/specs/V2_*` و`docs/implementation/v2_*`. لا تعتبر القوائم/التفاصيل read-only دليلاً على اكتمال B2. أكمل المحررات وتدفقات الترحيل والدفع أولاً، ثم أكمل واجهات السندات والتخصيص والعكس. بعد إغلاق B2/B3 ابدأ B4 ثم B5 ثم B6 ثم B7 ثم B8 ثم B9 ثم B10 ثم B11. استخدم RPC فقط للترحيل والحركة، ولا تحسب المتوسط المرجح في Flutter، ولا تعرض التكلفة دون costs.view. عالج B-70..B-75 عبر طلبات Backend منفصلة وموافقات المالك؛ لا تنشئ migrations أو تعدل قاعدة حية من هذا الفرع. أضف اختبارات Domain/Data/Widget/Responsive وREST/JWT للأدوار السبعة وERP16 والفترات المغلقة، ولا تنتقل للمرحلة التالية قبل CI أخضر كامل.

## 5. Print P4 — P4.1 تسليم جزئي قيد الاستكمال

إصلاحات P3 المحفوظة هي إصلاح السعر، cache تخطيط الطباعة، والطباعة للمستند الجاهز فقط. فرع P4.1 هو `feat/print-p4-1-settings-images-templates`، وPR #260 مفتوح كـ Draft إلى `vscode` ولا يُدمج.

| المرحلة | الحالة الحالية | المتبقي |
|---|---|---|
| 0 — إعدادات/انحرافات P3 | **جزئي** | PrinterSettingsValidator وPrinterDeviceCatalog موجودان، شاشة الإعدادات تستخدمهما، وتوجد اختبارات validator/catalog/settings. ما زال PrintSettingsCubit غير موجود، وقراءة PrinterSettingsStore ما زالت تحوّل الفشل إلى null بعد التسجيل بدلاً من نتيجة فشل صريحة، واختبارات تبديل الجهاز/المنفذ وWeb Serial غير مكتملة. مقارنة السعر التاريخية من raster_label_renderer.dart وhtml_label_encoder.dart لم تُنجز. |
| 1 — الصور وCodec v2 | **غير منفذ** | PrintImageElement، خلفية القالب، محمّل صور محدود ومتحقق (MIME/أبعاد/حجم)، رفض الصور الضخمة/الخبيثة، Codec v2 مع قراءة v1 واختبارات ترحيل. |
| 2 — إدارة القوالب | **غير منفذ** | route وشاشة /settings/printing/templates، قائمة وإنشاء وتكرار وإعادة تسمية وتفعيل/أرشفة وبحث وفرز، صلاحية print.templates.manage من get_my_access مع fail-closed، وإعادة استخدام Core CrudListScreen/AppFormDialog. |
| 3 — محرر القوالب | خارج P4.1 الحالي | محرر العناصر والمعاينة وحالة التعديلات غير المحفوظة. |
| 4 — استيراد/تصدير JSON | خارج P4.1 الحالي | تدفقات آمنة وfixtures واختبارات. |
| 5 — التحقق المادي | **جزئي/يدوي** | قائمة التحقق موجودة؛ لا توجد نتيجة طباعة فعلية موثقة على SENOR GTP-290B3 عبر COM أو على ورق. |

- طلب Backend لتنظيف أصول الصور اليتيمة موجود في B-76 داخل `docs/backend/BACKEND_REQUESTS.md`. عقد bucket `print-assets` موثق في `docs/backend/PRINT_TEMPLATES_BACKEND.md`. لا رفع/حذف Storage ولا تغيير policies أو migrations في هذا الفرع.
- آخر CI أخضر موثق هو [50521957621](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50521957621) على SHA `a9a6a4523dd9ca647eae7b078e01334b53320f36`. لم يُرجع فحص رأس الفرع السابق `1a7bb1c66e3fec615395adf422e75ee016e76f82` أي workflow runs أو status checks؛ لذلك لا يوجد إثبات CI أخضر للرأس الحالي.
- لا يُعلن P4.1 مكتملاً ولا يُدمج PR #260 قبل إنهاء المرحلة 0 والمرحلتين 1 و2، ثم تشغيل Analyze + خمس shards + CI gate أخضر على SHA واحد. لا تكتب إلى `vscode` أو `main`.

## 6. Picker / Costs

المزايا الأساسية والاختبارات الحالية دُمجت. اختبارات `costs_screen_test` و`costs_history_screen_test` تغطي مصفوفة 360/600/900/1200 وRTL/LTR وفاتح/داكن، واختبار price-list responsive موجود. لم يظهر عمل وظيفي أكبر متبقٍ في هذا النطاق؛ قبول المالك البصري والطباعة اليدوية يبقيان مطلوبين.

## Print P4.1 current checkpoint — 2026-12-19

This section supersedes the earlier Print P4 status in this file. Stage 0 is implemented in code; Stage 1 is implemented on temporary branch `work/print-p4-1-continuation` pending CI and transfer to PR #260. The latest PR run had one failure in the reset-failure test fixture; the fixture was corrected by seeding valid stored settings before testing delete/write failure. Stage 2 template management CRUD, search/sort and permission-gated responsive screen remain outstanding. Do not merge PR #260 until the transferred final SHA has Analyze, all five test shards and CI gate green.


### Print P4.1 — 2026-12-19 checkpoint

Stage 0 and Stage 1 are implemented in the continuation branch; Stage 2 management CRUD has now been added there. The new /settings/printing/templates screen uses shared CRUD/form components and print.templates.manage fail-closed checks. Backend does not expose server-side search/sort/pagination, so the client loads up to 500 rows and filters/sorts/pages locally. Built-in templates are immutable but duplicable; archive maps to is_active=false, with no hard delete. Added query/cubit tests; responsive widget coverage and final CI on the PR SHA remain pending. PR #260 remains Draft/unmerged.
