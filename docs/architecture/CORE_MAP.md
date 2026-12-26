# خريطة Core — مرجع إعادة الاستخدام

> **المسار:** `lib/app/core/`.
> هذه خريطة توجيه وليست بديلاً عن قراءة التنفيذ. الكود هو المرجع؛ عند أي اختلاف بين الخريطة والكود يُعتمد الكود ثم تُصحَّح الخريطة.
> القيم المتغيرة (Breakpoints، المهلات، عدد المحاولات، أسماء الإعدادات) لا تُنسخ هنا: افتح الملف المسؤول عنها.

## الغرض

يحتوي Core على البنية التحتية المشتركة، وأنظمة العرض والتصميم، والأدوات العامة التي تعتمد عليها الميزات. قبل إنشاء أي Helper أو Service أو Widget أو Theme أو Responsive logic جديد، ابحث هنا أولاً. قرار إضافة شيء إلى Core تحكمه `ARCHITECTURE_RULES.md`.

## 1. خريطة المجلدات

جميع مسارات «نقطة البداية» في الجدول أدناه نسبية إلى `lib/app/core/` ما لم يُذكر خلاف ذلك.

| المجلد | المسؤولية | نقطة البداية |
|---|---|---|
| `access/` | الدور الحالي والصلاحيات وفحص إظهار عناصر الواجهة | `access/cubit/access_cubit.dart` |
| `di/` | تسجيل خدمات Core في GetIt | `di/service_locator.dart` |
| `error/` | الاستثناءات الداخلية، Failure، التحويل والترجمة | `error/mappers/exception_mapper.dart` |
| `foundation/` | أنواع ونتائج مشتركة، إعدادات، Logger، UseCases، التحقق، سياسة ورفع الصور، وعقود Quick Create المستقلة عن الميزات | `foundation/types/api_result.dart` و`foundation/image/` و`foundation/quick_create/` |
| `localization/` | اللغة الحالية، مفاتيح الترجمة، تحميل الترجمات واتجاه النص | `localization/cubit/locale_cubit.dart` |
| `network/` | Dio وواجهته، Interceptors، الاتصال، الإلغاء، عقد Realtime ورفع Storage | `network/api_client_interface.dart` و`network/storage/storage_image_uploader.dart` |
| `platform/` | قدرات المنصة، اختيار الصور والسحب والإفلات والمسح وتنفيذاتها المعزولة | `platform/platform_capabilities.dart` و`platform/file_drop/` و`platform/scan/` |
| `presentation/design_system/responsive/` | القياس والـ Tokens وواجهات Responsive | `presentation/design_system/responsive/extension/ui_extension.dart` |
| `presentation/design_system/theme/` | Light/Dark Theme والألوان والطباعة وThemeCubit | `presentation/design_system/theme/app_theme.dart` |
| `presentation/state_management/` | BaseCubit وEffects وBlocObserver | `presentation/state_management/base_cubit.dart` |
| `presentation/widgets/` | Widgets موحدة مشتركة | `presentation/widgets/app_*`؛ يتضمن `AppScanInput` (`app_scan_input/app_scan_input.dart`) لإدخال قارئ HID/لوحة المفاتيح عبر `ScanService`، و`core_entity_picker_field/core_entity_picker_field.dart` كواجهة Core لاستخدام منتقي الكيانات خارج catalog.
| `routing/` | `RouteItem`، transitions، observer ومساعدات GoRouter (المسارات نفسها في الميزات) | `routing/route_item.dart` |
| `storage/` | عقد التخزين وتطبيقات SharedPreferences وSecure وHive | `storage/storage_service.dart` |

## 2. تفاصيل الأدوات الموجودة

### Access
- `AccessSnapshot` (`access/models/access_snapshot.dart`): لقطة typed مطابقة لعقد `public.get_my_access()`، وتشمل المستخدم والأدوار والصلاحيات والفروع والمستودعات ونقاط البيع. تحليل الحقول المطلوبة صارم؛ `email` و`warehouses[].branch_id` يقبلان `null` لكن يجب وجود المفتاحين وفق مخطط قاعدة البيانات.
- `AccessRemoteDataSource` يستدعي `POST /rest/v1/rpc/get_my_access` عبر `IApiClient` و`AppEndpoint` مع جلسة مصادق عليها؛ لا ينشئ Dio أو Supabase client جديداً.
- `AccessRepository` و`GetMyAccessUseCase` يمرران النتائج عبر `ApiResult.toEither` و`RepositoryExecutor`.
- `Permission` (`access/permission.dart`) supports exact and module-wildcard permissions plus `Permission.anyOf(...)` for a requirement satisfied by any listed permission; existing exact/wildcard semantics are unchanged.
- `AccessCubit` (`access/cubit/access_cubit.dart`): حالات initial/loading/ready/failure، و`load/retry/clear/selectBranch`، و`can/canOperate/canOperateInSelectedBranch/canAny/canAll/require`. `AccessContextX` يوفّر `context.can` و`context.canOperate`. لا صلاحيات أثناء التحميل أو الفشل؛ تغيير الفرع المقبول يعيد تحميل اللقطة.
- `KnownPermissionCodes` يسجل الأكواد المعروفة للتطبيق؛ أي كود غير معروف يُهمل وفق العقد. لا توجد أدوار افتراضية أو `SystemRoles`.
- `PermissionGate` و`AccessContextX` يعتمدان اللقطة الناجحة فقط. `AccessStatusGate` يحجب Shell أثناء التحميل والفشل ويعرض إعادة المحاولة. هذا فحص UX وليس حماية؛ التفويض الحقيقي يفرضه الخادم وRLS.
- سياسة الذاكرة وإعادة التحميل والمسح موثقة في [ADR-0006](ADR/0006-access-snapshot-lifecycle.md). DI للصلاحيات في `access/di/access_di.dart`، ويُستدعى من Composition Root بعد تسجيل الشبكة.

### Platform capabilities
- `PlatformCapabilities` (`platform/platform_capabilities.dart`) exposes platform-independent capabilities selected through conditional imports. `supportsFileDrop` is true on Web/desktop and false on Android/iOS; request send-timeout support remains false on Web and true on `dart:io` platforms.
- `FileDropTarget` (`platform/file_drop/file_drop_target.dart`) wraps `desktop_drop`; this is the only project file allowed to import that package. Its adapter seam allows Widget tests to simulate a drop without a platform plugin.
- `test/core/platform/platform_capabilities_test.dart` covers the VM/native capabilities; `test/core/platform/file_drop/file_drop_target_test.dart` covers the test adapter. The Web stub is selected by conditional import; device/browser behavior still needs manual verification.

### Scan service
- `ScanService` (`platform/scan/scan_service.dart`) is the platform-independent scan port. It is justified by the shared capability named in PLATFORM_STRATEGY P2 and the first actual consumer in CAT-02 under P7; sales/purchase invoices are the planned second consumer. v1 currently supports keyboard-wedge input; `KeyboardOnlyScanService` reports camera unavailable. Features depend on the port and `AppScanInput`, never adapter classes. Camera permission and capture UI belong to a future platform adapter.

