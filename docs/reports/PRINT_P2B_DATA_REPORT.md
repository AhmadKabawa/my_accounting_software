# PRINT P2B DATA — تقرير التنفيذ

## الحالة الحالية

دخل P2A إلى vscode عبر #240. نجح [CI المرجعي](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50222908911) عند 5043c07b4. دُمج P2B محلياً في 52709de88 على feat/print-p3-final. نجح 819 اختباراً قبل الدمج و199 اختباراً مستهدفاً بعده. يتابع تقرير P3 نتائج الحزمة الكاملة وCI.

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
- عقد backend يسمح بأن تكون `height_mm` فارغة لقالب `sheet`. نُفّذ في P2A جعل `PrintTemplate.heightMm` nullable مع قبول null في codec لقوالب `sheet` فقط، واشتقاق `resolvedHeightMm` من الشبكة والهوامش، واستخدامه في renderer وPDF. أضيفت اختبارات codec/render/PDF.
- عدّل P2B remote adapter ليقبل صف `sheet` ذي `height_mm = null` ويرفض null للأنواع الأخرى، وأضيف اختبار remote source يثبت اشتقاق 75 مم من شبكة 2×2.
- لم تُنفذ كتابة مباشرة على Supabase أو migrations أو مفاتيح خدمة.
