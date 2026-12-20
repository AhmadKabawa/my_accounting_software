# Print P4.2 — حالة التنفيذ والقبول

- الفرع: `feat/print-p4-2-editor-import-export`، مبني على `integration/v2-intake-print-picker-combined-2` بعد إثبات أن P4.1 SHA `bdce5e611812f7282696ae03dcbf665cd27f54ec` سلف في أساس التكامل.
- PR: [#271 Draft](https://github.com/AhmadKabawa/my_accounting_software/pull/271) إلى `vscode`؛ لا دمج ولا دفع إلى `vscode`/ `main`.
- لا إعادة تنفيذ validator أو PrintImageElement أو codec v2 أو شاشة إدارة القوالب. لا migrations أو DML أو تعديل قاعدة حية أو Storage policy.

## المراحل

| المرحلة | الحالة | شرط الإغلاق |
|---|---|---|
| 0 — توثيق P4.1/B-76 | توثيق P4.1 التاريخي وقرار مقارنة السعر وتقييد B-76 موجود. فحص CI P4.2 كشف فشل docs-size في هذا الملف؛ يجري إصلاحه بتقسيم سجل الحالة إلى هذا الملف. | CI كامل أخضر على SHA واحد بعد التقسيم. |
| 3 — محرر القوالب | لم يبدأ؛ محجوب حتى إغلاق 0. | عناصر/خصائص/إعادة ترتيب/نسخ/حذف ومعاينة عبر renderer نفسه، undo/redo، dirty guard، حفظ RPC فقط، ERP31/ERP32، fail-closed. |
| 4 — JSON | لم يبدأ؛ محجوب حتى إغلاق 3 وCI. | تصدير دون DB ids/timestamps/absolute URLs؛ استيراد كقالب جديد؛ رفض JSON/keys/HTML/Script/URLs والمسارات غير الآمنة؛ اختبارات أمنية. |
| 5 — المعايرة | لم يبدأ؛ لا طباعة مادية مثبتة. | built-in read-only calibration template ونتائج فعلية مسجلة في checklist للطابعة التسلسلية وA4 والباركود. |

## قيود B-76

Flutter لا يرفع أو يحذف أو ينظف أصول `print-assets`. المحرر يختار مفاتيح أصول موجودة فقط، والرفع معطّل برسالة ظاهرة. الاستيراد لا يرفع أصولاً ويعلّم المفتاح المفقود. أي حذف/تنظيف/تعديل Storage ينتظر قرار Backend منفصلاً.

## سجل CI

- P4.1: [Run 50543865222](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50543865222) أخضر على SHA `bdce5e611812f7282696ae03dcbf665cd27f54ec` فقط.
- P4.2: [Run 50650825131](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50650825131) فشل على SHA `cd69c95346af02195d41e8f2f01d4feebf638605`: Analyze وshards 0,1,3,4 نجحت؛ shard 2 فشل لأن `docs/implementation/INTEGRATION_REMAINING.md` أصبح 157 سطراً، ولم يكن ضمن baseline الملفات الكبيرة. الإصلاح هو نقل سجل P4.2 إلى هذا الملف المستقل وإبقاء ملخص قصير في ملف التكامل. لا يُعتبر P4.2 أخضر حتى ينجح Analyze + shards 0–4 + CI gate على SHA واحد.
