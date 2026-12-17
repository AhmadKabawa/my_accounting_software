# PRINT FOUNDATION P1 — تقرير التنفيذ

## النطاق والقرارات

- الفرع: feat/print-foundation-p1
- الأساس: feat/sales-units-ui-step1
- لا تغييرات على واجهات وحدات البيع أو حوارات الباركود/التسعير الحالية، ولا تغييرات خلفية أو dependencies.
- القوالب JSON ذات schema version فقط؛ لا HTML أو سكربت. الحدود مركزية في PrintTemplateLimits.
- بيانات المنتج لا تُسجل في Core؛ الميزة تزوّد PrintFieldRegistry لاحقاً.
- القيم المالية تعتمد Money وAmountFormatter دون قيم مالية من نوع double.
- الإعدادات محلية حسب الدور. أُبقي PrinterProfileResolver.resolve(MediaSpec) القديم؛ أضيف resolveForRole كمسار اختياري متوافق.
- اختيار تحفظي: الناقل التسلسلي الحالي لا يقبل منفذاً/baud ديناميكياً، لذلك لا يوجّه resolver إلى منفذ محفوظ إلا إذا طابق إعداد البناء الفعلي. يلزم توسيع عقد الناقل في دفعة لاحقة لاستخدام منافذ يختارها المستخدم.

## ما أُضيف

- نماذج قالب immutable وعناصر field/static/barcode/two-column row.
- Codec JSON مع نتيجة typed، تحقق من schema والحقول والأبعاد والأطوال والـ HTML-like content.
- تعريفات الحقول العامة وسجل typed وPrintRecord/PrintValue.
- PrintComposer خالص مع استثناءات typed وخيارات ظهور للطبعة فقط وحدود LabelLimits.
- عقد remote source، كاش StorageService، مستودع مركب، وثلاثة قوالب مدمجة.
- PrinterRole وإعدادات محلية typed لكل دور، وتوسيع resolver مع إبقاء API القديم.
- exports وتسجيل DI مشروط بتوفر StorageService.
- PrintTemplateKeys لأسماء القوالب باللغتين، مسجلة في key_registry.dart خارج Core.
- اختبارات codec والمركّب والإعدادات وحدود الاستيراد.

## ما لم يُنجز أو لم يُتحقق منه

- لم تُشغّل Dart formatter أو Flutter analyze أو flutter test في بيئة محلية (Flutter SDK غير متاح)؛ جرى الاعتماد على workflow الذي يثبت إصدار Flutter ويشغّل التحليل والاختبارات.
- لم تُختبر طابعة فعلية، ولا تشكيل العربية على الورق، ولا أي منصة فعلية.
- لم يُختبر أي جهاز/طابعة فعلية، ولا تشكيل العربية على الورق، ولا أي منصة فعلية.
- لم يُنفّذ رسم الصورة النهائية، ولا الناقل القابل لتكوين المنفذ/baud من الإعدادات المحفوظة، ولا واجهة تبويب الطباعة أو المحرر أو تكامل الخلفية.
- القوالب المدمجة الحالية تمثل عقوداً أولية عامة للملصق 50×30 وبطاقة السعر 70×50 وA4؛ يلزم تدقيق بصري/محتوى مقابل الحوارات القديمة قبل اعتمادها إنتاجياً.

## الأعمال المتبقية للدفعات التالية

1. الرسم والنواقل: Flutter painter واحد ينتج صورة واحدة، معاينة، تحويل DPI، قص ومعايرة، وتنفيذ ناقل يقبل إعدادات الدور فعلياً.
2. تبويب الطباعة وربط الحقول ببيانات الميزات دون جعل Core يعرف المنتجات.
3. مصدر الخلفية وسياسة التزامن/إصدارات القوالب وRLS.
4. محرر القائمة والمعاينة وحفظ النسخ المخصصة.

## معلومات البناء والتحقق

- آخر commit للكود: `ce1df9377044c61028f1f1f86e8819d430837d5f` (يشمل ترتيب remote → cache → built-in، حماية القوالب المدمجة، وتجاهل التحقق عن العناصر المخفية في الطبعة مع اختبار العناصر المتداخلة وإصلاح وسيط الاختبار المسمّى).
- تشغيل GitHub Actions: [قائمة تشغيل workflow على الفرع](https://github.com/AhmadKabawa/my_accounting_software/actions/workflows/flutter-ci.yml?query=branch%3Afeat%2Fprint-foundation-p1). نجح التشغيل [#12045](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/49968479331) على commit `ce1df9377044c61028f1f1f86e8819d430837d5f`: Analyze، الشظايا 0–4، وCI gate جميعها `success`. أظهر تشغيل سابق (#11979) فشل حماية معرّف قالب مدمج، وأظهر تشغيل لاحق (#12020) خطأ وسيط اختبار مسمّى؛ أُصلح السببان ثم اجتاز commit أعلاه كامل CI.
- Workflow: `.github/workflows/flutter-ci.yml`، Flutter 3.38.1، Analyze وخمسة test shards ثم CI gate.
