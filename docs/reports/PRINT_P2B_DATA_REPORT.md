# PRINT P2B DATA — تقرير التنفيذ

## الحالة الحالية

**تنفيذ B1 وB2 موجود، وCI على رأس P2B أخضر، لكن التسليم غير معتمد بعد.** تم إنشاء فرع تكامل من أحدث `vscode` وإعادة توجيه PR #239 إليه. يبقى اعتماد ارتفاع `sheet` nullable من P2A وإعادة CI على الناتج المتكامل قبل الدمج النهائي.

- الفرع: `feat/print-p2b-data`
- PR: [#239](https://github.com/AhmadKabawa/my_accounting_software/pull/239) — Draft
- فرع التكامل: `integration/print-p2b-vscode`، من `vscode` عند `d65c2304002e4383f28cc03a5e18482d8225838d`
- رأس فرع P2B: `c74d1b87b0dae4b4f1c56aeae33e004ab3531575`

## B1 — تخزين قوالب الطباعة

- أضيفت `StoredPrintTemplate` و`PrintTemplateRemoteMeta` ونتائج الحفظ المختومة: Saved / Conflict / Invalid / Forbidden / Failed.
- توسعت واجهة المستودع لتقديم القوالب مع metadata، وبيانات `isStale/remoteFailed`، وخيار `includeInactive`، والحفظ مع `dbId/expectedUpdatedAt`، ونسخ القالب المدمج إلى قالب جديد.
- توسعت الذاكرة المحلية لتخزين metadata مع الحفاظ على قراءة صيغة P1 القديمة.
- المستودع المركب يقدّم القوالب المدمجة، ويمنع استبدال معرفاتها، ويستخدم cache عند فشل remote. عند نجاح جلب المجموعة يستبدل cache بالمجموعة الحالية حتى لا تبقى قوالب محذوفة/قديمة.
- أضيف مصدر remote لـ`public.print_templates` وRPC `save_print_template` مع تحويل `price_tag`، metadata، optimistic concurrency، وتحويل ERP31/ERP32 وERP16.
- أضيف التسجيل في DI.
- أضيفت `print.templates.manage` إلى مفاتيح الصلاحيات المعروفة، ورسائل ERP31/ERP32 بالعربية والإنجليزية.

## B2 — بيانات المنتج والتركيب

- أضيف `PrintFieldDefinition.required` افتراضياً false و`PrintMoneyValue.approximate` افتراضياً false مع بادئة التقريب `≈`.
- أضيف `PrintRecord.copies` افتراضياً 1. يوسّع `PrintComposer` النسخ لكل سجل متتالياً (A,A,B,B)، ويجمعها مع نسخ المستند، ويرفض القيم غير الصالحة والإجمالي فوق حد 500.
- أضيف سجل حقول المنتج بمعرفات ثابتة، ومحلل بيانات RPC، واختيارات اللون/المقاس/المكونات/الأسعار، وbuilder وloader ومصدر remote ومستودع DI.
- يصل builder الآن جميع قوائم الأسعار المختارة (حتى 5) وجميع العملات المختارة (حتى 4): يبني `price` من أول قيمة صالحة، ويضمّن في `priceAll` أسعار كل قائمة وعملة مع اسم القائمة عند تعدد القوائم. لا تُهمل القوائم التالية بعد الأولى.
- تقسم طلبات المتغيرات إلى دفعات لا تتجاوز 500، وتُقيد اختيارات قوائم الأسعار إلى 5 والعملات إلى 4.
- لا تُطلب الأسعار إلا عند وجود `catalog.manage` أو `pricing.manage`، بما يطابق عقد `get_product_print_data`. لا تُبنى أي قيمة تكلفة ولا تُعرض.
- تتعامل البيانات مع المفقود وغير النشط و`rate_missing` دون تحويلها إلى سعر صفري.

## الاختبارات المضافة/المعدلة

- تخزين metadata والتوافق مع cache P1 القديم.
- إظهار القوالب المعطلة عند `includeInactive` فقط، fallback عند فشل remote، منع استبدال القوالب المدمجة، الحفظ والتعارض والتحقق.
- اختبار إزالة القوالب القديمة من cache بعد refresh ناجح، وعدم إحياء قالب remote أعاد أنه غير موجود.
- نسخ السجلات وحدود التركيب والحقول الاختيارية وعلامة التقريب.
- parser وbuilder والحقول والأسعار المفقودة ومعدل الصرف، صلاحيات الأسعار، وحدود الدفعات 500/5/4.
- اختبار متعدد القوائم يثبت تضمين قيم Retail وWholesale لكل عملة مختارة، مع حفظ علامة التقريب.

## حدود الملكية والتكامل

- لم تُعدّل ملفات `template/`, `render/`, `transport/`, `encoding/`, `application/`, `device/`, أو `built_in_print_templates.dart`، ولم يُعدّل `pubspec.yaml`.
- ملفات Core المشتركة عُدلت بالإضافة فقط؛ لم تُحذف تغييرات الطرف الآخر.
- عقد backend يسمح بأن تكون `height_mm` فارغة لقالب `sheet`، لكن نموذج/codec القالب الحالي يطلب `heightMm` رقمياً. محول P2B يحافظ على حقيقة null ويتجاوز الصف الذي لا يمكن تمثيله بدلاً من اختراع ارتفاع. أُبلغ منفذ P2A بذلك في PR #240 بتاريخ 2026-12-18؛ يلزم دعم nullable أو قرار تمثيل صريح قبل اعتبار جميع قوالب sheet مدعومة.
- لم تُنفذ كتابة مباشرة على Supabase أو migrations أو مفاتيح خدمة.

## CI والتحقق

- لا تتوفر بيئة Flutter محلية في جلسة التنفيذ؛ لم يُشغّل `dart format` أو `flutter analyze` أو `flutter test` محلياً.
- أحدث تشغيل كامل على رأس P2B `c74d1b87b0dae4b4f1c56aeae33e004ab3531575` هو [#12596](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50208375013)، ونتيجته **SUCCESS**: Analyze، الشاردات 0/5 إلى 4/5، وCI gate كلها ناجحة؛ الاختبار المستهدف تخطّاه workflow حسب شروطه.
- PR #239 أُعيد توجيهه إلى `integration/print-p2b-vscode`، المبني على أحدث `vscode` عند `d65c2304002e4383f28cc03a5e18482d8225838d`. نجاح #12596 يغطي هذا الأساس، لكن يلزم تشغيل CI جديد بعد أي تغيير في عقد P2A أو حل تعارضات التكامل.
- P2A منفصل: أحدث تشغيل له [#12627](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50211985294) نجحت فيه الشاردات الخمسة، لكن Analyze وCI gate فشلا بسبب تحذير import غير مستخدم في `lib/app/features/catalog/products/presentation/widgets/product_table_columns.dart:1`، وهو ملف موجود في أساس `vscode` وخارج نطاق الطباعة. أُبلغ PR #240 بذلك؛ لم أعدّل الملف خارج النطاق.
- لا توجد كتابة مباشرة على Supabase أو migrations. لم تُجرَ اختبارات HTTP/JWT فعلية أو طباعة فعلية على جهاز؛ الاعتماد هنا على عقد backend الموثق والاختبارات الآلية.

## المتبقي قبل التسليم

1. إكمال تعديل P2A لجعل `heightMm` nullable حصراً لقوالب `sheet`، مع اشتقاق ارتفاع الصفحة الفعلي من شبكة الورقة والهوامش في renderer وPDF وإضافة اختبارات codec/render/PDF.
2. معالجة تحذير Analyze الموجود في أساس `vscode` ضمن إصلاح مستقل/منسق، ثم إعادة CI على P2A.
3. دمج P2B في فرع التكامل بعد حسم عقد الارتفاع، حل أي تعارضات، وتشغيل CI كامل على الناتج.
4. إنشاء PR نهائي من فرع التكامل إلى `vscode`، وعدم الدمج حتى نجاح Analyze والشاردات الخمسة وCI gate.
