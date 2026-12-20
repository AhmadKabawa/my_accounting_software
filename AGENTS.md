# تعليمات العمل لمشروع VAUDE ERP

هذه القواعد ملزمة لكل أداة AI (Claude Code وCodex وCursor وغيرها). المشروع Flutter/Dart Feature-first + GetIt + Cubit/Bloc + Dio + Supabase.

## Preflight

افتح بالترتيب (لا تكتفِ بعناوين الملفات):
1. [ARCHITECTURE_RULES](docs/architecture/ARCHITECTURE_RULES.md)، [KNOWN_PITFALLS](docs/architecture/KNOWN_PITFALLS.md)، [SCREEN_BUILD_PLAYBOOK](docs/design/SCREEN_BUILD_PLAYBOOK.md).
2. [CORE_MAP](docs/architecture/CORE_MAP.md)، ثم ملفات Core الفعلية وتوقيعاتها ومستهلكوها واختباراتها، ثم [CORE_USAGE](docs/architecture/CORE_USAGE.md).
3. [شجرة نوع الشاشة](docs/ui/screen_type_decision.md)، ثم الوصفة التي تحددها الشجرة.
4. [مصفوفة الخصائص](docs/ui/screen_capabilities.md)، [قواعد التخطيط](docs/ui/layout_rules.md)، [المحررات](docs/ui/editors.md)، [التكرار](docs/ui/duplicate_rules.md)، [EntityPicker](docs/ui/entity_picker.md).
5. [LOCALIZATION](docs/architecture/LOCALIZATION.md)، [enforcement](docs/ui/enforcement.md)، [فجوات Core](docs/ui/core_gaps.md).
6. [FEATURE_CHECKLIST](docs/architecture/FEATURE_CHECKLIST.md)، [FEATURE_TEMPLATE](docs/architecture/FEATURE_TEMPLATE.md)، مواصفة الشاشة في [docs/design/specs](docs/design/specs/) وعقود [الباك إند](docs/backend/).
7. اكتب **Screen Design Brief** (قبل كتابة الكود) وفق المصفوفة: نوع الشاشة، كل خاصية نعم/لا + سبب سطر، وربط API فعلي، وأي استثناء. لا تنفّذ خاصية لا يحتاجها المستخدم؛ لا تتجاوز دراسة أي خاصية. عدّل الـ Brief عند تغيير القرار.

## عند تعارض مصدرين
الترتيب الحاكم: الاختبارات الحارسة أولاً، ثم AGENTS.md، ثم وثائق docs/ui، ثم skills. أبلغ عن التعارض في وصف التغيير ولا تختر عشوائياً؛ الكود وعقد البيانات يحددان الإمكانات الفعلية.

## قواعد قاطعة (راجع [enforcement](docs/ui/enforcement.md))

- حدود الأسطر من [ثوابت الاختبارات](test/architecture/architecture_limits.dart): presentation ≤300 سطر (pages/widgets/sections/dialogs)، list config ≤250 سطر (*_list_config.dart). الوثائق الإرشادية الجديدة/المعدلة <150 سطر؛ AGENTS <120 سطر. قسّم بحسب المسؤولية ولا تغيّر المسار للتحايل. المواصفات التاريخية الطويلة القائمة لا تُختصر لمجرد نقلها.
- الترجمة: enum implements AppKey في feature/presentation/localization أو core/localization/keys؛ اشتق `<section>.<name>` وسجّل ...XKeys.values في [key_registry.dart](lib/app/localization/key_registry.dart). مثال BrandsKeys.brandName مع ar/en؛ متغيرات القيم المتطابقة مثل {count} تُمرر بـ namedArgs؛ لا مفتاح مكرر/غير مسجّل أو نص فارغ أو @name. [اختبار السجل](test/localization/key_registry_test.dart).
- لا أبعاد/تباعد/ألوان/مدد واجهة ثابتة خارج توكنز Core (حتى widgets المشتركة تستخدمها)؛ صح: context.ui.spacing.md وAppComponentSize وcontext.ui.theme.colors؛ خطأ: SizedBox(width: 12)، Colors.red، Duration ثابتة لتأثير واجهة. المصادر: [app_enums](lib/app/core/presentation/design_system/responsive/engine/app_enums/)، [app_colors.dart](lib/app/core/presentation/design_system/theme/app_colors.dart)، [app_motion.dart](lib/app/core/presentation/design_system/tokens/app_motion.dart). القاعدة أوسع من regex الاختبار؛ لا تخلط أرقام الأعمال مع التوكنز.
- tr: مرّر AppKey مباشرة عند قبول المكوّن له (صح: AppText(BrandsKeys.title)، AppButton(CommonKeys.save, onPressed: save))؛ عند حاجة String استخدم .tr(context: context) أو CatalogUiKeys.resultsCount.tr(context: context, namedArgs: {'count': count.toString()}) (من filter_bar_layout.part.dart؛ خطأ: 'brands.title'.tr() أو AppText.raw('Save') أو تركيب جملة مترجمة بالجمع).
- كل قائمة CRUD تقليدية تمر بـ CrudListScreen + CrudListConfig؛ AppDataView وحده ليس محركاً. سجّل الشاشة في [screen registry](docs/ui/screen_registry.md)؛ الاستثناء فقط وفق [الشجرة](docs/ui/screen_type_decision.md) و[سجل الاستثناءات](docs/ui/screen_exceptions.md).
- محرر كيان أساسي عبر EntityEditor أو محوّل CrudEditorDialog/نقطة التحرير المشتركة؛ لا تبنِ lifecycle مستقلاً أو تحايل تخطيطياً عند نقص Core؛ اتبع [editors](docs/ui/editors.md).
- أي إضافة/تعديل/إزالة/إهمال في Core: سجّل [CORE_CHANGELOG](docs/core/CORE_CHANGELOG.md) وحدّث الوثيقة المعنية في التغيير نفسه؛ وإلا فالتغيير غير مكتمل.