### Print pipeline
- `platform/print/print.dart` exposes the template, composer, renderer, encoders and transports. `label/` owns `BarcodeSymbology` and `LabelLimits` (50 copies per record, 500 total).
- `PrintDocumentService.preview` and `print` use the same renderer. The UI can request PNG-only preview to avoid retaining RGBA copies. System printing uses PDF. Serial uses calibrated ESC/POS raster and the shared raster packer. Web Serial requires the build flag and platform support.
- `PrintTabCubit` owns the current selection, local content options, source-row mapping and debounced preview. The tab reads allowed lists from the existing pricing state. Saved product variants can fall back to the preview slice when pricing is unavailable.
- The user menu and print panel link to `/settings/printing`. `PrinterSettingsStore` keeps settings on the device. A test job uses temporary values without writing them.
- `template/` provides immutable JSON-schema-versioned `PrintTemplate` models and strict `PrintTemplateCodec` validation; bounds live in `PrintTemplateLimits`. `fields/` exposes typed field definitions/values and a registry without feature-specific product fields; money values use `Money` and `AmountFormatter.
- `compose/PrintComposer` builds an immutable per-print `ComposedDocument`, reports typed omissions/invalid values, applies temporary visibility overrides, and reuses `LabelLimits` for copy/total bounds.
- `storage/` provides built-in 50×30 label, 70×50 price-tag and A4 sheets (2×7 default, 3×8 alternate), `LocalPrintTemplateCache` over `StorageService`, and `CompositePrintTemplateRepository` with remote → cache → built-in precedence. `PrintTemplateRemoteSource` is implemented in features/print_templates. Built-in IDs are protected from remote/cache replacement.
- `storage/PrintStorageImageAssetResolver` performs read-only GETs from the public `print-assets` bucket, rejects unsafe paths/oversized payloads, coalesces in-flight reads, and keeps a bounded in-memory byte cache. It exposes no upload/delete/cleanup API; the renderer uses it when Core network DI is available.
- `PrinterRole` separates label, receipt and document settings. `PrinterSettingsStore` persists role settings locally and tolerates missing/unknown JSON keys while type-checking present values. `PrinterProfileResolver.resolveForRole` honors saved port/baud/name settings without comparing them to build-time values; unset roles use the system dialog, with the build-time serial fallback limited to receipts.
- Feature consumers import the public `print.dart` barrel; `test/architecture/print_boundaries_test.dart` blocks direct feature imports from `template/`, `storage/`, `render/` and `transport/`. P1 coverage is listed in `docs/architecture/CORE_TEST_COVERAGE.md` and the implementation report.

### Dependency Injection
- `sl` هو `GetIt.instance` (`di/service_locator.dart`).
- `initCoreDI()` يسجل خدمات Core فقط (Storage وNetwork وTheme وLocale وAccess). `GoogleSignIn` ليس فيها: يُسجَّل في `initAuthDI()` (`features/auth/di/auth_di.dart`) بقيمة `AppConfig.googleClientId`.
- `lib/app/app_di.dart` هو منسق التهيئة (Composition Root): يستدعي Core ثم DI كل Feature بالترتيب الموثق فيه. لا تضف نقطة Service Locator ثانية.
- DI الخاص بكل Feature داخل `features/<feature>/di/`. افحص عمر كل Cubit/Service وطريقة تسجيله قبل اختيار Singleton أو Factory.

### Error handling
- `AppException` و`ApiException`: تمثيل أخطاء طبقة البيانات والشبكة.
- `Failure` (`error/failures/failure.dart`): عقد الخطأ الذي يصل إلى Domain/Presentation، ويحمل `messageKey` من نوع `AppKey` و`statusCode` اختيارياً.
- `ExceptionMapper.map` (`error/mappers/exception_mapper.dart`): يحوّل `AppException` إلى `Failure`. مستخدم في Repositories (مثل `AuthRepositoryImpl`).
- `ServerErrorMapper.map`: يحوّل رسائل الخادم أو Status Code إلى `AppKey`.
- `FailureTranslator.translate(Failure)` (`error/translators/failure_translator.dart`): أداة مستقلة عن `ExceptionMapper`؛ تحوّل `Failure` إلى نص مترجم **مرة واحدة** (`failure.messageKey.tran`). لا يستهلكها كود فعّال حالياً: `AuthFlowCubit`/`SessionCubit` يمرران `failure.messageKey` (AppKey) إلى `FlashMessages` وتتم الترجمة وقت العرض. استخدمها فقط حيث يلزم `String` جاهز. الترتيب: `ExceptionMapper` (Exception → Failure) ثم الترجمة عند العرض. لا تترجم داخل Repository.

### Foundation
- `ApiResult<T>`: نتيجة طبقة البيانات (`ApiSuccess` و`ApiFailure`) مع `toEither()` و`toEitherAsync()`.
- `PaginatedResult` و`PaginatedParser`: نتائج وتحليل الصفحات.
- `SortCriteria<F>` و`SortCriterion<F>` (`foundation/types/sort_criteria.dart`): قائمة فرز غير قابلة للتعديل ومرتبة، بحقل فريد واتجاه مستقل لكل معيار؛ توفر الإضافة والحذف وتغيير الحقل والاتجاه والتحريك والترقية من رأس الجدول.
- `EnvConfig` (`foundation/config/env_config.dart`): يقرأ متغيرات البيئة عبر `String.fromEnvironment` (ثوابت وقت البناء) ويتحقق منها (`validate` للاختبارات). يتوقع `--dart-define-from-file`؛ المثال في `config/dart_defines.example.json`. يُستهلك من `AppConfig` فقط. لا تضع أسرار الخادم أو service_role في التطبيق.
- `AppConfig` (`foundation/config/app_config.dart`): **المدخل الوحيد لإعدادات التطبيق**، وكل قيمه ثابتة بعد التهيئة. يمرر قيم البيئة (`baseUrl` و`supabaseAnonKey` و`googleClientId` و`ensureConfigured()`) ويحمل الثوابت العامة (مهلات، إعادة المحاولة، لغات، حجم الصفحة (`defaultPageSize` = 25 و`pageSizeOptions` = 10/25/50/100 و`resolvePageSize`)، صيغ تواريخ…). الميزات لا تستورد `EnvConfig`. `appName` قيمة مؤقتة بانتظار الاسم الرسمي. افحصه قبل إضافة ثوابت ولا تنسخ قيمه إلى التوثيق.
- `Logger`: سجل موحد؛ لا تسجل Tokens أو كلمات مرور أو بيانات مالية حساسة.
- `UseCase` و`UseCaseNoParams`: عقود Use Cases.
- `AppValidator` و`ValidationRule` (`lib/app/core/foundation/validation/app_validator.dart`): نظام التحقق من مدخلات النماذج، ورسائله `AppKey`. التوقيع `AppValidator.validate(value, rules, {params, customKeys})` يعيد نصاً مترجماً أو `null`. نوع قيم `params` هو `dynamic`؛ و`ValidationRule.async` و`AsyncValidator` محجوزان ولا يوجد مسار async في `validate()`.
- `Slug` (`foundation/validation/slug.dart`): أداة Dart خالصة مشتركة لتوليد والتحقق من slug. `Slug.from(value)` يحوّل النص إلى مجموعات ASCII صغيرة وأرقام مفصولة بشرطة؛ لا يجري transliteration، لذلك الاسم العربي يحتاج slug يدوياً. `Slug.pattern` هو النمط المرجعي المستخدم في الماركات والتصنيفات. لا يعني ذلك وجود CHECK مماثل في قاعدة البيانات.
- `AppPathImage` و`AppPathImages` (`lib/app/core/foundation/constants/image_constants.dart`): ثوابت مسارات الصور والأصول. يجمع `AppPathImage.path` مسار الأصل مع الاسم، ويحدد `isRtl` ما إذا كان الأصل مرتبطاً باتجاه النص.
- `ImagePolicy` و`ImageUpload` و`ImageValidation` (`foundation/image/`): سياسة حد الحجم وMIME، وحمولة bytes/name/MIME، والتحقق من الفراغ والحجم والنوع وتوقيع JPEG/PNG/WebP من أول البايتات. `ImageUploadCubit` يدير اختيار/تحقق/رفع الصورة ويصدر رابطاً عاماً أو `AppKey` للفشل.
- `QuickCreateLauncher` و`QuickCreateKind` (`foundation/quick_create/quick_create_launcher.dart`): عقد مستقل عن Flutter وعن أي Feature لطلب إنشاء سريع لقيمة مرجعية وإرجاع المعرّف المنشأ؛ لا يوجد تنفيذ افتراضي مسجل في Core، ويقدّم جذر التطبيق Adapter حسب وجهة الإطلاق.
- `Money` و`CurrencyMismatchException` (`lib/app/core/foundation/money/money.dart`): نوع المال `Money(amount, currencyId)` فوق `decimal` (قرار-70، [ADR-0005](ADR/0005-money-type-and-amount-formatter.md)). الجمع والطرح والمقارنة بعملة واحدة فقط وإلا `CurrencyMismatchException`؛ `times` و`convert` صريحان؛ ولا تقريب ضمني (`Money.rounded(MoneyRounding)`). `Money.fromRaw` يقرأ قيم PostgREST دون المرور بـ `double` حين تصل نصاً. ممنوع تسجيل قيمه في `Logger`. حالة التحقق: `NOT_RUN`.
- `MoneyRounding` و`MoneyRoundingMethod` (`money_rounding.dart` و`money_rounding_method.dart`): إعدادات تقريب العملة من جدول `currencies` (`decimal_places` و`rounding_increment` و`rounding_method`) تُمرَّر معاملاً ولا تُثبَّت في Flutter. دلالات `rounding_increment` > 0 و`UP`/`DOWN` للسالب تحتاج مطابقة مع `erp.round_currency`. `MoneyDecimalMath` (`money_decimal_math.dart`) أدوات داخلية لا تُستعمل من الميزات.
- `AmountFormatter` و`CurrencyDisplay` و`CurrencyLabelPlacement` (`foundation/money/amount_formatter.dart`، C13): تنسيق المبالغ بدوال خالصة: أرقام غربية، فاصل آلاف وعشري، كسور العملة لا القيمة، علامة `−`، عزل Bidi (`LRI…PDI`) حول الرقم، رمز العملة خارج العزل، بلا اختصار. التقريب في العرض لا يغيّر القيمة المحفوظة. `AppMoneyInput` / `AppMoneyText` (`widgets/app_money/`): controlled currency and amount, optional resolved FX quote/equivalent and source tooltip; formatting via AmountFormatter. Currency selection does not mutate the amount. AppMoneyText supports primary-only, tap tooltip, or both for an owner-resolved secondary value. Callers own calculation, authorization and persistence. Use `AppMoneyInput.amount` when an existing form or document already controls currency. `AppMoneyDisplayBatch` fetches equivalents for a collection once, through an injected loader. Cells use `AppBatchedMoneyText` with the original amount as fallback and can keep it primary for balances. A secondary amount can explicitly be native. `formatFxRate` presents a quote without trailing zeros. `AppFxRateBadge` shows its side. `AppFxRateField` accepts server-resolved sides and manual bounds and reports a typed `FxRateSelection`; its owner manages currency, amounts and persistence.

### Localization
- `LocaleCubit` و`LocaleState`: حالة اللغة (الحالة تحمل `Locale` فقط).
- `AppLanguage`: اللغات المدعومة وتحويل الكود إلى Locale.
- `AppKey` (`localization/translations/app_key.dart`): عقد النص المترجم، يحمل `key` و`ar` و`en`، ويوفر `.tran` للنص الجاهز و`.tr(args:/namedArgs:)` عند وجود متغيرات.
- مفاتيح النصوص معرفة كـ enum مستقل لكل قسم (`CommonKeys` و`FieldKeys` و`ValidationKeys` و`ErrorKeys` و`ServerErrorKeys` و`ErpErrorKeys` و`ThemeKeys` و`NavKeys`) في `localization/keys/`، ومفاتيح الميزات في `features/<feature>/presentation/localization/`. المفتاح مشتق من اسم القيمة؛ لا يوجد `AppKeys` أو قاموس `app_ar.dart`/`app_en.dart`.
- `key_registry.dart` (`lib/app/localization/key_registry.dart`) يجمع `allKeys` خارج Core حتى لا يعتمد Core على Features. يمرر جذر التركيب القائمة إلى `MyDartLoader(allKeys)`.
- `MyDartLoader` (`lib/app/core/localization/translations/asset_loader.dart`): تنفيذ `easy_localization.AssetLoader` يعيد نصوص `AppKey.ar` أو `AppKey.en` من السجل الممرر إليه.
- `DirectionExtension` (`lib/app/core/localization/translations/localization_extension.dart`): امتداد مستقل على `BuildContext` يوفر `isRTL` و`directionalIcon` و`directionalValue` و`transformFlip`. المدخل الموحد الموصى به في هذا الدليل هو `context.ui.dir`؛ أما هذا الامتداد فيبقى تعريفاً منفصلاً غير مستخدم في ملفات الميزات المفحوصة، ولا يُعد بديلاً متوافقاً بالكامل لأن سلوك `transformFlip` يختلف عندما تكون `isRtlChild: false`.
- لا تنشئ قاموس ترجمة موازياً.

### Network
- `IApiClient`: واجهة طلبات GET/POST/PUT/PATCH/DELETE/Upload والـ Pagination. المسارات من نوع `AppEndpoint`.
- `ApiClient`: التنفيذ عبر Dio وتحويل الاستجابة إلى `ApiResult`.
- `DioService`: إنشاء Dio وإضافة Interceptors.
- Interceptors (`network/dio/interceptors/`): Auth وConnectivity وLanguage وLogger وRefreshToken وRetry.
- `AppEndpoint` و`encodePathSegment` (`network/api_end_points.dart`): أداتان فقط. الـ endpoints نفسها في `features/<feature>/data/<feature>_endpoints.dart` (مثل `AuthEndpoints`)؛ المقاطع الديناميكية تمر بـ `encodePathSegment` فتُرمَّز وتُرفض `.` و`..`. `DioService`/`initCoreDI` يستقبلان `refreshEndpoint` من `app_di.dart` لأن Core لا يستورد ميزة.
- `StorageImageUploader` و`StorageTarget` (`network/storage/`): رفع صورة بايتات عبر `IApiClient` الموجود، مع مجلد وbucket يحددهما المستهلك، وإرجاع رابط Storage العام. لا ينشئ Dio جديداً.
- `NetworkInfo` و`NetworkInfoImpl`: معرفة الاتصال. لا يثبت وحده الوصول إلى الخادم.
- `CancellableMixin` و`CancelTokenRegistry`: إلغاء الطلبات المرتبطة بعمر Cubit/Controller.
- لا تنشئ Dio داخل Feature ولا تكرر Interceptors.

#### RetryInterceptor

سياسة Retry وidempotency وتفاصيل المحاولات موضحة في [قواعد المعمارية §6](ARCHITECTURE_RULES.md).

#### Realtime — لا يوجد تنفيذ فعّال
- `RealtimeClient` (`lib/app/core/network/realtime/realtime_client.dart`) **عقد مجرد فقط** (`connect/disconnect/on/off/emit/statusStream/onTableChange/offTable` وenum `RealtimeStatus`)؛ ليس خدمة جاهزة.
- لا يوجد تنفيذ Supabase Realtime فعّال موصول أو مستخدم: لا implementation ملموس للعقد، ولا تسجيل في DI، ولا مستهلك في `lib` أو `test`.
- عند الحاجة إلى Realtime يلزم تنفيذ جديد وتسجيله في DI وإضافة اختباراته؛ لا تفترض أنه متوفر.

### CRUD list and editor
- `CrudFlowsConfig.deactivateMessage` (في `presentation/widgets/crud_list/crud_flows_config.dart`) إضافة اختيارية تعيد رسالة التأكيد الخاصة بكل عنصر على هيئة `{key, args}`. تُستخدم عندما يحتاج إيقاف سجل أبوي إلى ذكر عدد أبنائه النشطين؛ إذا أعادت `null` يبقى نص التأكيد الافتراضي. الإضافة لا تغيّر السلوك الافتراضي للمستهلكين الحاليين.
- `CrudFlowsConfig.deleteDisabledReason` و`deleteDisabledReasonArgs` يقدّمان سبباً مترجماً لكل صف عند تعطيل الحذف، ولهما الأولوية على `deleteDisabledReasonKey` الثابت. مفاتيح الاستخدام المانع والتحقق غير المتاح في `CommonKeys`.
- `CrudDataSection.gridBuilder` اختياري؛ و`AppDataView` لا يدعم عرض grid عندما يكون غائباً. قائمة أوضاع الشريط في `CrudListConfig.viewModes` إعداد مستقل، لذا يجب أن تستبعد الشاشة وضع grid منه عند غياب builder.
- `BulkResultDialog` يعرض أعداد الحذف/التخطي، ويعرض ملخص «لأنها مستخدمة» فقط عندما يكون سبب كل فشل معروفاً كذلك؛ وتبقى تفاصيل الأسباب قابلة للفتح.

### Responsive وDesign System
- `ScreenEngine`: مصدر واحد لتحديد نوع الشاشة والأبعاد وحدود الشاشات (Breakpoints). افتحه لمعرفة القيم الحالية ولا تنسخها.
- `ScaleEngine`: حساب القياس والاستيفاء بين tokens وقياس الخط مع TextScaler.
- `ResponsiveMode`: أنماط القياس (`fixed` و`scaleOnly` و`adaptiveOnly` و`adaptiveScale`).
- Tokens/enums: `AppSpacing` و`AppRadius` و`AppFontSize` و`AppIconSize` و`AppElevation` و`AppBorderWidth` و`AppComponentSize` و`AppAspectRatio` و`AppBaseWidth` و`ResponsiveToken` و`ScreenType` و`AppOrientation`، والجديدة: `AppGrid` (أعمدة/هامش/فاصل لكل فئة جهاز) و`AppDensity` (comfortable/compact لارتفاع الصف والرأس والحقل) و`AppDensityScope` (نطاق كثافة لشجرة فرعية؛ `AppDensityScope.of(context)`، الافتراضي comfortable). تتضمن أحجام المكونات أيضاً قياسات اللوحة الجانبية والمحتوى المضغوط وبديل الصور. تقع في `responsive/engine/app_enums/`.
- `design_system/tokens/` (مستقلة عن Responsive): `AppMotion`/`AppMotionDuration` (مدد ومنحنيات الحركة، وتصير المدة صفراً عند «تقليل الحركة») و`AppLayer` (z-index للطبقات).
- `Rh` (اسم مستعار لـ `ResponsiveHelper` في `responsive_helper.dart`): API ساكنة للقياس واختيار الـ builders.
- `context.ui` من `UIContextExtension`: **المدخل العام الموحد** إلى `padding` و`size` و`text` و`spacing` و`radius` و`icon` و`shadow` و`grid` و`screen` و`theme` و`dir`. تم حذف `ResponsiveContextExtension` (اختصارات `context.spacing()`/`pad()`/...)؛ لا تستخدمها ولا تعد إنشاءها.
- `context.ui.text`: `of(AppTextType)` لنمط نص متجاوب بلون الثيم، و`size` و`style` لأحجام وأنماط خارج الأدوار.
- `AppTextType` و`AppTextTypeX` (`extension/ui_extension/app_text_type.dart`، جزء من `ui_extension.dart`): أدوار النص الموحدة. أُعيد تصديرهما من `widgets/app_text/app_text_enum.dart` و`app_text_extension.dart` للتوافق. تعريفات الأحجام في `AppTextStyles`؛ بعض أنماطها (`inputText` و`link` و`overline` و`appBarTitle`...) ليس لها دور في `AppTextType` لعدم وجود Core Widget يستهلكها.
- `context.ui.theme`: `colors` (ColorScheme فقط) و`semanticColors` (الألوان الدلالية) و`textTheme` و`isDark`/`isLight` و`value`/`valueOrNull`.
- `AppTextStyleResolver` (`extension/ui_extension/app_text_style_resolver.dart`): امتداد على `AppTextStyle` بدالة `resolve(context, {mode, respectTextScaler})` تعيد `TextStyle` متجاوباً عبر `Rh.textStyle`. يستخدمه `AppText`. موضعه هنا لأن الثيم لا يجوز أن يعتمد على محرك Responsive (الثيم يستخدم `AppTextStyle.baseline` فقط). `part of 'ui_extension.dart'`.
- `Gap` (`engine/app_gap.dart`): Widget مسافة يحدد محوره تلقائياً من أقرب `Flex` أب (عمودي افتراضياً)، ويدعم `axis` و`Gap.expand()`. يُنتج بحجم متجاوب عبر `context.ui.spacing.gap(AppSpacing.md)` أو `Rh.gapSpace`.
- `context.ui.grid.widget` يختار بناءً على نوع الجهاز. `context.ui.grid.adaptive` يختار بناءً على المساحة الفعلية للعنصر (`AdaptiveLayout`) لا عرض الشاشة.
- `AdaptiveLayout`: لتخطيطات المحتوى داخل panes أو sidebars.
- مجموعات `part/part of`: `app_enums.dart` و`ui_extension.dart` و`responsive_helper.dart` وملفاتها التابعة. اقرأ المجموعة معاً ولا تفصل أو تنقل ملفاً منها (راجع `ARCHITECTURE_RULES.md`).

### Theme
- `AppTheme.light()` و`AppTheme.dark()`: إنشاء ThemeData دون BuildContext.
- `buildTheme`: تجميع ColorScheme وTextTheme وثيمات مكونات Material (`theme/components/`).
- `light_theme.dart` و`dark_theme.dart`: `ColorScheme` الوضعين (الداكن تصميم مستقل لا قلب آلي). `buildTheme` يستقبل `background` (لون الصفحة) منفصلاً عن `surface` (البطاقات).
- `AppColors` (السلالم الخام green/neutral) و`AppLightColors` و`AppDarkColors` (الأدوار بالأسماء نفسها) و`AppTextStyles` (الأنماط النصية بما فيها أدوار المبالغ `amount*` و`docCode` و`tableHeader` و`codeMono`) و`AppFontFamily`. الأدوار الخام للاستخدام داخل ملفات الثيم فقط، والواجهات تصل للألوان عبر `context.ui.theme`. التفاصيل والقرارات: [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).
- `AppSemanticColors` (`theme/extensions/app_semantic_colors.dart`): `ThemeExtension` حقيقي (`copyWith` و`lerp`) بألوان `success` و`warning` و`info` (مع `onX` و`xContainer`) والمحاسبة (`debit`/`credit` محايدان، `balancePositive`/`balanceNegative`) وخمس حالات مستندات (`StatusColor` = fg/bg) وسلاسل الرسوم (`chart` و`chartColor(i)`) و`onSurfaceMuted` و`outlineStrong` و`focusRing`، ومسجل في الثيمين عبر `buildTheme`. القراءة: `context.ui.theme.semanticColors`. لا لون خطأ دلالي منفصل: استخدم `colors.error`. لا يستورد محرك Responsive.
- `ThemeCubit` و`ThemeState`: اختيار light/dark/system وحفظه عبر `AppSettingsManager`.
- `theme/extensions/theme_mode_extension.dart`: `ThemeModeExtension` على `ThemeMode` (`icon` و`nameKey` وهو `AppKey` من `ThemeKeys`). لا يوجد مستهلك فعّال حالياً. الامتداد القديم على `BuildContext` المسمى `ThemeExtension` (الذي يتعارض مع كلاس Flutter) حُذف؛ استخدم `context.ui.theme`.
- ألوان `ColorScheme` الحالية (وتعارض مسميات مثل `primary`/`primaryLight`/`primaryDark`) لم تُراجع بعد.

### State management
- `BaseCubit<State, Effect>`: Cubit مع `EffectMixin` ويغلق موارد Effects عند `close`.
- `EffectMixin` و`HasEffects`: Stream لأحداث أحادية الاستخدام، مع replay اختياري ومحدود زمنياً (`emitEffect(effect, {replayable})`).
- `BlocEffectListener` (`lib/app/core/presentation/state_management/bloc_effect_listener.dart`): Widget للاستماع إلى `HasEffects.effectStream`، يقبل Cubit اختياري أو يقرأه من `context`. لا يوجد اختبار مباشر مسجل له. **حالة التحقق: `NOT_VERIFIED`** لأي ملاحظة تحليل/سلامة lifecycle؛ يلزم تشغيل `flutter analyze` واختبار Widget مخصص في بيئة Flutter قبل اعتماد حكم نهائي.
- `AppBlocObserver`: مراقبة Bloc/Cubit.

### Shared widgets
- `AppText`: نص مترجم عبر `AppKey` أو `AppText.raw`، ويدعم `rich` و`selectable`.
- `AppSkeleton` (`widgets/app_skeleton/app_skeleton.dart`, C09): هياكل تحميل responsive بأشكال `line` و`block` و`card` و`tableRow`؛ يستعمل `shimmer` الموجودة، يؤخر الظهور 200ms افتراضياً ويوقف الحركة عند تفضيل تقليلها. **قيد المراجعة** حتى استعماله في AUTH-04 وCAT-07.
- `AppEmptyState` (`widgets/app_empty_state/app_empty_state.dart`, C08): حالة فارغة بأيقونة `AppIcon` وعنوان ووصف من `AppKey` وslot اختياري للإجراء؛ يدعم عرضاً مضغوطاً للحاويات المضمّنة. **قيد المراجعة** حتى استعماله في AUTH-04 وCAT-07.
- `AppButton`: زر موحد، بـ `AppKey` أو `AppButton.raw`، مع variants/sizes/loading. التصميم في `AppButtonStyle`.
- `AppDropdownItem`: خيار موحد بـ `AppKey` أو `AppDropdownItem.raw` للقيم الديناميكية القادمة من lookup.
- `AppImageUploadField` (`widgets/app_image_upload/app_image_upload_field.dart`): معاينة `AppLogoThumb` مع اختيار/استبدال/إزالة، `ImagePolicy` وuploader يمررهما المستهلك، ورسائل `InlineBanner`، ودعم drop اختياري، و`onBusyChanged` لربط الرفع بـ `CrudEditorDialog.extraBusy`.
- `AppImageBatchPicker` (`widgets/app_image_upload/app_image_batch_picker.dart`): اختيار عدة صور عبر `MultiImagePickerPort` أو إسقاط عدة ملفات عبر `FileDropTarget`؛ يعيد الملفات المختارة إلى الميزة لتدير قائمة الانتظار والوجهة والرفع عبر عقودها الحالية. لا يرفع الملفات بنفسه.
- `AppIcon` و`AppImage`: عرض الأيقونات والصور؛ `AppImage` يدعم asset/network/bytes-in-memory، وخريطة الرموز الدلالية في `AppIcons`، وتستخدم بدائل الصور ألوان الثيم وأحجامه. اقرأ الـ API قبل إعادة التنفيذ.
- `AppNavigationBar` و`AppNavigationRail` و`AppSidebar` و`AppDoubleSidebar` وأنماطها: عناصر التنقل حسب حجم الشاشة.
- `MessageViewWidgets` و`MessageType` (`widgets/app_message/message_view_widgets.dart`): نظام الرسائل الموحد (SnackBar/Dialog/Loading). يقبل `messageKey` (AppKey، المفضل) أو `message` (String للتوافق)، ويبني على `AppText`/`AppButton`، وألوانه من `colors.error` و`semanticColors`. أنواع الرسالة: error وsuccess وwarning وinfo وloading. لا يوجد استهلاك فعّال حالياً (شاشات auth التي ستستخدمه معلّقة). `hideMessage` يُخفي أعلى نافذة رسالة فقط (يتعرف عليها باسم المسار على الـ root navigator) ولا يغلق صفحة، ولا أثر له إن لم توجد رسالة. `failureBanner(Failure)` يبني `InlineBanner` للخطأ: عنوان «يرجى مراجعة البيانات» لـ `ValidationFailure`، و«تعذّر إكمال العملية» لأعطال الشبكة والخادم والتخزين وغير المتوقع، وبلا عنوان للجلسة والصلاحية وغير الموجود؛ والنص دائماً `failure.messageKey` المترجم (لا نص خادم). مسار `message:` النصي لا يُستعمل لنص الخادم.
- `InlineBanner` و`InlineBannerVariant` (`widgets/app_inline_banner/inline_banner.dart`، C38): رسالة داخل الشاشة (success/error/warning/info) بعنوان اختياري وأيقونة وزر إغلاق عند تمرير `onDismiss`. النص `AppKey` فقط (لا `String`). ألوانه `xContainer` للخلفية و`x` للنص والأيقونة والحد من `semanticColors` (والخطأ من `ColorScheme`)، فيعمل في Light وDark دون فرع. منطقة حية (`liveRegion`) باسم نوعها لقارئ الشاشة، والنص قابل للتحديد (`selectable`). يتبع `AppDensityScope`: في الوضع المضغوط على شاشة أكبر من الهاتف تضيق المسافة الرأسية ويضيق زر الإغلاق (عبر `AppIconButton`)، ولا يتغير على الهاتف. نصوصه في `MessageKeys` (قسم `message`).

### Routing
- Core يوفر `RouteItem` (`routing/route_item.dart`) و`RouteTransitions` و`GoRouterRefreshStream` و`MyNavObserver` (`lib/app/core/routing/app_router_observer.dart`): الاسم الفعلي للمراقب؛ لا يوجد `AppRouterObserver`. يسجل أحداث التنقل عبر `debugPrint`، ويُستخدم في `AppRouter`.
- تكوين GoRouter والحراس وسجل المسارات موجودة خارج Core في `lib/app/routing/app_go_router.dart` و`route_guards.dart` و`route_registry.dart` (`allRoutes` يجمع `<Feature>Routes.all`).

### Storage
- `StorageService`: العقد العام read/write/delete/clearAll/containsKey.
- `PrefsStorageService`: SharedPreferences. `SecureStorageService`: التخزين الآمن.
- `TokenManager`: إدارة tokens وإشعار `sessionCleared` عند إزالة الجلسة.
- `AppSettingsManager`: Theme وLanguage وOnboarding.
- `HiveManager` و`HiveStorageService` و`HiveObjectBox` و`CacheManager`: Hive/cache. `HiveManager.init()` تُستدعى من `main.dart`؛ الميزات تفتح صناديقها عبر `HiveManager.openBox` (مثل `auth_di.dart`). لا يُسجَّل Hive في `initCoreDI()` بل في DI الميزة.
- `HiveBoxNames` (`storage/hive/hive_box_names.dart`): أسماء الصناديق (`cache` و`users` و`products`). `HiveBoxTypeId`: معرّفات `typeId` للـ adapters، وحالياً `user` فقط. يُستخدم في `@HiveType(typeId: HiveBoxTypeId.user)` لـ `UserModel`. أي typeId جديد يُعرّف هنا لتجنب التضارب.
- `StorageKey` و`StorageKeys`: مفاتيح التخزين المركزية.
- اتبع سياسة تخزين Tokens في [قواعد المعمارية §6](ARCHITECTURE_RULES.md).

### إضافات Core من CAT-02 (الخطوة 1) — 2026-11-30

- `AppStepper` و`AppStep` (`widgets/app_stepper/`): مؤشر خطوات للمعالجات (مثل إنشاء المنتج بخطوتين). يرسم الخطوات فقط؛ الشاشة وCubit يملكان الخطوة الحالية والتحقق قبل التقدم. الخطوات المكتملة وحدها قابلة للضغط للرجوع عبر `onStepTap`، والقادمة لا تُضغط فلا يمكن تخطي خطوة. `AppStep.hasError` يعلّم خطوة فيها أخطاء بلون الخطأ وأيقونة (الحالة ليست باللون وحده). الاسم الدلالي لقارئ الشاشة: رقم الخطوة وعنوانها وحالتها، من `AppStepperKeys` (القسم `stepper`).
- `AppChipSelect<T>` و`AppChipOption<T>` (`widgets/app_chip_select/`): اختيار بالشرائح للقوائم القصيرة (ألوان، مقاسات، وسوم): مفرد أو متعدد، و`maxSelected`، وبحث محلي اختياري `searchable` عبر `AppTextField` ونصوص `CatalogUiKeys`. المكوّن محكوم من المالك (`selected` و`onChanged`) ولا يحفظ الاختيار بنفسه. الشريحة المختارة تعرض علامة ✓. في الوضع المفرد يمسح النقر على المختارة القيمة، فالشاشة التي تشترط قيمة تتحقق منها. للقوائم الطويلة استخدم `SearchableDropdown`.
- `AppMatrixEditor` و`MatrixController` (`widgets/app_matrix_editor/`): شبكة تقاطع عامة صفوف × أعمدة × طبقات قيم (سعر، كمية، باركود داخلي، باركود مصنع...) لا تعرف لوناً ولا مقاساً: تُوصَّف بـ `MatrixAxisItem` و`MatrixLayer` (النوع money/integer/digits/text، `unique`، `generator` أو `autoOnSave`، `scannable`). المنطق كله في `MatrixController` (بلا واجهة): كتابة مباشرة في الخلايا مع مصدر كل قيمة (يدوي/جماعي/تلقائي)، تطبيق جماعي بنطاق (الكل/صف/عمود/المحدد) وسياسة استبدال (الفارغ فقط/دون اليدوي/الكل) وعمليات (تعيين/زيادة/نسبة/توليد) بحساب عشري دقيق عبر `MoneyDecimalMath` دون `double`، حالات الخلية (فعّالة/معطّلة/مقفلة)، تحقق التفرد والتكرار والتعارض الخارجي، وضع المسح، لصق من جدول، وتراجع/إعادة. الواجهة: عرض طبقة واحدة في كل مرة، رؤوس صفوف ثابتة وتمرير أفقي، وبطاقات لكل صف على الهاتف (`AppMatrixLayout.auto`). تعتمد على `AppTextField` و`AppChipSelect` و`AppDropdownMenu` و`AppCard`، ونصوصها `MatrixKeys`، وتوكناتها `AppComponentSize.matrixCellWidth/matrixHeaderWidth/matrixRowHeight`.
- `AppTabs`: أُضيف `AppTab.dirty` (نقطة واسم دلالي `AppTabsKeys.unsavedChanges`، والحالة تملكها الشاشة) و`selectedIndex` اختياري للتحكم بالتبويب من المسار؛ تغييره لا يستدعي `onChanged`، ونقر المستخدم يستدعيه لتحدّث الشاشة المسار. الاستخدام القديم دون تغيير.
- `AppColorSwatch.split`: عيّنة لون مركّب بشرائح متساوية تبدأ من الأعلى بترتيب القائمة؛ تُترك شريحة القيمة الفارغة أو غير الصالحة فارغة. تتبع القواعد نفسها للعيّنة المفردة (للعرض مخفية عن قارئ الشاشة، وللاختيار تتطلب `semanticLabel`).
- لم يُعدَّل `StorageImageUploader` في هذه الدفعة. لا مستهلك لهذه المكوّنات بعد (يأتي مع شاشات CAT-02).
- حالة التحقق: نجح GitHub Actions CI على commit `bc7150b2733bf7657769fe71df9e8f3141860299`: فحص التنسيق، و`flutter analyze`، وجميع اختبارات Flutter.

## 3. تغطية الاختبارات

تفاصيل ملفات الاختبار الموجودة وما تغطيه والفجوات المعروفة في [تغطية اختبارات Core](CORE_TEST_COVERAGE.md).

## 4. ملاحظات وحدود هذه الخريطة

- تُسجَّل نتائج `dart format` و`flutter analyze` و`flutter test` من تشغيلها الفعلي؛ وجود ملفات الاختبار وحده لا يثبت نجاحها.
- لا تحتفظ الخريطة بملاحظات تاريخية عن تعديل ملفات مولّدة أو حالة بيئة سابقة؛ عند تغيير Freezed/JSON/Hive annotations أعد التوليد بالأداة المعتمدة وتحقق من عدم وجود diff غير متوقع.

- افحص الكود الحالي دائماً؛ قد تتغير الملفات أو APIs.
- لا تعني الإشارة إلى أداة أنها مناسبة لكل استعمال؛ تحقق من حدودها وتوقيعها وطبقتها.
- وجود API في Core لا يعني نقل منطق Feature إليه.
- الفرض الآلي للقواعد المعمارية غير موجود حالياً (راجع `ARCHITECTURE_RULES.md`).

## إضافات الدفعة C (ودجتس core الجديدة)

- `AppIconData` (sealed: material/svg/networkSvg/image/networkImage) و`AppIcons` (المكان الوحيد لتعريف الأيقونات؛ و`NavBarItem.icons` يأخذ `AppIconData`، والمُنشئ القديم بـ `IconData` ما زال يعمل) و`AppIcon(AppIconData, size: AppIconSize)` بحجم responsive. `AppIcon` غير قابل للضغط عمداً.
- `AppButtonVariant.text` (زر نصي) وأيقونة `AppButton.icon` من نوع `AppIconData`.
- `AppIconButton` (`widgets/app_button/app_icon_button.dart`): ضمن نظام الأزرار، `tooltipKey` مطلوب، منطقة لمس >= 48 من التوكنز. أضيفت `AppIcons.gridView` و`AppIcons.tableView` لتبديل عرض الشبكة/الجدول.
- `AppTextField` + `AppTextFieldStyle` (`widgets/app_text_field/`).
- `AppDivider` (نص اختياري) و`AppPageAppBar` (شريط الصفحات العادية؛ أُزيل شريط الرئيسية القديم `AppAppBar` لأنه خاص بعلامة تجارية).
- `AppCard` (`widgets/app_card/app_card.dart`): سطح بحدّ لتجميع المحتوى (بطاقات الأرقام، القوائم)؛ الحشو والزوايا من التوكنز، والحدّ بـ `AppBorderWidth.thin`، وقابل للنقر عند تمرير `onTap`.
- `AppBorderWidth` (`design_system/responsive/engine/app_enums/app_border_width.dart`): توكن سُمك الحدود والخطوط (`thin` و`thick`) يُقرأ بـ `.of(context)`؛ لا سُمك حدّ برقم حرفي.
- `FlashMessages` + `FlashMessageListener` (`widgets/app_message/flash_messages.dart`): رسائل تعيش بعد انتقال الصفحة.
- `RepositoryExecutor` (`foundation/base/repository_executor.dart`): mixin لنمط try/catch + `ExceptionMapper`.
- `HiveStorageService` و`CacheManager` تُسجَّلان في core DI.

## تحديث 2026-11-18 — قشرة التطبيق وقوالب الصفحات

- AppShell في lib/app/shell/app_shell.dart يبقى مالك التنقل المفلتر عبر AccessCubit وAccessStatusGate. أضيفت له واجهة شريط علوي اختيارية تدعم الفرع الحالي عبر ScopeSelector، فتات الخبز، قائمة المستخدم، وشارة جلسة كاشير تُمررها الميزة المالكة.
- AppShellTopBar في presentation/widgets/app_shell يعرض الفرع وشارة القراءة فقط عند can_operate=false، ويعرض جرس إشعارات معطلاً بلا فتح في v1.
- `AppRowActions` / `AppRowAction` (`widgets/app_row_actions/app_row_actions.dart`): إجراءات السجل كأزرار أيقونات فقط (`primary` سطرية بحد أقصى 2، و`overflow` في قائمة «المزيد»). ممنوع أزرار نصية للتعديل/الحذف في الجداول. أيقوناتها `AppIcons.edit/delete/block/restore`.
- `ImagePickerPort` (`core/platform/image_picker/`): اختيار صورة واحدة مستقلاً عن المنصة (`PickedImage`)؛ التنفيذ `FilePickerImagePicker` الملف الوحيد الذي يستورد `file_picker`، ويستخدم `FileType.image` للمعرض/منتقي الصور.
- `FileDropTarget` (`core/platform/file_drop/`): يمرر الملفات المسقطة كـ `PickedImage`؛ لا يُعرض على الهاتف حسب `PlatformCapabilities.supportsFileDrop`. استيراد `desktop_drop` محصور في ملف التنفيذ هذا.
- AppMenu في presentation/widgets/app_menu قائمة عامة مبنية على AppKey، وأيقونة اختيارية وعناصر قابلة للتعطيل. نصوص عناصر PopupMenu مرنة بسطر واحد وellipsis عند ضيق عرض القائمة حتى لا تتجاوز حدودها.
- AppBreadcrumb وAppPageHeader مكوّنان عامان مستقلان. يقبل AppShell breadcrumbBuilder اختيارياً لتوليد المسار من GoRouterState؛ تبقى قائمة breadcrumbs الثابتة متاحة للتوافق.
- FormPageTemplate (T3) وDashboardTemplate (T5) في presentation/widgets/app_page_template؛ القوالب لا تقرأ الصلاحيات. الاستخدام في شاشات AUTH الطيّارة لم يُدمج بعد، لذلك لا تعد القوالب منجزة وفق R12.
- شارة جلسة الكاشير حالياً slot من AppKey وليست اتصالاً بمصدر جلسة POS. لا توجد في AccessSnapshot حالة جلسة مفتوحة؛ مصدرها يجب أن يأتي من ميزة POS عند بنائها.

## متابعة تنفيذ C46/C48 — 2026-11-19

- رُبط AppMenu بقائمة المستخدم داخل AppShell، وتحتوي على الانتقال إلى الملف الشخصي وتسجيل الخروج.
- أضيفت قائمة «المزيد» للجوال عندما تتجاوز الوجهات خمساً؛ تعرض الوجهات الإضافية في BottomSheet.
- أضيفت حالات Empty افتراضية إلى FormPageTemplate وDashboardTemplate باستخدام AppEmptyState، مع إمكانية تمرير حالة فارغة مخصصة.
- على Windows فقط، يتيح AppSidebar الطي إلى شريط أيقونات ويحفظ التفضيل عبر AppSettingsManager؛ الويب يبقي Sidebar الموسع. يُقرأ دعم الطي من PlatformCapabilities عبر تنفيذ شرطي داخل core/platform، لا من Widget.
- زر الرجوع الذي كان يضيفه AppShell أُزيل؛ الرجوع مسؤولية الصفحة/المسار، وتُترك معالجة PopScope للصفحة المالكة.
- `UnsavedChangesGuard` يُحقن في AppShell؛ يسجل FormPageTemplate حالة dirty لكل فرع، ويُستشار قبل التنقل من BottomBar وRail وSidebar وورقة المزيد، وعند تغيير الفرع المؤسسي أو إجراء قائمة مستخدم معلّم بالحارس. يمنع طلب تنقل ثانياً أثناء الحوار.

## قوالب الصفحات والقشرة — عقود الاستخدام

- `AppPageHeader`: عند ضيق العرض يُكدَّس الإجراء الأساسي تحت العنوان. شريط الإجراء السفلي ليس مسؤولية الرأس؛ يتولاه قالب الصفحة.
- `FormPageTemplate` (T3) و`DashboardTemplate` (T5) يستعملان `AppPageState` الموحد لحالات المحتوى والتحميل والفراغ والخطأ. عند غياب `errorKey` يظهر `TemplateKeys.defaultError`.
- جسم T3 العادي يلتف في تمرير رأسي؛ إذا مررت الشاشة `ScrollView` مثل `ListView` فيُستخدم كما هو لتجنب تمرير متداخل. زر الحفظ السفلي هو إجراء T3 الأساسي، ويعطله `saving` ويعرض التحميل.

## تحديث القشرة والشارات — 2026-11-19

- حارس AppShell: تبديل الفرع غير النشط لا يفتح حواراً ويحافظ على حالة FormPageTemplate داخل indexedStack؛ إعادة اختيار التبويب النشط تستدعي الحارس. تسجيل الخروج وتغيير فرع المؤسسة محروسان.
- beforeDestinationChange == false يرفض التنقل نهائياً بلا حوار. في تغيير فرع المؤسسة يُستدعى beforeBranchChange للمالك أولاً ثم الحارس. confirmBranch لا يتلف النموذج؛ discardBranch لا يعمل إلا بعد نجاح الانتقال الفعلي.
- أزيل زر الرجوع الذي كان يمرر context.pop() من AppShell؛ الصفحة/المسار يملك زر الرجوع حتى لا يتجاوز PopScope.
- C02: AppBadge وDocStatusBadge في core/presentation/widgets/app_badge/ (L1). DocStatusBadge يستعمل AppBadge؛ ScopeSelector (C12) يستعمل AppBadge لشارة «عرض فقط»، وAppShell (C46) يصل إليه عبر ScopeSelector.
- AppBadge variants: AppBadgeTone (neutral/success/warning/info/error) وAppBadgeSize (small/medium)، ويحل AppBadgeStyle الألوان والحجم والمسافات من semantic colors وtokens.
- اختبارات AppBadge وDocStatusBadge وحارس التنقل أُضيفت؛ تشغيل indexedStack واختبارات الحارس لم يُتحقق منهما بعد لأن CI توقف عند فحص format. لا يُدّعى اختبار ويب بصري أو جوال أو Windows.

## توثيق C02 وC46 — 2026-11-19

- AppBadge وDocStatusBadge مكوّنا L1 في `core/presentation/widgets/app_badge/`. AppBadge يدعم neutral/success/warning/info/error وsmall/medium وأيقونة اختيارية مع AppKey إلزامي؛ DocStatusBadge يجهّز حالات المستند والسداد والحالة غير المعروفة المحايدة.
- الاستخدام الحالي: C12 ScopeSelector يعرض شارة view-only عبر AppBadge؛ C46 يصل إليه عبر C12. CAT-07 لم يُبنَ بعد.
- سلوك C46: إعادة اختيار الفرع النشط تستدعي الحارس ثم تعيد initial location؛ الفرع غير النشط لا يستدعي الحارس ويحافظ على indexedStack. رفض المالك نهائي، وbeforeBranchChange للمالك يسبق الحارس. لا زر رجوع في Shell، ولا discard إلا بعد الانتقال الفعلي.


## Catalog list UI — 2026-11-19

- `core/presentation/widgets/app_searchable_dropdown/`: `SearchableDropdown<T>` (L2) يوفّر اختياراً مفرداً عاماً، بحثاً محلياً أو callback remote debounce، subtitle/add-new slots، حالات loading/error/empty/disabled/readOnly، وواجهة desktop keyboard/mobile BottomSheet. تحديث options يحدّث أيضاً النتائج المفتوحة على desktop مع الحفاظ على نص البحث والتركيز ودون إعادة تركيب RawAutocomplete.
- `core/presentation/widgets/app_filter_bar/`: `FilterBar` (L3) يعرض البحث عبر AppTextField والمرشحات النشطة كـ AppBadge قابل للإزالة مع namedArgs للترجمة، ويدعم مسح الكل؛ محرر الفلاتر يحقن من الشاشة عبر slot. لا يملك استعلامات.
- `core/presentation/widgets/app_data_table/`: `AppDataTable<T>` (L3) ثلاث تمثيلات حسب عرض الحاوية: cards أقل من 600، compact 600–1199، full من 1200؛ الفرز والترقيم callbacks للمالك/server، مع قائمة فرز BottomSheet للهاتف، selection وrow actions وsummary slots. حجم الصفحة من `AppConfig.pageSizeOptions`.
- `ListPageTemplate` أضيف إلى `app_page_template/app_page_templates.dart` (L4) ويجمع `AppPageHeader`, `FilterBar`, `AppDataTable`, `AppSkeleton`, `AppEmptyState`. في حالة الخطأ يترك عرض البانر وRetry لـ AppDataTable حتى لا يتكرر المصدر.
- `AppPageBody` (`app_page_body/app_page_body.dart`): إطار الصفحة الموحد؛ حشوة متجاوبة، وعرض أقصى مركزي، وتمرير عمودي واحد. `ListPageTemplate` يعتمد عليه، وتنتقل إليه بقية القوالب في مراحل لاحقة من [خريطة الإصلاح](../design/UI_REMEDIATION_ROADMAP.md). المحتوى بارتفاع غير محدود: لا `Expanded` مباشرة داخله.
- `AppDataTable` يدعم ارتفاعاً غير محدود (داخل `AppPageBody`) بلا تغيير في سلوكه عند ارتفاع محدود.
- `AppDataTable.pinFirstColumn` يثبّت هوية الصف عند التمرير الأفقي. `DataTableColumn.pinnedWidth` اختياري لعرض بالبكسل محسوب من Tokens في الجدول المثبّت. يمكن تحديث تحديد الصفوف عبر `selectionListenable` و`readSelectedIds` من دون بناء الصفوف التي لم يتغيّر تحديدها.
- `FilterBar.searchPanel` يعرض أداة إدخال اختيارية أسفل شريط البحث. تستخدمه وحدات البيع لعرض قارئ الباركود.
- لا مكوّن متصل بـ Supabase أو منطق أعمال. لا شاشة CAT-07 أو ADM-01/02 أُنشئت في هذا التحديث.


### استجابة C04/C10/C01/T1 — توضيح 2026-11-19

- C04 يبقي TextEditingController وFocusNode على سطح المكتب ويحدّث خيارات RawAutocomplete دون تعديل controller داخل fieldViewBuilder أو إعادة تركيب المنتقي؛ وعلى الهاتف يستهلك BottomSheet ValueListenable لحالة options/loading/error حتى تظهر نتائج البحث البعيد أثناء بقاء الورقة مفتوحة.
- C10 يقبل `filterControls` كعناصر يمررها مالك الصفحة (ومنها SearchableDropdown C04) أو `filterPanelBuilder`؛ على الهاتف يفتح أياً منهما داخل ورقة سفلية قابلة للتمرير.
- C01 في الهاتف يعرض Load more عبر callback `onLoadMore/hasMore`؛ التابلت/سطح المكتب يعرضان page/pageSize callbacks. صفوف الجدول قابلة للتنقل بلوحة المفاتيح، وEnter ينفذ `onRowActivated` وSpace يبدل التحديد.

- C01 يستخدم AppCard الموجود لبطاقات الهاتف بدلاً من إنشاء Card style موازٍ؛ `cardBuilder` يخصص المحتوى مع بقاء selection/actions slots مستقلة.


### تحديث جودة Catalog UI — 2026-11-19

- AppTextField أضيفت له callbacks وواجهات focusNode/autofocus ليستعمله البحث وRawAutocomplete مع بقاء إدارة التركيز واضحة.
- AppBadge يدعم namedArgs وإجراء إزالة اختياري؛ استعملته FilterBar لشارات الفلاتر النشطة.
- AppDataTable يوفّر فرز الهاتف عبر BottomSheet، ويستخدم مفتاح paginationLabel واحداً مع page/lastPage.
- ListPageTemplate لا يكرر بانر الخطأ أو Retry؛ AppDataTable هو مالك حالة الخطأ في صفحات القوائم.

## Form dialog and table updates — 2026-11-21

- `core/presentation/widgets/app_form_dialog/app_form_dialog.dart`: `AppFormDialog` + `showAppFormDialog<T>` (L3). نافذة على الشاشات الكبيرة وورقة كاملة الارتفاع على الهاتف، دائماً غير قابلة للإغلاق بالـ barrier. `busy` يمنع الإغلاق كلياً (الرجوع وEsc والإلغاء)، و`dirty` يسأل عبر `showConfirmDialog` (warning، `TemplateKeys.unsavedChanges`). على الكبيرة ترتفع النافذة بقدر المحتوى وتتمرر عند الطول. الإغلاق البرمجي بـ `Navigator.pop(true)` يتجاوز الحارس عمداً. اختبار الارتفاع يقيس `AppFormDialog` لا `Dialog` (الأخير غلاف يملأ الشاشة).
- `AppDataTable`: معامل `refreshing` يعرض شريط تقدم رفيعاً دون إخفاء الصفوف. عمود `rowActionsBuilder` صار بعرض ثابت `AppComponentSize.hitArea × 4` في الترويسة والصف بدل حصة `flex` نسبية (كانت تفيض 10px عند 1280).
- القوالب (`ListPageTemplate` و`FormPageTemplate` و`DashboardTemplate`): مواضع الأبناء ثابتة؛ لا `if` يضيف/يحذف ابناً قبل ابن يحمل State (يضيع نص البحث/الحقل). تغطيها `page_template_child_identity_test.dart` و`list_page_template_test.dart`.

## إضافات Core من ميزة الألوان (CAT-07)

- `core/foundation/validation/hex_color.dart`: `HexColor` (`isValid`، `toArgb`، `normalize`) نقي بلا Flutter، يطابق قيد `colors_hex_code_check` (`#RRGGBB` أو `#RRGGBBAA`).
- `widgets/app_color_swatch/`: `AppColorSwatch` (C26) عيّنة لون دائرية بإطار `scheme.outline`. للعرض فقط تكون مخفية عن قارئات الشاشة (الاسم بجانبها)؛ مع `onTap` تصبح زراً يتطلب `semanticLabel`، و`selected` يرسم حلقة أسمك بلون primary (الحالة ليست باللون وحده).
- `AppTextField`: معاملات جديدة اختيارية `inputFormatters`، `textDirection` (لقيم LTR دائماً كالرموز وHEX)، `textCapitalization`.
- `core/network/postgrest_helpers.dart`: `PostgrestValue.escapeFilter` / `nullableTrim` / `single` لمصادر البيانات المشتركة. Brands ما زال يملك نسخه المحلية ويمكن نقله لاحقاً.


