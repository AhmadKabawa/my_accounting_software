# PRINT-CORE — تقرير التنفيذ

## النطاق والقرارات

- الفرع: `feat/print-core-foundation`
- الأساس: `integration/pricing-ui-cat02-sales-units`
- لا تعديل لأي ملف داخل `lib/app/features/**`.
- العقود الجديدة تفصل المحتوى وملف تعريف الجهاز والمُرمِّز والناقل، وتستخدم `Equatable` لقيم المحتوى والوسيط والملف التعريفي.
- اتجاه `auto` في raster يختار RTL عند وجود محارف عربية/عبرية، وLTR للنصوص الأخرى؛ الأكواد تظل LTR صراحةً.
- تنفيذات stub للمتصفح والمنفذ التسلسلي تعيد فشل نقل typed دون رسائل واجهة.
- أبقينا عقود الطباعة القديمة فعالة خلال ترحيل وكيل B.
- أُضيف اعتماد `flutter_libserialport ^0.6.0` لعزل الاتصال التسلسلي داخل `core/platform/print/transport/serial/`؛ المنصات المدعومة للحزمة Android/Linux/macOS/Windows؛ لا Web أو iOS، وتُعطّل الإتاحة تلقائياً على iOS.
- لم تُنفّذ لصاقات gap أو TSPL. ESC/POS يرفض gap وblack-mark صراحةً؛ HTML يقبل gap كصفحة بحجم الملصق.

## الملفات المنشأة

- `label/`: `barcode_symbology.dart`, `label_element.dart`, `label_spec.dart`, `label_batch.dart`.
- `device/`: `media_spec.dart`, `printer_profile.dart`.
- `encoding/`: `label_encoder.dart`, `html/html_label_encoder.dart`, `html/html_escape.dart`, `escpos/raster_label_renderer.dart`, `escpos/escpos_raster_packer.dart`, `escpos/escpos_label_encoder.dart`.
- `application/`: `print_labels_use_case.dart`, `profile_resolver.dart`.
- `transport/`: `print_transport.dart`, `print_transport_failure.dart`, `browser_print_transport.dart`, `serial/serial_print_transport.dart` وتنفيذاته الشرطية.
- اختبارات العقود وHTML وpacker وencoder وrenderer وuse case ضمن `test/core/platform/print/`.

## الملفات المعدّلة

- `print_payload.dart`: إضافة `BytesPrintPayload` مع الإبقاء على `HtmlPrintPayload`.
- `print_di.dart`: تسجيل encoders/transports/use case/resolver كـ lazy singletons، مع إبقاء `PrintService` القديم.
- `print.dart`: تصدير العقود الجديدة.
- `adapters/web_print_service.dart`: استخدام دالة iframe المشتركة.
- `renderers/label_sheet_html.dart`: إعادة استخدام HTML escape المشترك.
- `pubspec.yaml`: إضافة اعتماد serial مع توثيق المنصات. لم يُعدَّل `pubspec.lock` لأنه خارج قائمة الملفات المصرّح بتعديلها في نطاق هذه المهمة؛ أثبت CI نجاح `flutter pub get`.
- `docs/architecture/ADR/0010-print-pipeline.md`, `PLATFORM_STRATEGY.md`, `CORE_MAP.md`.

## نتائج CI النهائية

- تشغيل GitHub Actions رقم `49698715456` (Flutter CI، run #11238) على آخر commit للفرع `ec0366a451991f450536ecd7fed0d230a1a969f7`: **اكتمل بنجاح**.
- `flutter pub get`: ناجح.
- `flutter analyze`: ناجح.
- اختبارات المشروع الكاملة: نجحت الأجزاء الخمسة (shards 0–4).
- `platform_isolation_test` واختبارات الطباعة ضمن مجموعة الاختبارات الكاملة اجتازت في هذا التشغيل.
- `CI gate`: ناجحة.
- خطوة `Targeted test` كانت `skipped` لأنها لا تعمل إلا عند طلب تشغيل مستهدف عبر workflow dispatch؛ مجموعة الاختبارات الكاملة نُفذت ونجحت.
- لا توجد خطوة مستقلة `flutter build web` في هذه الـ workflow؛ لذلك لا ندّعي تحقق بناء الويب.
- لا توجد بيئة Flutter محلية؛ كل التحقق المنفذ موثق من GitHub Actions، ولم يُدّع تشغيل محلي.

## ما لم يُتحقق منه فعلياً / ما بقي خارج إمكانات CI

- طابعة SENOR GTP-290B3 الفعلية واتصالها عبر المنفذ التسلسلي.
- شكل الخط العربي وتشكيله واتجاهه على الورق الفعلي، وضبط الهوامش والقص والتغذية.
- اكتشاف المنافذ وواجهة اختيار الطابعة وWeb Serial وTCP.
- TSPL ومحاذاة gap/black-mark؛ هذه مؤجلة عمداً وليست جزءاً من أساس PRINT-CORE الحالي.
- بناء Windows فعلياً مع DLLs وdriver وبيئة الطابعة؛ دعم الحزمة للمنصة لا يعادل اختبار التطبيق الفعلي.
- ترحيل مستهلكي الميزات (الباركود والتسعير) إلى العقود الجديدة يظل عملاً منفصلاً متزامناً؛ لذلك تبقى العقود القديمة فعالة ولا يُحذف أي مسار قديم قبل اكتمال الترحيل والتحقق منه.
