# fix/ui-catalog-simple-refs — تقرير التنفيذ

## النتيجة الحالية
بدأت تغييرات محدودة على الكود ورفعتها إلى الفرع، لكنها لا تغطي البنود B1–B7 كاملة. لا يُدّعى اكتمال الشاشات أو نجاح الاختبارات.

## أساس العمل
- الفرع: `fix/ui-catalog-simple-refs`
- الأساس: `vscode`
- SHA الأساس: `fe11d2cccc9a5259474fcfdf2fff875c56aeee4f`
- `AGENTS.md` و`CLAUDE.md` تمت قراءتهما والالتزام بحدود الميزات.
- تمت مراجعة سجل الفجوات Scope 1 (`CATALOG_SCOPE_1_POST_MERGE_GAPS.md`)، تقرير CI validation، وتقرير Scope 1 progress. لم يُعثر ضمن قائمة التقارير على تقرير منفصل باسم Brands/Units، لذلك لم أتمكن من التحقق منه بهذا الاسم.

## ما نفّذ جزئياً
- B1: استبدال عرض الوصف بـ ValueOrDash والتاريخ بـ AppDateText، تعطيل duplicate، وتمرير delete-disabled reason. يلزم استكمال بحث slug والوصف، وفلتر استخدام العلامات، رابط المنتجات، إخفاء slug في advanced، وتوثيق TODO للمراجع الخلفية.
- B2: إضافة canDelete من عدادات المنتجات والمكونات، وتطبيق حارس حذف في Cubit (يشمل العملية الجماعية). لم يكتمل عرض الفلتر أو فرز sort_order/usage أو العمود المنسق أو UI المعطّل مع السبب.
- B3: أزيل الاعتماد على خيار إخفاء الحذف deprecated، واستُخدم AppDateText لعرض تاريخ التحديث. لم يُستكمل sort متعدد الحقول أو بطاقة CRUD الموحدة أو سياسة delete disabled reason.
- B4: duplicate معطل في config. الاستخدام وحارس الحذف والبطاقة الموحدة لم تكتمل.
- B5: duplicate معطل في config. وصف ValueOrDash والحذف وCrudCard لم تكتمل.
- B6: تصحيح sortKey إلى `sort_order` واستخدام `AppIcons.genders` بدل أيقونة catalog العامة. لم تُوحد البطاقة ولم تُراجع مفاتيح empty/noResults.
- B7: لم تُضف اختبارات جديدة.

## القرارات الافتراضية/المتطلبات المتبقية
تم تعطيل النسخ في Brands/Tags/Sports. الحذف المعطّل مع السبب لم يكتمل لجميع الشاشات. لم تُغيّر الإحصاءات أو مسارات Core.

## طلبات Core
لم تُنفذ تغييرات Core. لم يثبت بعد أن كل APIs المطلوبة (CrudCard, AppStatusBadge, StatusFilterDropdown, AppDateText, ValueOrDash وAppIcons) مناسبة مباشرة لكل شاشة؛ يجب فحص التواقيع والمستخدمين قبل تعديل الميزات. أي نقص سيُسجل كطلب Core منفصل دون تجاوز نطاق هذا الفرع.

## إضافات الجولة الأخيرة\n- B3 Units: توحيد عرض تاريخ التحديث عبر `AppDateText` وحذف استخدام `hideDeleteWhenCannotDelete` deprecated.\n- B6 Genders: تحديث sort key إلى `sort_order` وأيقونة الجنس إلى `AppIcons.genders`.\n\n## التحقق
- لم يُشغّل dart format.
- لم يُشغّل flutter analyze.
- لم يُشغّل flutter test.
- لا توجد بيئة Flutter محلية ضمن هذه العملية، ولم تُطلب أو تُنفذ أوامر تشغيل التطبيق.
- لم يُفحص CI لهذا الفرع بعد؛ إنشاء الفرع/التقرير لا يشغّل CI بالضرورة.

## حدود هذه الجولة
تُرفع تعديلات جزئية فقط؛ لم يتوفر تحقق تشغيل/تنسيق محلي، وتبقى التعديلات المتبقية والاختبارات مطلوبة قبل اعتبار المهمة مكتملة.