## AppColorPicker وColorNameResolver وAppIconTone

- AppColorPicker: `presentation/widgets/app_color_picker/` (تحديد HSV/SV، Hue، تحرير HEX، Presets صالحة فقط، swatch، copy؛ `onInputChanged` يبلغ عن الإدخال الخام حتى غير المكتمل، و`onChanged` يبلغ القيمة الصالحة؛ مزامنة القيمة الخارجية؛ تعديل RGB اليدوي واختيار preset يحافظان على alpha الحالي؛ إدخال RGBA صريح يستبدل alpha، وتعديل HSV يحافظ عليه).
- ColorNameResolver: `foundation/color/` (مطابقة CIELAB/ΔE76 محلية، اقتراح اسم لون فقط؛ القيم المرجعية تشمل forestGreen `#228B22` وorange `#F57C21` وturquoise `#05AD9D`).
- AppIconTone: `presentation/widgets/app_icon/` (لون دلالي عبر ColorScheme وAppSemanticColors؛ لا نظام ألوان مستقل).
- SearchableDropdown: `presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart`؛ `SearchableDropdownMode.autocomplete` هو الافتراضي ويحافظ على RawAutocomplete والبحث البعيد، و`SearchableDropdownMode.panel` نمط trigger يفتح لوحة بحث مستقلة على desktop وحقل بحث داخل BottomSheet على الهاتف. يبدأ البحث فارغاً، وتظهر «الكل» أولاً بالترجمة الافتراضية ويمكن تخصيصها عبر `allOptionLabel`، وتظهر ✓ للقيمة المختارة، وتغلق اللوحة عند الاختيار. يدعم أسهم/Enter/Esc وSemantics وحالة لا نتائج.

