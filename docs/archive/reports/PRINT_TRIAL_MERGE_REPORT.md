# PRINT-TRIAL-MERGE — تقرير الدمج التجريبي

## النتيجة والنطاق

- فرع التجربة: `integration/print-pipeline-barcode-trial`
- الأساس: `integration/pricing-ui-cat02-sales-units` عند `7ae1e8279ba0e55d2d918df0354fb5f520d71bd9`
- فرع الهجرة: `feat/print-migration` عند `5294f4133398f5349b04015d2b1cafeaf0d95ba9`
- أساس الطباعة: `feat/print-core-foundation` عند `eb2343c2f0a023906d40a4b1a2483f4791c79585`
- نُفّذ الدمج على فرع التجربة فقط، بعمليتي merge commit حقيقيتين. لم يُفتح PR جديد، ولم يُدمج PR #218 أو #219، ولم تُحرّك الفروع الأصلية أو فرع الأساس.

## سجل الدمج

1. دمج `feat/print-migration`:
   - merge commit: `92be91300d3eadc461b1d78c07b847d081ff96c6`
   - الوالدان بالترتيب: الأساس `7ae1e8279ba0e55d2d918df0354fb5f520d71bd9` ثم migration `5294f4133398f5349b04015d2b1cafeaf0d95ba9`.
   - شجرة هذا الدمج مطابقة لشجرة migration؛ فحص GitHub Compare أثبت أن الأساس سلف مباشر للفرع الوارد (45 commit للأمام، صفر للخلف)، لذلك لم تكن هناك تغييرات متزامنة في الأساس تستلزم حل تعارضات.

2. دمج تحديث توثيق `feat/print-core-foundation`:
   - merge commit: `69f613eb3b84627ec7ea4ea501a8e2c71cd50b4b`
   - الوالدان بالترتيب: merge commit السابق `92be91300d3eadc461b1d78c07b847d081ff96c6` ثم core `eb2343c2f0a023906d40a4b1a2483f4791c79585`.
   - المقارنة بين `ec0366a451991f450536ecd7fed0d230a1a969f7` و`eb2343c2f0a023906d40a4b1a2483f4791c79585` أثبتت وجود commit واحد فقط وتغيير ملف واحد: `docs/archive/reports/PRINT_CORE_REPORT.md` (10 إضافات و8 حذف). تم تحديث هذا الملف وحده فوق شجرة migration، مع إبقاء بقية ملفات الهجرة كما هي.

## مراجعة انتقال الطباعة والقديم المتبقي

- نقلت ميزتا الباركود والتسعير إلى `PrintLabelsUseCase` و`LabelSpec` وملفات تعريف الطابعة والمُرمِّزات والناقلات المشتركة.
- ملفات API القديمة التي أزيلت في فرق الهجرة تشمل: `PrintService` و`PrintableDocument` و`PrintJob` و`PrintFormat` و`PrintCapabilities` و`PaperSpec` ومحوّل خدمة المتصفح القديم وHTML renderer القديم للملصقات.
- لا تزال `PrintPayload` و`PrintResult` موجودة عمداً بوصفها عقوداً مشتركة للحمولات والنتائج التي تستخدمها المُرمِّزات والناقلات الجديدة؛ لا تمثلان عودة إلى API المستندات القديم.
- تمت مراجعة نقاط تسجيل DI ومستهلكي الطباعة الظاهرة في ميزتي الباركود والتسعير، وكذلك ملفات Core الخاصة بالـ use case والـ resolver والناقل التسلسلي. هذا فحص مصدر موجّه، وليس ادعاءً بتنفيذ `git grep` محلي شامل؛ لا توجد بيئة Git/Flutter محلية في هذه المهمة.
- لم تُجرَ تغييرات على قاعدة البيانات أو Supabase أو migrations.

## تشغيل تجربة الطباعة

