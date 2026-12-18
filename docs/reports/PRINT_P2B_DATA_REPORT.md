# PRINT P2B DATA — تقرير التنفيذ

## الحالة الحالية

**تنفيذ B1 وB2 موجود على الفرع، لكن التسليم غير معتمد بعد.** يلزم CI أخضر على رأس الفرع، كما أن دعم ارتفاع الورقة nullable في نموذج القالب ما زال يعتمد على معالجة P2A.

- الفرع: `feat/print-p2b-data`
- PR: [#239](https://github.com/AhmadKabawa/my_accounting_software/pull/239) — Draft
- الأساس: `vscode` عند `4703855b542b4c190436010c58d0652fcb17e9ca`
- رأس الفرع عند تحديث هذا التقرير: `5ff507d3a59b507df5e14f06a02f8146022fe08c`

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
- تقسم طلبات المتغيرات إلى دفعات لا تتجاوز 500، وتُقيد اختيارات قوائم الأسعار إلى 5 والعملات إلى 4.
- لا تُطلب الأسعار إلا عند وجود `catalog.manage` أو `pricing.manage`، بما يطابق عقد `get_product_print_data`. لا تُبنى أي قيمة تكلفة ولا تُعرض.
- تتعامل البيانات مع المفقود وغير النشط و`rate_missing` دون تحويلها إلى سعر صفري.

## الاختبارات المضافة/المعدلة

- تخزين metadata والتوافق مع cache P1 القديم.
- إظهار القوالب المعطلة عند `includeInactive` فقط، fallback عند فشل remote، منع استبدال القوالب المدمجة، الحفظ والتعارض والتحقق.
- اختبار إزالة القوالب القديمة من cache بعد refresh ناجح، وعدم إحياء قالب remote أعاد أنه غير موجود.
- نسخ السجلات وحدود التركيب والحقول الاختيارية وعلامة التقريب.
- parser وbuilder والحقول والأسعار المفقودة ومعدل الصرف، صلاحيات الأسعار، وحدود الدفعات 500/5/4.

## حدود الملكية والتكامل

- لم تُعدّل ملفات `template/`, `render/`, `transport/`, `encoding/`, `application/`, `device/`, أو `built_in_print_templates.dart`، ولم يُعدّل `pubspec.yaml`.
- ملفات Core المشتركة عُدلت بالإضافة فقط؛ لم تُحذف تغييرات الطرف الآخر.
- عقد backend يسمح بأن تكون `height_mm` فارغة لقالب `sheet`، لكن نموذج/codec القالب الحالي يطلب `heightMm` رقمياً. محول P2B يحافظ على حقيقة null ويتجاوز الصف الذي لا يمكن تمثيله بدلاً من اختراع ارتفاع. أُبلغ منفذ P2A بذلك في PR #240 بتاريخ 2026-12-18؛ يلزم دعم nullable أو قرار تمثيل صريح قبل اعتبار جميع قوالب sheet مدعومة.
- لم تُنفذ كتابة مباشرة على Supabase أو migrations أو مفاتيح خدمة.

## CI والتحقق

- لا تتوفر بيئة Flutter محلية في جلسة التنفيذ؛ لم يُشغّل `dart format` أو `flutter analyze` أو `flutter test` محلياً.
- فشل run [#12564](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50203015932) أولاً بسبب `product_print.sku`، ثم فشل run [#12573](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50205372939) في الاختبار نفسه بعد محاولة إصلاح غير مكتملة: `productPrint.sku` يخالف شرط أن يكون section بحروف صغيرة. صححناه إلى `productprint.*` في commit `5ff507d3a59b507df5e14f06a02f8146022fe08c`.
- أضيفت معالجة cache واختباراتها بعد ذلك.
- في run #12573 نجح Analyze وأربعة shards، وفشل shard 3/5 فقط بسبب قسم المفتاح بحالة الأحرف. الإصلاح النهائي دفع بعد ذلك، لكن لم يظهر حتى وقت التقرير تشغيل جديد مؤكّد على SHA الجديد.
- أحدث تشغيل مكتمل: [#12573](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50205372939) على `74c925afd1543397c14eb9e34f214741e06db3b1`؛ Analyze وأربعة shards نجحت، لكن shard 3/5 فشل بسبب المفتاح المذكور. الإصلاح اللاحق موجود على `5ff507d3a59b507df5e14f06a02f8146022fe08c`، ولم يتوفر بعد تشغيل CI نهائي على هذا الرأس. لا يُعلن CI أخضر حتى يكتمل.
- لم تُجرَ اختبارات HTTP/JWT فعلية أو طباعة فعلية على جهاز؛ الاعتماد هنا على عقد backend الموثق والاختبارات الآلية.

## المتبقي قبل التسليم

1. انتظار اكتمال CI على رأس الفرع وإصلاح أي فشل جديد.
2. تنسيق دعم `height_mm = null` مع P2A، ثم إضافة اختبار صف sheet ذي ارتفاع nullable بعد اعتماد التمثيل.
3. تحديث PR من Draft فقط بعد اجتياز CI وحسم نقطة nullable، ثم اتخاذ قرار الدمج إلى `vscode`.