## ملحق: نظام عرض البيانات والـ SaaS UI (توحيد الواجهات)

- `widgets/app_data_view/`: `AppDataView` (جدول/بطاقات/شبكة، حالات، ترقيم، تحديد)، `ViewModeSwitcher`، `ViewModeCubit`، `AppPaginationBar`، `AppRecordCard`، `AppDataGrid`. الجدول وحده في `app_data_table/`. `DataRowExpansion<T>` (via `AppDataView.expansion` / `CrudDataSection.expansion`): controlled stable parent IDs, lazy detail builder, independent of selection and paging; the owner supplies the toggle. Without expansion, card/grid retain their original unkeyed behavior.
- `widgets/app_details_panel/app_details_panel.dart`: `AppDetailsPanel` سطح تفاصيل عام داخل قوائم CRUD؛ يمكن وضعه كلوحة جانبية داخل `Row` أو داخل Bottom Sheet/حوار. لا يفرض ارتفاعاً مرناً رأسياً، ويغلق عبر callback مع اختصار Escape.
- يقبل `AppDetailsPanel` خيار `flexibleBody` ضمن مساحة محددة الارتفاع وتذييلاً ثابتاً عبر `footer`. يوفّر `AppFormDialog.embedded` واجهة النموذج داخل مسار صفحة، مع تأكيد إغلاق التغييرات داخل الصفحة.
- `AppDataView.onRowTap` يمرر تفعيل الصف إلى الجدول والبطاقات؛ في الجدول يدعم صف Core Focus/Tab وArrow/Enter. استخدمه لفتح التفاصيل دون خلطه بالتحديد الجماعي.
- `widgets/app_stat_card/`: `AppStatCard`.
- `widgets/app_filter_bar/`: `FilterBar` بخانات `leading/trailing` وفرز وفلاتر ومربع بحث حبة.
- `widgets/app_page_template/`: `ListPageTemplate` ببطاقة واحدة وعقد أخطاء موحّد.
- `theme/extensions/app_saas_colors.dart`: توكنات canvas/الجدول/selected/الحبات؛ `AppSurfaceShape` للأشكال.
- `widgets/app_sidebar/`: `app_double_sidebar.dart` (عمود وحدات + لوحة صفحات بعناوين، للتابلت والمكتب) و`app_sidebar.dart` (شجرة قابلة للطي لدرج الهاتف)، `app_navigation_rail/` سكة قابلة للتوسع، `app_shell/app_shell_top_bar.dart`.


