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


## P4.1 checkpoint update — 2026-12-19

- Stage 0: `PrinterSettingsCubit` is wired to the settings screen and DI. Read/write/reset failures and device discovery failures are represented explicitly. Historical 50x30 and 70x50 price behavior was recovered from the deleted P2 renderers and documented.
- Stage 1: implemented on temporary branch `work/print-p4-1-continuation`: `PrintImageElement`, template background, codec v2 with v1 read compatibility and explicit migration, separate DB schema version, bounded PNG/JPEG/WebP loader, and image rendering.
- Asset limits: 2 MiB download, 4096px maximum side, 4M pixels per image, 8 unique assets and 8M decoded pixels per template. SVG and unsafe paths are rejected. No Storage upload/delete/policy changes.
- PR #260 head `b990959027283ac0c774ddec04397a070417b557` had Analyze and shards 0–3 green; shard 4 failed only because the reset-failure test fixture returned null storage, so delete correctly skipped the write. The fixture was corrected on the temporary branch by seeding valid stored settings.
- Temporary branch SHA before this documentation update: `280e76d04b778c284d412f177d2441bc63c31cc9`. It has not yet been moved to PR #260 and has no green CI result yet.
- Stage 2 template management CRUD, search/sort, permission gating and responsive screen remain unimplemented. PR remains Draft and unmerged.


## 2026-12-19 — Stage 2 implementation checkpoint

Implemented on work/print-p4-1-continuation (not yet transferred to PR #260 at the time of this note):

- Added /settings/printing/templates and a navigation entry from the user menu.
- Added CrudListScreen-based list with create, duplicate, rename, activate/archive, search, name/type sort, and 25-row default paging. AppFormDialog is used for create/rename/duplicate.
- Access is fail-closed on print.templates.manage from get_my_access(). Built-in templates are read-only but can be duplicated. There is no hard delete operation.
- Backend currently returns at most 500 templates and has no server search/sort/page contract; search, sorting and pagination are therefore local over the fetched collection. Stale cached rows are read-only when the remote refresh failed.
- Added cubit/query tests for local sorting, cache reuse, permission denial and stale read-only behavior. Responsive widget tests and final CI are still pending.

No backend migrations, direct table writes, Storage policy changes, or asset uploads/deletes were made. PR remains Draft; no merge to vscode.