الإعداد التسلسلي يُقرأ وقت البناء من:
- `PRINT_SERIAL_PORT`: اسم المنفذ، مثل `COM3`.
- `PRINT_SERIAL_BAUD`: سرعة الاتصال، الافتراضي `9600`.
- إعداد الاتصال: 8 data bits، parity 0، stop bits 1، دون flow control، ومهلة الكتابة 10 ثوانٍ.

في PowerShell على Windows، بعد إعداد `config/dart_defines.json` وفق README، يمكن تشغيل التطبيق هكذا:

```powershell
flutter run -d windows --dart-define-from-file=config/dart_defines.json --dart-define=PRINT_SERIAL_PORT=COM3 --dart-define=PRINT_SERIAL_BAUD=9600
```

ولإنشاء نسخة Windows:

```powershell
flutter build windows --dart-define-from-file=config/dart_defines.json --dart-define=PRINT_SERIAL_PORT=COM3 --dart-define=PRINT_SERIAL_BAUD=9600
```

للتجربة عبر الويب (لا يوجد Serial على Web؛ اترك متغيرات المنفذ خارج الأمر):

```powershell
flutter run -d chrome --dart-define-from-file=config/dart_defines.json
flutter build web --dart-define-from-file=config/dart_defines.json
```

## المسارات المتوقعة

- **الباركود — ملصق 50×30 مم:** يستخدم ملف تعريف المتصفح وHTML، ويفتح حوار طباعة المتصفح.
- **الباركود — A4:** يستخدم HTML وحوار طباعة المتصفح.
- **الباركود — Roll:** إذا كان `PRINT_SERIAL_PORT` مضبوطاً على Windows/Android/Linux/macOS، يختار ملف ESC/POS وينقل البيانات عبر المنفذ؛ إذا لم يتوفر المنفذ، يحلّ resolver إلى ملف المتصفح.
- **بطاقات الأسعار — A4:** HTML وحوار طباعة المتصفح.
- **بطاقات الأسعار — Thermal page / gap:** تستخدم HTML كصفحة بحجم الملصق. هذا لا يعني وجود gap sensing أو محاذاة فجوة فعلية من ESC/POS.
- **بطاقات الأسعار — Roll:** تستخدم الناقل التسلسلي عند توفره، وإلا ملف المتصفح. المقاسان المتاحان في الحوار 50×30 و70×50 مم.

## ما لم يتحقق مادياً

- لم تُختبر طابعة SENOR GTP-290B3 أو أي طابعة فعلية، ولا اكتشاف COM، ولا تعريفات Windows أو DLLs في جهاز مستهدف.
- لم تُعاير الهوامش أو التغذية أو القص أو حساسات black-mark/gap.
- لا يدعم ESC/POS حالياً gap/black-mark أو TSPL؛ تنفيذ gap الفعلي مؤجل.
- تشكيل العربية واتجاه النص على الورق الفعلي غير مثبتين. نجاح اختبارات CI لا يثبت جودة الطباعة المادية.
- لا يوجد ادعاء ببناء Windows أو Web في هذه الجلسة؛ أوامر البناء أعلاه خطوات تجربة مستقبلية.

## CI

- دفع تحديث الفرع التجريبي شغّل GitHub Actions: Flutter CI، run `49706663891` على commit `69f613eb3b84627ec7ea4ea501a8e2c71cd50b4b`.
- عند كتابة هذا التقرير كانت الحالة المرصودة `pending` ولم تظهر وظائف jobs بعد؛ لا تُسجل هنا نتيجة نجاح غير متحققة. راجع تشغيل CI المرتبط بالـ commit النهائي قبل اعتماد التجربة.
- لا توجد بيئة Flutter محلية، ولم يُدّع تشغيل `flutter analyze` أو `flutter test` محلياً.


## P5 consolidation addendum

This report records the earlier print-pipeline trial as it stood when the report was written. Its historical statements about PR #218 and PR #219 being unmerged are not the current integration status; the authoritative final merge sequence and CI results are recorded in `docs/archive/reports/CAT-02_progress/p5_consolidation.md`.