### List page composition
- `ListPageTemplate` is the shared T1 list-page frame. CrudListScreen composes it using `toolbar: ListToolbarConfig`, `stats: ListStatsBar`, and `addAction: ListAddAction`; older slots remain for compatibility (see `docs/ui/list_page_template.md`).
- `ListStatsBar<F>` and `StatItem<F>` compose responsive, wrapping `AppStatCard` tiles.
- `ListAddAction` / `ListAddButton` centralize the permission-gated list create action; the feature supplies the permission, label key, and callback.
- `CrudEmptyState` composes `AppEmptyState` with the empty-vs-no-results distinction and optional create action.
- `core/presentation/widgets/crud_list/crud_list_screen.dart`: `CrudListScreen<T,Q,C,E>` composes the list frame from a typed feature-owned `CrudListConfig`; it owns Cubit/view-mode providers, mutation-effect dispatch, optional permission-gated add/selection/row-actions, toolbar and bulk-selection wiring. `CrudCapabilities.showAddAction=false` and `showRowActions=false` suppress unavailable operations in read-only lists. `CrudCapabilities.showAddAction=false` suppresses both header and empty-state add actions.
- `crud_list_config.dart`: `CrudListConfig`, `CrudCapabilities`, typed slot/data contexts and sort adapters. Feature-specific query fields, translations, filters and callbacks stay outside Core.
- `crud_data_section.dart`: `CrudDataSection<T,Q,C>` maps a `CrudDataContext` into table/cards/grid, shared status column, empty/no-results state and row actions; feature supplies columns, card/grid builders, status policy and optional delete/row-action rules.
- `CrudFlowsConfig.hideDeleteWhenCannotDelete` optionally hides the standard Delete item when `canDelete` rejects a row; default false preserves existing screens.