## Deprecated / بديل (لا تستخدم القديم في عمل جديد)

| قديم/محظور | البديل |
|---|---|
| AppLookupPicker, LookupMultiPicker, LookupSinglePicker, LookupFilterBar, CategorySelectionPicker (أزيلت) | LookupPickerField / LookupSinglePickerField للمنتج؛ CoreEntityPickerField.fromSource خارج الكتالوج |
| AppQuickCreateDialog (LEGACY قائم) | AppQuickCreateLauncher → محرر الكيان نفسه عبر QuickCreateLauncher |
| SearchableDropdown لاختيار كيان جديد | CoreEntityPickerField أو قالب المنتج؛ لا تستبدل فلاتر قائمة ثابتة بلا سبب |
| ListPageTemplate (وسم @Deprecated للـslots): filterBar/activeFilters/viewModeSwitcher؛ actions؛ primaryAction | toolbar (ListToolbarConfig)؛ stats؛ addAction؛ استعمل CrudListConfig في صفحات CRUD |
| AppFormDialog.onReset (deprecated) | onRestoreOriginal |
| CrudFlowsConfig.hideDeleteWhenCannotDelete (deprecated) | canDelete + سبب منع محلي؛ الزر ظاهر ومعطل |
| SnackBar/ScaffoldMessenger، TextButton/ElevatedButton/IconButton/TextFormField خام | MessageViewWidgets، AppButton/AppIconButton/AppTextField |
| أزرار الصف النصية | AppRowActions + AppRowAction |
| زر حفظ صفحة ممتد على الحاسوب أو Row من أزرار Expanded دون حاجة | FormActionBar في FormPageTemplate؛ AppButtonGroup لبقية الإجراءات |

تم وسم slots القديمة في ListPageTemplate مع الإبقاء على التوافق. لا تُعِد APIs المحذوفة، ولا تُهمل SearchableDropdown أو ListPageTemplate نفسه ما دام لهما استخدام مشروع. راجع [فجوات Core](docs/ui/core_gaps.md) قبل أي deprecation إضافي.

## العمل الآمن والمعمارية

- احفظ Feature-first وحدود data/domain/presentation؛ لا تستورد ميزات أخرى إلا بالعقود والمسارات المعتمدة. لا تكرر Dio أو GetIt أو Failure/ExceptionMapper؛ سجّل DI في composition root فقط.
- اكتب أقل كود صحيح وآمن؛ لا packages/abstractions أو TODO أو بيانات وهمية بلا حاجة. افحص الاستخدام والمصدر قبل إنشاء/حذف Core؛ لا تضع منطق أعمال/حسابات داخل Widgets.
- استخدم Cubit افتراضياً، sealed + Equatable؛ Bloc عند الحاجة للتزامن ([ADR-0002](docs/architecture/ADR/0002-state-modeling-and-bloc-vs-cubit.md)). State للبيانات وEffects للأحداث؛ GoRouter للتنقل؛ أغلق Controllers/Cubits، ألغِ الطلبات، افحص mounted بعد await.
- استخدم Money وAmountFormatter وMoneyRounding كما في [ADR-0005](docs/architecture/ADR/0005-money-type-and-amount-formatter.md)، لا double للحساب المالي. لا تخترع قواعد مالية أو مخزون أو ترحيل؛ تحقق من عقود ERP واطلب حسم الغموض المؤثر.
- Supabase عبر Dio المشترك؛ لا service_role أو أسرار أو print أو تسجيل بيانات حساسة؛ RLS والتحقق الخادمي، الصلاحية بالفرع من AccessSnapshot، لا يكفي إخفاء الزر. اتبع قواعد Retry/idempotency وTokens.
- v1 متصل؛ لا تفترض جاهزية المزامنة المحلية/outbox في v2؛ اتبع [OPEN_DECISIONS](docs/OPEN_DECISIONS.md) ونطاق المرحلة.
- Web أولاً؛ اعزل API المنصة وdart:io ([PLATFORM_STRATEGY](docs/architecture/PLATFORM_STRATEGY.md))؛ راعِ CORS/HTTPS وRTL/LTR والثيم والاستجابة. لا تدّعِ تحقق منصة لم تُختبر.
- اختبر السلوك المعدّل والحالات الحدية والفشل والإلغاء؛ اعزل الشبكة، نسّق Dart المعدّل، واذكر ما لم يُختبر. في مهمة توثيق لا تعدّل كود التطبيق؛ حدّث الحراس المرتبطين بالتوجيه فقط عند الحاجة.
- اعمل بفرع مستقل ولا تدمج تلقائياً إلا بطلب صريح. راجع diff ونطاق التغييرات والأمان؛ لخّص النتائج والقيود. اتبع [CODING_STANDARDS](docs/architecture/CODING_STANDARDS.md) و[فهرس المعمارية](docs/architecture/README.md).

## مراجع

- [CORE_TEST_COVERAGE](docs/architecture/CORE_TEST_COVERAGE.md) — الاختبارات والفجوات.
- [docs/ui](docs/ui/) — العقود العملية للواجهة، وليست بديلاً عن السياسة المعمارية أو المصدر.
- [ADR-0001](docs/architecture/ADR/0001-core-boundaries-and-documentation-authority.md) — مرجع السلطة: المعمارية في ARCHITECTURE_RULES؛ خريطة Core للاكتشاف فقط.
- [تصميم/مواصفات](docs/design/README.md) — قرارات الأعمال والواجهة الخاصة بكل شاشة.
