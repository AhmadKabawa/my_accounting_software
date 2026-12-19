# تقرير تقدم P4

هذا تقرير مرحلي مختصر؛ التقرير المرجعي هو [PRINT_P4_FINAL_REPORT.md](PRINT_P4_FINAL_REPORT.md).

**الحالة:** تنفيذ جزئي، وليس إغلاقاً لـ P4.

- آخر commit برمجي اجتاز CI: `4f461b0abe1682fcec9ec908561a44309851091a`.
- التشغيل الناجح: [50445048761](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50445048761).
- المنفذ: إصلاح تباين السعر، إزالة تكرار مشاكل الرسم، cache للمحتوى المجهز لكل كائن سجل متكرر، منع PNG غير المستخدم في ESC/POS مع الإبقاء على RGBA، وميزة طباعة الجاهز فقط.
- غير المنفذ: PrintSettingsCubit، دعم الصور وcodec v2، إدارة القوالب، المحرر، الاستيراد/التصدير، وقالب المعايرة المدمج.
- لم تُختبر طابعات فعلية. لم تُجرَ تغييرات Supabase.

التفاصيل والقيود في التقرير النهائي.


## نقطة تحقق P4.1 — 2026-12-19

- فرع العمل: `feat/print-p4-1-settings-images-templates`.
- PR مسودة: [#260](https://github.com/AhmadKabawa/my_accounting_software/pull/260)، والهدف `vscode`. لم يُدمج.
- أضيف `PrinterSettingsValidator` للتحقق من طريقة الإرسال، المنفذ/الطابعة، حدود baud/DPI/العرض، وإزاحات المعايرة.
- أضيف `PrinterDeviceCatalog` لعزل اكتشاف قدرات النظام والطابعات والمنافذ وWeb Serial عن شاشة الإعدادات، مع اختبارات له.
- شاشة الإعدادات تستخدم catalog وvalidator الجديدين.
- CI على SHA السابق `a9a6a4523dd9ca647eae7b078e01334b53320f36` أخضر بالكامل: Analyze، shards 0–4، وCI gate؛ لا يغطي التغييرات اللاحقة.
- CI على التغييرات الأحدث من SHA السابق ما زال قيد التشغيل/الانتظار؛ لا تُعد هذه النقطة خضراء.
- ما زالت المرحلة 0 جزئية: لم يُستكمل Cubit، تشخيص الأخطاء في طبقة التخزين، ولا المقارنة التاريخية للسعر. المرحلتان 1 و2 لم تُنفذا بعد.



## 2026-12-19 — Stage 2 implementation checkpoint

- Added /settings/printing/templates and a navigation entry from the user menu.
- Added a CrudListScreen-based list with create, duplicate, rename, activate/archive, search, name/type sort, and 25-row default paging. AppFormDialog is used for create/rename/duplicate.
- Access is fail-closed on print.templates.manage from get_my_access(). Built-in templates are read-only but can be duplicated. There is no hard delete operation.
- Backend returns at most 500 templates and has no server search/sort/page contract; search, sorting and pagination are local over the fetched collection. Stale cached rows are read-only when remote refresh failed.
- Added cubit/query tests for local sorting, cache reuse, permission denial and stale read-only behavior. Responsive widget tests and final CI are still pending.

No backend migrations, direct table writes, Storage policy changes, or asset uploads/deletes were made. PR remains Draft; no merge to vscode.