### Paged CRUD list state
- `core/presentation/state_management/paged_list/` contains `PagedListCubit<T,Q,E>`, `PagedListState<T,Q>`, and the presentation exports for the query/result contracts.
- The query contract lives in `core/foundation/types/` so Domain query models do not import Presentation. `paged_list/paged_result.dart` aliases the existing Foundation `PaginatedResult<T>`; no parallel result model is introduced.
- `PagedListCubit` owns request-version protection, search debounce, paging, refresh/failure retention, deletion page recovery, mutation flashes/effects, and timer cleanup. Its immutable `initialQuery` is retained for presentation controls that must restore the list's original query defaults.
- Feature cubits provide `fetch`, `deleteItem`, optional `beforeDelete`, `deletedMessageKey`, and `buildMutationEffect`. Feature-specific filters and sorting remain in the feature.

### Shared CRUD list behavior — 2026-11-22
- presentation/widgets/app_bulk_action_bar/crud_selection_scope.dart: CrudSelectionScope<T> composes current-page selection through ListSelectionCubit, permission checks through AccessCubit.can(permission), selected-row extraction, BulkActionBar, and selectedIds/onSelectionChanged passed to the feature table. Permission is supplied by the feature; Core contains no feature permission constants.
- CrudBulkActions.statusAndDelete<T> builds activate/deactivate/delete actions and shows BulkResultDialog once when failures exist; shared status icons are restore/block and delete severity is critical.
- presentation/widgets/app_confirm_dialog/crud_confirmations.dart: common delete confirmation and deactivate-confirm/activate-immediately flows, with callbacks supplied by feature Cubits.
- presentation/design_system/responsive/compact_content_breakpoint.dart: one shared breakpoint for FilterBar, AppDataView, AppPaginationBar and BulkActionBar.
- BulkResultDialog is a detailed bulk-failure report, not a replacement for MessageViewWidgets for transient messages.
- presentation/widgets/app_filter_bar/filter_bar_sort.dart and sort_criterion_row.dart: shared sort-value mapping, field selection, disabled duplicate options, direction, and priority movement controls.


## Shared CRUD editor

- presentation/widgets/crud_editor/: CrudEditorDialog<C,S,E> centralizes the common form dialog lifecycle for create/edit/duplicate: BlocBuilder state, effect handling, validation-before-save, success close, localized failure, busy/dirty integration with AppFormDialog.
- CrudEditorFields owns named TextEditingControllers and their dirty comparison/disposal. CrudEditorLabels carries feature AppKeys. CrudEditorScope exposes form/fields/busy/change/failure operations to the feature-owned field builder.
- Feature Cubits, effects, draft construction, field validation, duplicate seeds, and extra work such as logo upload remain feature-owned. extraBusy and extraDirty extend the common guard without moving business behavior into Core.
- AppColorPicker supports compact phone presentation, immediate pointer ownership while dragging the SV/Hue surfaces, responsive preset hit targets, and semantic increase/decrease actions. Its HEX/alpha behavior remains unchanged.


## Date-only picker integration (2026-11-28)
- `foundation/date/date_only.dart`: Date-only parsing/formatting helpers for PostgreSQL `date` values.
- `presentation/widgets/app_date_picker_field/`: shared `AppDatePickerField` component; feature screens should reuse it instead of invoking `showDatePicker` directly.


## CAT-02 step 1 close-out — 2026-11-30

- حالة مكونات Core المطلوبة في خطوة 1 مثبتة في الكود واختباراتها، ولا تُنشأ نسخ منها داخل Feature.
- CI بعد الدمج أخضر: [run 46522406731](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46522406731) على merge commit 6f9305060a837c8677e7af56d3131fd5a723259b. فحوصات PR السابقة تضمنت 1,881 اختبار Flutter ناجحاً وAnalyze ناجحاً.
- لا يوجد مستهلك CAT-02 لهذه المكونات بعد؛ سيأتي الاستهلاك في الخطوات 3–4. لم توسّع StorageImageUploader في هذه الخطوة، وفق النطاق المحدد.
- نجاح CI يثبت حالة الاختبارات على commit المشغّل، ولا يثبت سلوك PostgREST/RLS الحي أو الاختبار البصري اليدوي.
- تحقق P1 الحي الجزئي وتسليم P2 موثقان في [تقرير إغلاق P1 وتسليم P2](../archive/reports/CAT-02_P1_CLOSEOUT_P2_HANDOFF.md). لا تعتبر V1/V10 مغلقتين؛ اختبار POST المصفوفي وRLS عبر JWT حقيقيين ما زالا مطلوبين.


`CrudListConfig.onQueryChanged` is an optional callback invoked by `CrudListScreen` when its typed query changes, enabling deep-link query synchronization without feature-owned parallel list state.


`AppSaasColors.imageSurface` is the always-white image backing token used for transparent product/catalog images in both themes; use it with `ColorScheme.outlineVariant` for a visible frame.


`CrudListConfig.onPageSizeChanged` forwards the shared pagination size selector to the feature Cubit; the default remains unset for screens that do not support changing page size.


### AppCollapsible (CAT-02)
- `presentation/widgets/app_collapsible/app_collapsible.dart`: حاوية Core قابلة للطي، تقبل `header` و`child` وتبدأ مطوية افتراضياً (`initiallyExpanded: false`). تستخدم Tokens للمسافات والأيقونات و`AppDivider`، وتعلن حالة expanded في Semantics.
- اختبارها في `test/core/presentation/widgets/app_collapsible_test.dart`. استخدمها للكتل التي تحتاج طياً؛ لا تستخدم `ExpansionTile` الخام في Features.


## CRUD editor field-level server validation

`CrudEditorDialog.onFailure` forwards the original failed effect to the feature owner while retaining the shared top-level error banner and dialog lifecycle. Features use it to map database errorCode values (for example 23505/23503) onto the corresponding form field. The feature still owns the field mapping and validation text; Core does not know business fields.


## CRUD editor lifecycle extensions

`CrudEditorDialog` supports a feature-owned `onClearAll` callback for non-edit modes (including duplicate), separate from `onReset` which restores original values. It also supports `saveLabelBuilder` for step-based editors and `onFailure` for field-level server validation.

## إضافات إعادة تنظيم وحدات البيع (CAT-02) — 2026-12-14

- `AppSplitButton` (`widgets/app_button/app_split_button.dart`): زر أساسي مع قائمة إجراءات ثانوية (`AppMenuEntry`) مبني فوق `AppButtonStyle` ويدعم `AppSplitButton.raw` وRTL.
- `BulkActionBar.hiddenSelectedCount`: معامل اختياري (افتراضي `0`) يعرض `CatalogUiKeys.selectedCountWithHidden` عند إخفاء بعض العناصر المحددة بسبب الفلاتر.
- `AppMatrixEditor` / `MatrixLayer`: إضافة `readOnly`، `showToolbar`، `showAxisMenus`، و`cellBuilder` الاختيارية (كلها متوافقة مع الاستخدامات الحالية) وتصدير `MatrixStyle`.
- `showAppFormDialog(..., sheetOnTablet: false)`: خيار لفتح النموذج كـ BottomSheet على التابلت والهاتف مع الإبقاء على `Dialog` كافتراضي للتابلت في باقي الشاشات.


## CAT-02 Sales Units consumer integration — 2026-12-14

- `ProductSalesUnitsToolbar` composes `FilterBar` with the shared `SalesUnitsViewController`: search, common/private filters, active-filter chips, common/private sorting, view mode and selection mode remain owned by the feature controller.
- Feature consumers use `AppSplitButton` for the variants, price and barcode tab primary actions; `BulkActionBar.hiddenSelectedCount` reports selected rows hidden by current filters. Bulk-action permissions and impact dialogs remain feature-owned.
- The variants and pricing tables use `AppDataView` selection callbacks with stable variant keys. Barcode cards and the quantity table use the same controller keys so selection survives tab changes.
- The quantity tab uses `AppMatrixEditor` in read-only mode inside `AppCollapsible`; the table/card/grid view remains available. The feature maps preview lookup labels to matrix axes; Core remains unaware of catalog colors, sizes, prices or stock.
- `WorkPanelHost`, `WorkPanelShell`, `WorkPanelController` provide docked, non-overlapping task surfaces, scoped close protection and adaptive sheets; SalesUnits delegates its layout to the host. See [WorkPanel](../ui/work_panel.md).
- `AppSplitButton`, `BulkActionBar`, `AppMatrixEditor`, `AppCollapsible` and `FilterBar` APIs were reused; no Core API or dependency direction was changed in this consumer pass.

### CAT-02 Sales Units filter adapters — 2026-12-14

- `SalesUnitsVariantFilters`, `SalesUnitsPriceFilters`, `SalesUnitsBarcodeFilters` and `SalesUnitsQuantityFilters` are feature-level adapters over the shared `SalesUnitsQuery`; they do not add dependencies from Core into Features.
- `SalesUnitsVariantLabels` maps the existing preview slices into color/size labels for price and quantity filters. It does not cache or duplicate repository data.
- `ProductPricingListPriceCell` formats each list using that list's currency metadata; it is a feature consumer, not a Core pricing abstraction.
- The quantity matrix is read-only; all inventory values are display-only and do not introduce a stock mutation API.
- The feature-level `AppSplitButton` menus navigate or invoke existing feature actions under the relevant permissions. Save timing remains unchanged: variants/barcodes wait for the global save; pricing and cost actions save immediately.


#### Print foundation P1 — إضافات العقود

- platform/print/template/: PrintTemplate وعناصره غير القابلة للتعديل وPrintTemplateCodec ذي schema version والتحقق من الحقول والحدود ورفض HTML-like content. الحدود المكانية/النصية في PrintTemplateLimits.
- platform/print/fields/: تعريفات الحقول العامة وسجلها وقيم typed؛ لا تُسجّل حقول المنتج في Core. قيمة المال تحمل Money وCurrencyDisplay وتُعرض عبر AmountFormatter.
- platform/print/compose/: تركيب خالص للقالب والسجلات وخيارات النسخة، مع أسباب استثناء typed. حدود النسخ والعدد تُقرأ من LabelLimits.
- platform/print/storage/: عقد repository ومصدر بعيد مجرد وكاش محلي فوق StorageService وقوالب مدمجة. القوالب المدمجة محمية من الاستبدال.
- device/: PrinterRole وإعدادات محلية لكل دور عبر PrinterSettingsStore. PrinterProfileResolver.resolveForRole يقرأ الإعدادات المحفوظة ويحافظ على resolve(MediaSpec) القديم. إعدادات serial المخزنة لا تُستخدم لتوجيه منفذ مختلف عن نقطة الاتصال الفعلية الحالية.
- print_di.dart يسجل الكاش والمستودع وإعدادات الطابعة كـ lazy singletons فوق PrefsStorageService؛ تُحل الخدمة بعد اكتمال Core DI. لا يوجد تسجيل لمصدر بعيد في P1.


## P2A — الرسم والنواقل المشتركة

- `template/PrintTemplate` يدعم `PrintSheetLayout` الاختياري، مع بقاء schemaVersion=1، وحد decode بطول 262144 حرفاً ضمن `PrintTemplateLimits`.
- `render/PrintTemplateRenderer` يرسم `ComposedDocument` إلى صفحات RGBA وPNG بمحرك Flutter واحد. يدعم sheet grid، والملصق/بطاقة السعر صفحة لكل سجل، وTextPainter، والنص العربي، وmoney/list، والباركود بموديول صحيح النقاط. يسقط النص الأقل أولوية أولاً ويمنع الإرسال عند الفيض المتبقي أو مشاكل الباركود.
- `encoding/pdf/PdfPrintDocumentEncoder` يحفظ PNG واحدة لكل صفحة على مقاس PDF دقيق بالملليمتر. `encoding/escpos/EscPosImageEncoder` يستخدم `EscPosRasterPacker` نفسه مع عرض الطابعة والقص وإزاحات المعايرة.
- `transport/system_print_transport.dart` يعزل حوار `printing` والطباعة المباشرة المشروطة بـ `Printing.info().directPrint`. `SerialPrintTransport.sendConfigured` يأخذ المنفذ والسرعة لكل مهمة، و`listPorts()` يقرأ `SerialPort.availablePorts` على IO؛ WebSerial يظل بطلب إذن المتصفح.
- `application/PrintDocumentService` يوفر المعاينة والطباعة ونتائج Outcome مختومة، ويمنع الإرسال عند المشاكل المانعة. تم تسجيله في `print_di.dart` وتصديره من `print.dart`.
- القالب الافتراضي للورقة عند غياب افتراضي بعيد هو A4 بعمودين وسبعة صفوف. يبقى builtin.sheet.a4 للشبكة 3×8. تربط الواجهة مشاكل الرسم بالسجل عبر sourceRecordIndex وتقتصر خيارات الأسعار على القوائم التي يعرضها كيوبت التسعير. الدالة البعيدة لا تطبّق get_allowed_price_lists.
- اختبارات P2A موجودة في `test/core/platform/print/`; لا تُعتبر ناجحة حتى يؤكد GitHub Actions.

### Print composition — P2B
- `PrintFieldDefinition.required` افتراضه `false`؛ الحقل الاختياري المفقود لا ينتج مشكلة. الحقول المطلوبة (ومنها barcode وprice في سجل المنتج) تصدر أسباب المشكلة typed.
- `PrintMoneyValue (optional FX rate time for approximate output).approximate` يعرض بادئة `≈ ` للقيم المحوّلة مع الإبقاء على `Money` و`AmountFormatter`.
- `PrintRecord.copies` يكرر نسخ السجل متتالية؛ يضربه المُركّب في `PrintCompositionOptions.copies` ويتحقق من `LabelLimits.maxCopies` و`LabelLimits.maxTotal` قبل إنتاج النتائج. فهارس المشاكل تشير إلى سجل الإدخال الأصلي.


### Print P2B — managed templates and product records
- `PrintTemplateRemoteSource` is the P1 read contract; `ManagedPrintTemplateRemoteSource` adds row metadata and save outcomes. `CompositePrintTemplateRepository.getAllStored` exposes stale/remote-failed state and supports `includeInactive`. Built-in IDs are protected; `saveBuiltInCopy` rewrites only the template JSON ID and creates with a null database row ID.
- `LocalPrintTemplateCache` stores `StoredPrintTemplate` envelopes with microsecond `updatedAt`, database ID, default and active flags; P1 string entries remain readable.
- `features/print_templates/data` uses the shared `IApiClient`: PostgREST read of `print_templates` and RPC-only writes through `save_print_template`. No direct table writes.
- `features/catalog/products/details/print` calls `get_product_print_data` in batches of at most 500 variant IDs. Selection caps price lists at 5 and currencies at 4; the loader removes price selection unless access grants `catalog.manage` or `pricing.manage`. Product field IDs are centralized in `ProductPrintFields.registry`; no cost field exists.
- Product records carry missing/inactive variant IDs and per-variant price status. Monetary values use `Money` and `AmountFormatter`; converted values retain the `approximate` flag and display `≈`.


## Picker consolidation — 2026-12-18

- `CoreEntityPickerField<T>` هو façade Core فوق `AppEntityPicker<T>`؛ لا ينشئ نظام اختيار ثانياً.
- يدعم single/multi، options/selected، callbacks، local/remote search، filters/sorts، quick add، loading/error/retry وpagination عبر معاملات اختيارية.
- لا توجد توسعة جديدة في توقيعه ضمن هذا التغيير؛ المستهلكون الحاليون للعملات لم تتغير إعداداتهم.
- `AppEntityPickerAdapter` أزيل بعد نقل مستهلك التسعير إلى الواجهة المباشرة.
- `AppLookupPicker` وواجهات lookup القديمة المحددة أزيلت؛ `SearchableDropdown` و`LookupPickerField` و`LookupSinglePickerField` و`LocalLookupPickerField` باقية.


## V2 Intake B — Core presentation components

- `presentation/widgets/status_stepper/status_stepper.dart`: `StatusStepper` / `StatusStep` يكيّف حالات المستند التي يملكها Feature إلى `AppStepper`؛ لا يغيّر حالة المستند ولا يملك انتقالاتها.
- `presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart`: `StickySummaryBar` / `StickySummaryItem` ملخص يوضع في footer أو pinned sliver؛ القيم وحساب المطابقة في Feature.
- `presentation/widgets/balance_strip/balance_strip.dart`: `BalanceStrip` لعرض الرصيد قبل/بعد؛ القيم واتجاه التغير يحددهما Feature.
- `presentation/widgets/allocation_table/allocation_table.dart`: `AllocationTable` يرتب الصفوف بالأقدم أولاً مع ID لكسر التعادل؛ محرر المبلغ والحسابات في Feature.
- `presentation/widgets/variant_matrix_entry/variant_matrix_entry.dart`: مدخل رقيق إلى `AppMatrixEditor`؛ bulk fill all/row/column/cell والتنقل بلوحة المفاتيح من المحرر المشترك، وربط اللون/المقاس يبقى في Feature.

- VariantMatrixEntry: الخلايا غير المتاحة للمتغيرات لا يمكن إعادة تفعيلها من الواجهة (allowEnableDisabledCells=false)، مع اختبار عقد المكوّن المشترك.


### Module overview template
- `presentation/widgets/app_module_overview/app_module_overview_template.dart`: `AppModuleOverviewTemplate` owns the shared landing-page frame, localized search, grouped sections and responsive card layout. `AppModuleOverviewEntry` carries a feature-owned route callback and localized identity; optional `cardBuilder` is reserved for real feature-specific presentation such as catalog statistics.
- `AppModuleOverviewCard` is the standard tappable navigation card. It uses `AppCard`, theme colors, responsive size/spacing tokens and `AppText`; no feature-specific data or navigation is embedded in Core.
- Consumers: Catalog, Finance, Pricing, Parties, Purchasing, Organization and Administration overview pages. Feature routes and permission/data policy remain feature-owned.


### Finance and inventory screen standard

- AppFieldShell aligns the common form fields and AppDateRangeField supplies inclusive date shortcuts.
- ListStatsBar.standard and AppMenuEntryContent supply required list cards and split add descriptions via CrudListConfig.
- showTransactionDialog and EntityEditorSecondaryAction reuse the shared lifecycle with footerSummary. DetailPageTemplate supports AppDetailHeader, sideSections and AppDetailFields.
- AppBatchedMoneyText.resolved uses saved equivalents instead of a live conversion. EntityPickerSource.initialLocalSortId selects a declared local sort. See the [screen standard](../ui/screen_standard.md).
