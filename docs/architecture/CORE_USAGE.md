# استخدام Core — دليل عملي

> السؤال الذي يجيب عنه هذا الملف: **أريد تنفيذ وظيفة داخل Feature، فأي نظام أستخدم، ومن أي مسار، وكيف؟**
> اقرأ `CORE_MAP.md` لاكتشاف الأداة وموقعها، وافتح الملف المصدر وتحقق من التوقيع قبل نسخ أي مثال. السياسة المعمارية (متى نضيف إلى Core، حدود الطبقات، DI) في `ARCHITECTURE_RULES.md` ولا تتكرر هنا.

## جدول سريع: الوظيفة ← المدخل

| أريد | المدخل المعتمد | الاستيراد |
|---|---|---|
| لوناً من ColorScheme | `context.ui.theme.colors` | `responsive/extension/ui_extension.dart` |
| لوناً دلالياً (نجاح/تحذير/معلومة/مدين/دائن) | `context.ui.theme.semanticColors` | نفسه |
| لوناً حسب الوضع فاتح/داكن | `context.ui.theme.value(dark:, light:)` | نفسه |
| نصاً في الواجهة | `AppText` + `AppTextType` | `widgets/app_text/app_text.dart` |
| `TextStyle` متجاوباً | `context.ui.text.of(AppTextType)` | `ui_extension.dart` |
| مسافة/حشوة/زاوية/أيقونة/حجم | `context.ui.spacing/padding/radius/icon/size` | `ui_extension.dart` |
| تخطيطاً حسب الجهاز أو المساحة | `context.ui.grid.widget/adaptive` | `ui_extension.dart` |
| زراً | `AppButton` | `widgets/app_button/app_button.dart` |
| حالة فارغة | `AppEmptyState` مع `AppKey` و`AppIconData` وslot اختياري لـ `AppButton` | `widgets/app_empty_state/app_empty_state.dart` |
| هيكل تحميل | `AppSkeleton.line/block/card/tableRow` | `widgets/app_skeleton/app_skeleton.dart` |
| رسالة للمستخدم | `MessageViewWidgets.showMessage` | `widgets/app_message/message_view_widgets.dart` |
| نصاً مترجماً | `AppKey` من enum القسم (`CommonKeys` أو `AuthKeys` مثلاً) | `localization/keys/` أو `features/<feature>/presentation/localization/` |
| طلب شبكة | `IApiClient` + `<Feature>Endpoints` | `network/` + `features/<f>/data/` |
| محرر CRUD موحد | `CrudEditorDialog`; اربط `onFailure` لتعيين أخطاء الخادم على الحقول | `widgets/crud_editor/crud_editor.dart` |
| تحويل خطأ | `ExceptionMapper` ثم `Failure.messageKey` | `error/` |
| إعداداً أو قيمة بيئة | `AppConfig` | `foundation/config/app_config.dart` |
| تحققاً من حقل نموذج | `AppValidator` | `foundation/validation/app_validator.dart` |
| مبلغاً مالياً أو تنسيقه | `Money` + `AmountFormatter` | `foundation/money/` |
| تخزيناً | `PrefsStorageService` / `SecureStorageService` / Hive | `storage/` |
| تنقلاً | `<Feature>Routes` + GoRouter | `features/<f>/presentation/routing/` |
| إنشاء قيمة مرجعية سريعاً من ميزة أخرى | `QuickCreateLauncher` بعقد Core | `core/foundation/quick_create/`؛ التنفيذ في Composition Root، ولا تستورد شاشة/ Cubit ميزة أخرى |
| صلاحية مفردة | `AccessCubit` (لقطة الخادم) + `PermissionGate` / `context.can` | `access/` |
| صلاحية مركّبة (أي واحدة من عدة صلاحيات) | `Permission.anyOf([permissionA, permissionB])` في عقد الوصول؛ لا تجمع الفحص يدوياً داخل الواجهة | `access/permission.dart` |

افتراضياً الاستيراد الأساسي للواجهات:

```dart
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
```

## 1. الألوان

```dart
final colors = context.ui.theme.colors;             // ColorScheme فقط
final semantic = context.ui.theme.semanticColors;   // success / warning / info / debit / credit

Container(color: colors.surface, child: ...);
Icon(Icons.check, color: semantic.success);
final shimmerBase = context.ui.theme.value(dark: darkColor, light: lightColor);
```

- لون الخطأ: `colors.error` (لا خطأ دلالي منفصل). `onSuccess` و`onWarning` و`onInfo` للنص فوق اللون الدلالي.
- `debit` و`credit` قيم مؤقتة (placeholder) بانتظار الهوية البصرية.
- القيم تتغير بين الفاتح والداكن تلقائياً؛ لا تتفرع بنفسك على `isDark` لتختار لوناً دلالياً.

**ممنوع / قديم ← البديل**
- `Colors.green` و`Color(0xFF...)` في الواجهة ← `semanticColors` أو `colors`.
- `AppColors.x` أو `AppLightColors.x` أو `AppDarkColors.x` في الواجهة (للثيم فقط) ← `context.ui.theme`.
- `Theme.of(context).colorScheme` ← `context.ui.theme.colors`.
- `context.isDark` / `context.colors` / `context.themeColor` (الامتداد القديم المحذوف) ← `context.ui.theme.isDark` / `colors` / `value(dark:, light:)`.

## 2. النصوص

```dart
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';

AppText(CommonKeys.save, type: AppTextType.titleMedium); // نص مترجم
AppText.raw(user.name); // نص بيانات (غير مترجم)

// عند الحاجة إلى TextStyle فقط:
final style = context.ui.text.of(AppTextType.bodyLarge);
```

- `AppText` يدعم أيضاً `AppText.rich` و`AppText.selectable`.
- أحجام خارج الأدوار: `context.ui.text.size(AppFontSize.lg)` أو `context.ui.text.style(AppFontSize.lg, weight: ...)`.
- لا تغيّر `letterSpacing` عن `0` (يكسر وصل الحروف العربية).

**ممنوع / قديم ← البديل**
- `Text('...')` لنص واجهة ← `AppText` / `AppText.raw`.
- `'key'.tr()` ونصوص ثابتة ← `AppKey` من enum القسم (أضف القيمة، راجع §7).
- `context.ui.text.h1()/body()/caption()/button()` (حُذفت) ← `context.ui.text.of(AppTextType.x)`.
- `TextStyle(fontSize: 14)` و`Theme.of(context).textTheme.x.fontSize` ← `AppTextType`.

## 3. المسافات والأبعاد

```dart
Padding(
  padding: context.ui.padding.all(AppSpacing.md),
  child: Column(
    children: [
      const AppText.raw('Title'),
      context.ui.spacing.gap(AppSpacing.sm),   // محور المسافة يُستنتج من Row/Column
      Icon(Icons.add, size: context.ui.icon.md),
    ],
  ),
)

Container(
  width: context.ui.size.width(AppComponentSize.medium),
  decoration: BoxDecoration(borderRadius: context.ui.radius.md),
)
```

- أيضاً: `ui.padding.symmetric/only/horizontal/vertical` و`ui.radius.top/bottom/corners` و`ui.spacing.value(...)` (رقم) و`ui.shadow.value/shadows`.

**ممنوع / قديم ← البديل**
- `SizedBox(height: 16)` و`EdgeInsets.all(16)` و`BorderRadius.circular(12)` برقم حرفي ← Tokens عبر `context.ui`.
- `context.spacing()` و`context.pad()` و`context.gap()` و`context.rad()` و`context.txt()` (امتداد `ResponsiveContextExtension` المحذوف) ← `context.ui.spacing.value` / `padding.*` / `spacing.gap` / `radius.*` / `text.style`.
- حسابات `MediaQuery` يدوية للأحجام ← `context.ui.screen` وTokens.

## 4. التخطيط المتجاوب

```dart
// حسب نوع الجهاز:
context.ui.grid.widget(
  mobile: (_) => const MobileView(),
  tablet: (_) => const TabletView(),
  desktop: (_) => const DesktopView(),
);

// حسب المساحة الفعلية للعنصر (داخل pane أو عمود):
context.ui.grid.adaptive(
  mobile: (_) => const CompactContent(),
  tablet: (_) => const MediumContent(),
  desktop: (_) => const WideContent(),
);

final columns = context.ui.grid.crossAxisCount();
if (context.ui.screen.isDesktop) { /* ... */ }
```

- `grid.widget` / `Rh.builder`: قرار على مستوى نوع الجهاز.
- `grid.adaptive` / `AdaptiveLayout`: قرار على قيود العرض التي يمررها الأب؛ للأعمدة واللوحات الجانبية.
- `ResponsiveMode`: `fixed` قيمة ثابتة، `scaleOnly` قياس مستمر، `adaptiveOnly` اختيار Token حسب الشاشة، `adaptiveScale` استيفاء/قياس. افحص الافتراضي لكل helper.
- حدود الشاشات في `ScreenEngine` (لا تنسخ أرقامها).

## 5. الودجتات المشتركة

```dart
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';

AppButton(CommonKeys.save, onPressed: onSave); // مترجم
AppButton.raw('Save', onPressed: onSave); // نص خام
AppButton(CommonKeys.cancel, variant: AppButtonVariant.outlined, onPressed: onCancel);
AppButton(CommonKeys.save, isLoading: state.isBusy, onPressed: onSave);
```

**حالة فارغة وهيكل تحميل:** مرّر `AppKey` للنصين و`AppIcons.*` للأيقونة إلى `AppEmptyState`؛ لا تستخدم نصوصاً خاماً. مرّر `AppButton(AppKey, ...)` في slot الإجراء. استخدم `AppSkeleton` بالشكل الذي يحافظ على أبعاد المحتوى المتوقع. استُخدم AppEmptyState في AUTH-04 لحالة عدم وجود وجهات؛ لا يزال C08 قيد المراجعة وفق R12 حتى تشغيل اختبار الشاشة والتحقق البصري. AppSkeleton لم يُربط بعد بشاشة طيّارة.

**متى Core Widget ومتى Flutter Widget؟**
- Core Widget عندما يغطي الحاجة: `AppText` للنص، `AppButton` للأزرار، `AppIcon` و`AppImage` للأيقونات والصور، `AppPageAppBar` و`AppCard` للتجميع، و`AppNavigationBar`/`AppNavigationRail`/`AppSidebar` للتنقل. أبعاد وسُمك الحدود دائماً من التوكنز (`AppSpacing` و`AppRadius` و`AppBorderWidth`...) لا بأرقام حرفية.
- Flutter Widget مباشرة للتخطيط الهيكلي (`Row` و`Column` و`Stack` و`Expanded` و`Padding` و`Scaffold` و`ListView`...) ولما ليس له مقابل في Core، مع قيم من `context.ui` والثيم.
- لا تبنِ زراً/نصاً/شريط تنقل مشتركاً بديلاً.

## 6. الرسائل

```dart
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/auth/presentation/localization/auth_keys.dart';

// SnackBar بمفتاح ترجمة (المفضل: تُترجم وقت العرض):
MessageViewWidgets.showMessage(context, messageKey: AuthKeys.signInSuccess, type: MessageType.success);

// Dialog:
MessageViewWidgets.showMessage(
  context,
  messageKey: failure.messageKey,
  titleKey: ErrorKeys.unexpected,
  type: MessageType.error,
  isDialog: true,
);

// تحميل ثم إغلاق:
MessageViewWidgets.showMessage(context, messageKey: CommonKeys.loading, type: MessageType.loading);
MessageViewWidgets.hideMessage(context); // يُخفي نافذة الرسالة فقط، لا يغلق الصفحة أبداً
```

خطأ داخل النموذج (بدل SnackBar زائل)، من `Failure` مباشرة:

```dart
if (state.failure case final failure?)
  MessageViewWidgets.failureBanner(failure, onDismiss: cubit.clearError),

// أو رسالة بمفتاح ترجمة:
const InlineBanner(
  variant: InlineBannerVariant.warning,
  messageKey: AuthKeys.someKey,
)
```

لا تمرّر نص الخادم أو رسالة استثناء إلى `message:`/`title:` ولا إلى أي نص ظاهر.

- الأنواع: `error` (من `colors.error`) و`success` و`warning` و`info` (من `semanticColors`) و`loading`.
- `message: 'نص جاهز'` (String) مقبول للتوافق فقط؛ فضّل `messageKey`.

استهلاك Effect يحمل `AppKey` (النمط المعتمد؛ الترجمة وقت العرض، فتحترم اللغة الحالية):

```dart
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/state_management/bloc_effect_listener.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/auth/presentation/cubit/auth_flow/auth_flow_cubit.dart';
import 'package:accounting_software/app/features/auth/presentation/cubit/effect/auth_effect.dart';

BlocEffectListener<AuthFlowEffect, AuthFlowCubit>(
  onEffect: (context, effect) => effect.whenOrNull(
    showMessage: (key, type) =>
        MessageViewWidgets.showMessage(context, messageKey: key, type: type),
    navigateToHome: (_) => context.go(HomeRoutes.home.path),
  ),
  child: const LoginBody(),
)
```

- الـ Effect أحادي الاستخدام (راجع §10)، والتنقل بعده عبر GoRouter و`<Feature>Routes`، لا `Navigator.pushNamed` ولا مسار نصي حرفي.

## 7. الترجمة

```dart
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/validation_keys.dart';
import 'package:accounting_software/app/features/auth/presentation/localization/auth_keys.dart';

AppText(AuthKeys.signIn); // في الودجت
final s = AuthKeys.signIn.tran; // String عند الحاجة فقط
final t = ValidationKeys.fieldMinLength.tr(namedArgs: {'length': '8'}); // مع متغيرات
```

- نص جديد: أضف قيمة إلى enum القسم المناسب، مع `ar` و`en` إلزاميين؛ المفتاح مشتق من اسم القيمة.
- قسم/ميزة جديدة: أنشئ `enum XKeys implements AppKey` في مجلدها، ثم أضف `...XKeys.values` إلى `lib/app/localization/key_registry.dart`.
- لا تنشئ `app_keys.dart` أو ملفي `app_ar.dart` و`app_en.dart`؛ تفاصيل التسجيل والاختبارات في [LOCALIZATION.md](LOCALIZATION.md).
- اللغة: `LocaleCubit`/`AppLanguage`/`AppSettingsManager`؛ لا locale provider مستقل.
- **مدخل الاتجاه الموصى به لهذا الدليل:** `context.ui.dir.isRTL` و`context.ui.dir.icon(rtl:, ltr:)` و`context.ui.dir.value(rtl:, ltr:)` و`context.ui.dir.transformFlip(...)`؛ وهو جزء من مدخل `context.ui` الموحد. يوجد أيضاً `DirectionExtension` في `localization_extension.dart`، لكنه يكرر بعض الوظائف بأسماء مختلفة ولا يُستخدم في ملفات الميزات المفحوصة (باستثناء مثال معلّق)، كما أن `transformFlip` فيه لا يطابق سلوك `context.ui.dir` عندما تكون `isRtlChild: false`؛ لذلك لا يُعد بديلاً متوافقاً بالكامل ولا يُنصح به في كود جديد. اختيار المدخل الموحد هنا مقترح توثيقي ينتظر موافقتك.
- **ممنوع:** `'string'.tr()` ونصوص واجهة ثابتة وقاموس ترجمة خاص بميزة.

## 8. الشبكة والأخطاء

```dart
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/auth/data/auth_endpoints.dart';
import 'package:accounting_software/app/features/auth/data/models/user/user_model.dart';

final result = await apiClient.get<UserModel>(
  AuthEndpoints.user,
  fromJson: UserModel.fromJson,
  requiresAuth: true,
);
final either = result.toEither();   // Either<Failure, UserModel>
```

- `IApiClient` يُحقن من GetIt؛ لا Dio جديد داخل Feature. أضف المسارات إلى `<feature>_endpoints.dart` الخاص بميزتك، وأي جزء ديناميكي يمر بـ `encodePathSegment` (من `api_end_points.dart` في core).
- مسار الأخطاء: Data يرمي `AppException` ← `ExceptionMapper.map(e)` يعيد `Failure` ← اعرض `failure.messageKey` عبر `AppText`/`MessageViewWidgets`. لا تترجم داخل Repository.
- `FailureTranslator.translate(failure)` فقط حيث يلزم `String` جاهز (يترجم مرة واحدة).
- لا يوجد Realtime فعّال: `RealtimeClient` عقد مجرد فقط.
- سياسة Retry وidempotency، بما فيها السماح بإعادة عمليات الكتابة، موضحة في [قواعد المعمارية §6](ARCHITECTURE_RULES.md).

## 9. الإعدادات والتحقق من المدخلات

```dart
import 'package:accounting_software/app/core/foundation/config/app_config.dart';

final size = AppConfig.defaultPageSize;                 // 25
final chosen = AppConfig.resolvePageSize(userChoice);   // 10 أو 25 أو 50 أو 100، وغيرها يرجع للافتراضي
final options = AppConfig.pageSizeOptions;              // لقائمة الاختيار في ترقيم الجدول
final clientId = AppConfig.googleClientId;   // مدخل واحد؛ لا تستورد EnvConfig في Feature
```

التحقق من حقول النماذج (`AppValidator`، رسائله `AppKey`):

```dart
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/localization/keys/field_keys.dart';
import 'package:accounting_software/app/core/localization/keys/validation_keys.dart';

// بريد إلكتروني: AppTextField هو الودجت المعتمد داخل Features.
AppTextField(
  controller: emailController,
  labelKey: FieldKeys.email,
  keyboardType: TextInputType.emailAddress,
  validator: (value) => AppValidator.validate(
    value,
    [ValidationRule.required, ValidationRule.email],
  ),
)

// كلمة مرور: القاعدة المركبة password تطبق الحد الأدنى وبقية شروط كلمة المرور.
AppTextField(
  controller: passwordController,
  labelKey: FieldKeys.password,
  obscureText: true,
  validator: (value) => AppValidator.validate(
    value,
    [ValidationRule.required, ValidationRule.password],
    params: {ValidationRule.minLength: 8},
  ),
)

// تطابق حقلين: مرّر قيمة الحقل الآخر في params.
AppTextField(
  controller: confirmPasswordController,
  labelKey: FieldKeys.confirmPassword,
  obscureText: true,
  validator: (value) => AppValidator.validate(
    value,
    [ValidationRule.required, ValidationRule.match],
    params: {ValidationRule.match: passwordController.text},
  ),
)
```

- استخدمه لقواعد الحقول العامة (مطلوب، بريد، طول، هاتف، كلمة مرور، تطابق). يمكن تخصيص رسالة قاعدة عبر `customKeys` بتمرير قيمة موجودة من enum يطبق `AppKey`، مثل `ValidationKeys.required`؛ لا تنشئ `AppKey` من سلسلة.
- لا تستخدمه لقواعد أعمال أو محاسبية (مكانها Domain/Use Case). لا تنشئ validator موازياً. `ValidationRule.async` محجوزة وغير منفذة في `validate()`.

## 10. State management وEffects

```dart
class ExampleCubit extends BaseCubit<ExampleState, ExampleEffect> {
  ExampleCubit() : super(const ExampleState.initial());

  Future<void> save() async {
    // update state...
    emitEffect(const ExampleEffect.saved());
  }
}
```

- الـ Effect للأحداث أحادية الاستخدام؛ البيانات الدائمة في State. `replayable: true` فقط لما يبقى عرضه صحيحاً لمستمع لاحق (راجع `replayWindow`).
- في الـ Effects مرّر `AppKey` لا نصاً مترجماً.

### Quick Create

```dart
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';

final int? createdId = await launcher.launch(QuickCreateKind.brand);
```

العقد لا ينفذ تنقلاً أو عرض Dialog بنفسه؛ يجب تسجيل Adapter من جذر التطبيق. لا تستورد الميزة المستهلكة صفحة الماركات أو Cubit أو Repository.

### قائمة قراءة فقط بلا مسار إنشاء

مرّر `CrudCapabilities(showAddAction: false, showRowActions: false, duplicate: false, bulkSelection: false)` إلى `CrudListConfig` عندما تكون القائمة للاستعراض فقط. يخفي القالب زر الإضافة وكذلك إجراء الإضافة في حالة الفراغ، مع بقاء صلاحية الكتابة محددة مستقلة.

## 11. DI

- خدمات Core العامة في `initCoreDI()` فقط. تسجيل كل Feature (وخدماتها الخاصة مثل `GoogleSignIn` للـ Auth) في DI الخاص بها، ويُستدعى من `lib/app/app_di.dart`.
- افحص عمر الكائن (`registerLazySingleton` أو `registerFactory`) ولا تعمّم قاعدة واحدة على كل Cubit.

## 12. التخزين

- إعدادات بسيطة: `AppSettingsManager` / `PrefsStorageService`.
- بيانات حساسة وTokens: `SecureStorageService` / `TokenManager`.
- كاش وكائنات: `HiveStorageService` / `CacheManager`؛ الصناديق عبر `HiveManager.openBox` وأسماؤها `HiveBoxNames` ومعرّفات الـ adapters `HiveBoxTypeId`.
- اتبع سياسة تخزين Tokens في [قواعد المعمارية §6](ARCHITECTURE_RULES.md).

## 13. التنقل والصلاحيات

- مسار جديد: عرّفه في `<feature>_routes.dart` الخاص بميزتك وأضفه إلى `all` (وأضف `...<Feature>Routes.all` إلى `lib/app/routing/route_registry.dart` لميزة جديدة)، ثم صنّفه public/protected في `lib/app/routing/route_guards.dart` (اختبار `route_guards_test` يفشل إن نقص)، وابنِ وجهته في `AppRouter` (`lib/app/routing/app_go_router.dart`).
- التنقل: `context.go(<Feature>Routes.x.path)` أو `context.goNamed(<Feature>Routes.x.name)`. لا مسارات نصية حرفية ولا `Navigator` للصفحات.
- استخدم `RouteTransitions` و`GoRouterRefreshStream` الموجودين.
- الصلاحيات:

```dart
import 'package:accounting_software/app/core/access/permission_gate/permission_gate.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/access/extensions/access_extension.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';

PermissionGate(permission: Permissions.sales.view, child: const SalesList());
if (context.can(Permissions.sales.create)) { /* داخل build فقط */ }
// في Use Case:
final check = accessCubit.require(Permissions.sales.post); // Right(unit) أو Left(PermissionFailure)
```

- إخفاء عنصر ليس حماية؛ التفويض الحقيقي في الخادم وRLS.

## 14. قاعدة ما قبل الإنشاء

قبل كتابة أي helper/widget/service جديد: ابحث في `CORE_MAP.md` ثم في `lib/app/core`، وإن لم تجد فطبّق معايير `ARCHITECTURE_RULES.md` §2 و§11، وأضف اختباراً وحدّث `CORE_MAP.md` (وهذا الملف عند تغيّر نمط الاستخدام).


## الأيقونات والأزرار والحقول (الدفعة C)

```dart
AppIcon(AppIcons.email, size: AppIconSize.md)

AppButton(AuthKeys.forgotPassword, variant: AppButtonVariant.text, onPressed: ...)
AppButton(AuthKeys.signIn, icon: AppIcons.google, onPressed: ...)

AppIconButton(AppIcons.visibility,
    tooltipKey: AuthKeys.showPassword, onPressed: toggle)

AppTextField(
  controller: c, labelKey: FieldKeys.email, prefixIcon: AppIcons.email,
  validator: (v) => AppValidator.validate(v, [ValidationRule.required]),
)

const AppDivider(labelKey: AuthKeys.orSignInWith)
Scaffold(appBar: AppPageAppBar(titleKey: ProfileKeys.title), ...)
```

تغيير أيقونة من Material إلى SVG = سطر واحد في `AppIcons`.

## المبالغ المالية (Money وAmountFormatter)

```dart
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';

// القراءة من PostgREST (نص numeric أو رقم) دون المرور بـ double للنصوص:
final price = Money.fromRaw(row['amount'], currencyId);
final total = Money.sum(currencyId, lines.map((l) => l.price.times(l.qty)));

// التقريب من بيانات العملة في القاعدة، صراحةً:
final rounding = MoneyRounding.fromCurrencyRow(
  decimalPlaces: currency['decimal_places'] as int,
  roundingIncrement: currency['rounding_increment'],
  roundingMethod: currency['rounding_method'] as String,
);
final posted = total.rounded(rounding);

// العرض (C13): الرقم داخل عزل Bidi، والرمز خارجه:
final text = AmountFormatter.format(
  posted,
  currency: CurrencyDisplay.fromRounding(rounding, currencyId: currencyId, label: 'USD'),
);
```

- لا `double` في أي حساب مالي. جمع/طرح/مقارنة بين عملتين مختلفتين يرمي `CurrencyMismatchException`؛ التحويل بين العملات عبر `convert(rate:, toCurrencyId:)` بمعامل جاهز ثم `rounded`.
- `AmountFormatter` لا يجمع ولا يحوّل؛ يعرض ما يُعطى له. للرقم وحده: `AmountFormatter.formatDecimal(value, decimalPlaces: n)`؛ `bidiIsolate: false` لمخرجات لا تدعم محارف الاتجاه (CSV).
- ممنوع تسجيل قيم `Money` في `Logger`. القيم الرقمية JSON تمر بـ `double` قبل وصولها (دقة نحو 15 رقماً)؛ للمبالغ الكبيرة اطلب النص من الخادم.
- حالة التحقق: `NOT_RUN` (لم يُشغَّل Flutter). انظر [ADR-0005](ADR/0005-money-type-and-amount-formatter.md).

## رسائل تعيش بعد انتقال الصفحة

```dart
sl<FlashMessages>().post(AuthKeys.signOutSuccess, MessageType.success);
// يعرضها FlashMessageListener (موجود في AuthPageScaffold وAppShell)؛
// إن لم يوجد مستمع تنتظر وتُعاد لأول مستمع جديد.
```

## Cubit بأثر تنقل

```dart
BlocEffectListener<AuthFlowEffect, AuthFlowCubit>(
  onEffect: (context, effect) { if (effect is ResetCodeSentEffect) { ... } },
  child: ...,
)
```


## الصلاحيات والوصول (C47)

- المصدر الوحيد هو `get_my_access()`; لا تنشئ دوراً افتراضياً ولا تستخدم `SystemRoles`.
- استدعاء البيانات يمر عبر `AccessRemoteDataSource` ← `AccessRepository` ← `GetMyAccessUseCase`، ويستخدم `IApiClient` و`AppEndpoint`.
- `AccessCubit.load()` بعد نجاح المصادقة؛ `retry()` عند الفشل؛ `clear()` عند logout أو sessionCleared. الحالة ليست جاهزة إلا بعد تحليل الرد كاملاً.
- افحص `AccessState.isReady` قبل إظهار وظائف محمية. `can(Permission)` يرجع false في initial/loading/failure.
- تغيير الفرع يتم عبر `selectBranch(id)` من الفروع المسموح بعرضها، ويعيد تحميل snapshot قبل اكتمال التبديل.
- لعمليات الكتابة استخدم `canOperate(Permission)` أو `PermissionGate(requiresOperation: true)`؛ فهي تجمع صلاحية الخادم مع `can_operate` للفرع المحدد. `canOperateInSelectedBranch` يعبّر عن حالة الفرع وحدها.
- عند إظهار عنصر إذا كانت أي صلاحية من مجموعة متاحة، استخدم `AccessCubit.canAny(Iterable<Permission>)`؛ تعيد `true` عند تحقق واحدة على الأقل، وتظل `false` قبل جاهزية لقطة الوصول. لا تكرر حلقة `can` داخل الشاشة.
- مجموعات `Permissions` تطابق الأكواد الفعلية: `customers`/`suppliers` ↔ `parties.*`، و`purchases` ↔ `purchasing.*`، و`journal` ↔ `accounting.*`. لا تُنشئ `module.action` غير موجود في `KnownPermissionCodes`.
- `AccessStatusGate` يغلّف محتوى `AppShell` ويمنع عرضه حتى تصبح اللقطة جاهزة؛ عند الفشل يعرض رسالة مترجمة وزر `retry`.
- لا تخزن الصلاحيات محلياً؛ راجع ADR-0006.


## تحديث — استخدام القشرة والقوالب (2026-11-18)

- AppMenu: مرّر List<AppMenuEntry> مع AppKey لكل عنصر، واستعمله لقوائم المستخدم وإجراءات الصفوف. تُعرض تسمية العنصر بسطر واحد مع ellipsis إذا ضاق عرض القائمة؛ لا تفترض أن النص الكامل سيبقى ظاهراً في نافذة صغيرة.
- AppBreadcrumb: مرّر قائمة AppBreadcrumbItem؛ آخر عنصر هو موضع الصفحة الحالي. داخل AppShell يمكن تمرير breadcrumbBuilder الذي يستقبل GoRouterState ويعيد القائمة؛ عند غيابه تستعمل القشرة breadcrumbs الثابتة القديمة.
- AppPageHeader: عنوان AppKey، وعدد اختياري، وslot للإجراء الأساسي والفتات.
- FormPageTemplate هو T3 وDashboardTemplate هو T5. الشاشة المالكة تمرر المحتوى والحالة والبطاقات؛ لا تضع الصلاحيات أو منطق الأعمال داخل القالب. AUTH-04 يفلتر DashboardCardDefinition باستخدام AccessCubit وصلاحية البطاقة وسجل allRoutes قبل تمرير البطاقات إلى T5.
- AppShell يقبل beforeBranchChange ليقرر صاحب الشاشة ما إذا كان تغيير الفرع مسموحاً بعد تأكيد C07. لا يعرف Shell شيئاً عن سلة البيع.
- على Windows يمرر AppRouter قدرة supportsCollapsibleSidebar من PlatformCapabilities وAppSettingsManager؛ لا يستعمل الويب هذه القدرة، ويبقى Sidebar موسعاً. زر الرجوع الداخلي يستخدم go_router.
- `UnsavedChangesGuard` يمرر من AppRouter إلى AppShell. FormPageTemplate يسجل نفسه تلقائياً عندما `dirty=true` داخل نطاق القشرة، ويستعمل ConfirmDialog نفسه لحارس PopScope ولتغيير الفرع/الوجهة.
- علّم عنصر قائمة المستخدم الذي يجب أن يطلب تأكيد التغييرات بـ `requiresUnsavedChangesCheck: true` (يُستخدم لتسجيل الخروج). يمكن للمالك تمرير `beforeDestinationChange` لتقرير السماح بتغيير الوجهة قبل سؤال الحارس.
- الحراسة تغطي التنقلات التي تمر عبر AppShell فقط. `context.go` البرمجي، وزر الرجوع في المتصفح، وتغيير الرابط يدوياً غير مغطاة في هذه الآلية.


## استخدام AUTH-04 — 2026-11-20

- استخدم `DashboardTemplate` (T5) مع `AppEmptyState` عند عدم وجود بطاقة مسموحة ذات `RouteItem` مسجل في `allRoutes`.
- الشاشة تملك فلترة الصلاحيات والتحقق من تسجيل الوجهة؛ القالب لا يعرف AccessCubit أو GoRouter أو الأدوار.
- بطاقة الوجهة تستخدم `AppCard` و`AppIcon` و`AppText`، وتعلن دلالة زر واحدة مع اسم مترجم، وهدف لمس لا يقل عن token `AppComponentSize.hitArea`، وتفعيل InkWell بلوحة المفاتيح.
- لا تضف تعريف بطاقة حتى تكون الشاشة المستهدفة مبنية ومسجلة في GoRouter.

## متابعة الاستخدام — 2026-11-19

- AppShell يستقبل الآن AppMenuEntry من AppRouter؛ العناصر الافتراضية تتيح الملف الشخصي وتسجيل الخروج.
- قائمة الجوال تعرض أول أربع وجهات ثم «المزيد» عند وجود أكثر من خمس وجهات؛ اختيار وجهة إضافية ينقل إلى فرع GoRouter الصحيح.
- ScopeSelector يعرض فقط الفروع التي تسمح canView بها، ويحدد viewOnly بحسب canOperate.
- FormPageTemplate وDashboardTemplate يعرضان EmptyState افتراضياً عند غياب البيانات، ويمكن للشاشة تمرير EmptyState مخصص.


## تحديث الاستخدام — AppBadge وحارس التنقل (2026-11-19)

مثال الشارة: AppBadge(label: BadgeKeys.posted, tone: AppBadgeTone.success, size: AppBadgeSize.small).
مثال حالة: DocStatusBadge(status: 'PARTIAL').
- استخدم AppBadge مع AppKey إلزامي؛ النغمة لا تحمل المعنى وحدها. DocStatusBadge يترجم حالات المستند والسداد المعروفة، ويعرض BadgeKeys.unknown بنغمة محايدة للحالة غير المعروفة.
- DocStatusBadge يستعمل AppBadge؛ C12 ScopeSelector يستعمل AppBadge لوسم view-only، وC46 AppShell يستعمل C12 في شريطه العلوي.
- التنقل إلى فرع غير نشط لا يستدعي الحارس. إعادة اختيار الفرع النشط، وتسجيل الخروج، وتغيير فرع المؤسسة تستدعيه. رفض beforeDestinationChange يوقف التنقل مباشرة؛ رفض beforeBranchChange من المالك يسبق الحارس. لا يُستدعى discard إلا بعد اكتمال الانتقال.
- إزالة leading الخاص بالقشرة تعني أن الصفحة/المسار مسؤول عن الرجوع؛ لا تستخدم context.pop() من AppShell لتجاوز PopScope.


## أمثلة استخدام Catalog UI — 2026-11-19

- `SearchableDropdown<String>(options: options, labelKey: CatalogUiKeys.chooseOption, optionLabel: (x) => x, value: selected, onChanged: onSelected)`؛ للبحث البعيد مرّر `filterLocally: false` و`onQueryChanged`، وحدّث `options` من مالك الحالة. استبدل قائمة الخيارات بقائمة immutable جديدة عند وصول النتيجة حتى تتحدث نتائج الويب والورقة السفلية.
- `FilterBar(onSearchChanged: cubit.search, activeFilters: chips, onClearAll: cubit.clearFilters, filterPanelBuilder: (context, apply) => FilterEditor(onApply: apply))`؛ الشاشة تملك قيم الفلاتر والاستعلام.
- `AppRowActions(primary: [AppRowAction(icon: AppIcons.edit, labelKey: ..., onPressed: ...)], overflow: [...])` داخل `rowActionsBuilder`؛ أيقونات بتلميح، حتى إجراءين ظاهرين، والباقي في «المزيد». الإجراء المدمّر `destructive: true`. ممنوع `AppButton` في الصفوف (يفرضه `ui_quality_gate_test`).
- `FilterBar`: يحدّ عرض البحث ويضيف زر x؛ مرّر `filterControls` ليظهر الفلتر سطرياً (والهاتف ورقة سفلية)، وأعطِ شريحة البحث `id: FilterBar.searchFilterId` ليُفرَّغ الحقل عند إزالتها أو «مسح الكل». إن كان للمالك مؤقّت debounce فمرّر `debounce: Duration.zero` كي لا يتأخر البحث مرتين.
- `AppDataTable<Row>(columns: columns, rows: currentServerPage, rowId: (row) => row.id, onSort: cubit.sort, onPageChanged: cubit.goToPage, onPageSizeChanged: cubit.setPageSize)`؛ بطاقات الهاتف تستخدم AppCard، ويمكن تمرير `cardBuilder` للتخصيص.؛ على الهاتف مرّر `hasMore` و`onLoadMore`. لا تمرر كامل المجموعة ثم تطلب من الجدول فرزها محلياً.
- `ListPageTemplate(titleKey: ..., filterBar: filterBar, dataTable: table, state: AppPageState.content)`؛ يُستعمل كـ body صفحة كاملة. يمر عبر `AppPageBody` فيتولى حشوة الصفحة (من `AppGrid.margin`)، وأقصى عرض للمحتوى (`ScreenEngine.maxContentWidth`)، وتمريراً **واحداً للصفحة كلها** (الرأس والفلاتر والجدول معاً). لا تضعه داخل `Expanded` ولا تضف حشوة أو تمريراً حوله. `AppDataTable` يكتشف الارتفاع غير المحدود تلقائياً فيعرض صفوفه بارتفاعها الطبيعي؛ ومع ارتفاع محدود (استخدامه خارج القالب) يبقى بتمريره الداخلي كما كان.


## تحديث استخدام مكونات Catalog UI — مراجعة الجودة

- AppTextField يقبل onChanged للبحث، وfocusNode عند دمجه مع RawAutocomplete، وautofocus لحقل البحث داخل BottomSheet. يظل controller مملوكاً للصفحة/المكوّن الذي أنشأه.
- AppBadge يقبل labelArgs لمتغيرات AppKey، وonRemove مع removeLabel لإظهار شارة قابلة للإزالة. استخدم AppKey ذات placeholders متطابقة في ar/en.
- AppDataTable على الهاتف يعرض زر «ترتيب حسب» عندما يوجد onSort وأعمدة قابلة للفرز؛ اختيار العمود يرسل DataTableSort إلى المالك ولا ينفذ فرزاً محلياً.
- ListPageTemplate لا يملك بانر الخطأ أو Retry؛ عند state=error مرّر AppDataTable مع errorKey وonRetry، ليكون الجدول المصدر الوحيد للخطأ وإعادة المحاولة. عند loading/empty يتولى القالب حالة الصفحة ولا يعرض الجدول معها.

## تحديث استخدام Catalog UI — إصلاحات المراجعة 2026-11-19

- AppTextField يقبل `readOnly` و`onTap`. القراءة فقط تحتفظ بمظهر الحقل الفعّال، بخلاف `enabled: false` الذي يظهر رمادياً؛ استعملهما للحقل الذي يعرض قيمة ولا يُحرَّر نصاً (مثل زر فتح ورقة الاختيار).
- SearchableDropdown على سطح المكتب: النص المكتوب بحث فقط؛ عند فقدان التركيز يعود الحقل إلى نص القيمة المختارة (أو فارغاً)، ويُرسَل `onQueryChanged('')` لتحرير الاستعلام. زر المسح يستدعي `onChanged(null)` ويظهر افتراضياً (`clearable: true`)؛ مرّر `clearable: false` لحقل يجب أن يحمل قيمة دائماً (مثل عدد الصفوف في الجدول).
- حالات التحميل والخطأ و«لا نتائج» تظهر تحت الحقل لا داخل اللوحة (RawAutocomplete لا يعرض لوحة بلا خيارات)، ويظهر `onAddNew` في الحالة نفسها عند عدم وجود نتائج.
- على الهاتف يُعلن SearchableDropdown كزر واحد (التسمية + القيمة الحالية) بمظهر فعّال؛ حقل البحث وحقل FilterBar يعرضان زر «بحث» على لوحة المفاتيح، والإرسال يبحث فوراً دون انتظار debounce.
- AppBadge القابل للإزالة: مساحة لمس زر الإزالة لا تقل عن `AppComponentSize.hitArea` على الهاتف (تكبر الشارة هناك)، والنص يُقرأ مرة واحدة من تسمية الحاوية.

## AUTH-01: الدخول باسم المستخدم (قرار-66)

- `resolveLoginEmail` (domain) يحوّل اسم المستخدم إلى `username@<LOGIN_EMAIL_DOMAIN>` بأحرف صغيرة؛ وما فيه `@` يُرسَل كما كُتب. التحويل داخل `LoginUseCase` وحده، والنطاق يُحقن من `AppConfig.loginEmailDomain`.
- `AuthFlowCubit.signIn(identifier:, password:)` (بدل `signInWithEmail`). رفض الدخول يصل الصفحة كـ `SignInFailedEffect` فتعرضه في `InlineBanner` واحد (C38) فوق الحقول، ولا يُرسَل flash مكرر. بقية أخطاء المسارات الأخرى كما كانت.
- `AuthPageScaffold(header:)` لكتلة العلامة فوق العنوان؛ شعار v1 نص `vaude` بلا أصل صورة.
- مع `forgotPasswordEnabled = false` يظهر نص «تواصل مع مدير النظام» بدل رابط الاستعادة.

## AUTH-03: اختيار الفرع (قرار-67)

- المسار `AuthRoutes.selectBranch` (`/select-branch`) محمي. القاعدة في `resolveRedirect(branchSelectionRequired: ...)`، والمدخل من `AccessState.needsBranchSelection` (جاهز + لا فرع محدد + أكثر من فرع قابل للعرض). فرع واحد يُختار تلقائياً في `AccessCubit` فلا تظهر الشاشة.
- الشاشة `SelectBranchScreen` تعرض الفروع القابلة للعرض فقط، وشارة «عرض فقط» حيث `canOperate=false`، ثم `AccessCubit.selectBranch`. الخروج من الشاشة يتم بقاعدة التوجيه لا بتنقل يدوي.
- الاختبارات كُتبت ولم تُشغَّل (لا SDK في بيئة الكتابة): `route_guards_test`, `access_cubit_test`, `select_branch_screen_test`.

## AppValidator: pattern وhttpUrl

- `ValidationRule.pattern` مع `params: {ValidationRule.pattern: RegExp(...)}` (يجب أن يطابق النص كله).
- `ValidationRule.httpUrl`: رابط مطلق http/https له host.
- رسائل الميزة تُمرَّر بـ `customKeys` (مثال: `features/catalog/.../brand_field_validators.dart`). لا تكتب مدققاً موازياً.

## الشريط الجانبي: عناصر فرعية

`NavBarItem.icons(..., children: [NavBarChild(label:, icon:, path:, group:)])` في `shell/destinations.dart`. `group` (AppKey) هو العنوان الذي يُدرج الصفحة تحته؛ ينظّم فقط ولا يخفي شيئاً (`NavBarItem.groups`). تظهر الأبناء في `AppDoubleSidebar` (التابلت والمكتب: عمود وحدات + لوحة صفحات بعناوين قابلة للطي) وفي `AppSidebar` (درج الهاتف: شجرة، وصفها الأول «نظرة عامة» يفتح صفحة الأب). يمرَّر `activePath` و`onChildSelected` من الشل ويستخدم `context.go(path)`. لا يتأثر شريط الهاتف السفلي. المسار الفرعي يجب أن يكون داخل فرع العنصر نفسه. قواعد الضغط في `docs/ui/sidebar_behavior.md`، والميزات المؤجلة في `docs/ui/sidebar_future_features.md`.

## AppDataTable: الشكل

- الجداول الموضوعة داخل تمرير الصفحة يمكنها تمرير `pinFirstColumn: true` لتثبيت العمود الأول وتمكين التمرير الأفقي عند الحاجة. مرّر `selectionListenable` مع `readSelectedIds` إذا كانت الشاشة تدير التحديد في كائن مشترك. تظل قائمة الصفوف ودفعاتها مملوكة للشاشة.
- اجمع `FilterBar.searchSuffix` و`searchPanel` عندما يفتح زر بجانب البحث أداة إدخال إضافية. يملك المستدعي حالة الفتح وقيمة البحث.
- تقبل شرائح `AppChipSelect` خيار `small: true` للّوحات المدمجة. يمكن تثبيت زر التنفيذ أسفل `AppDetailsPanel` بتمريره في `footer` ووضع التمرير داخل الجسم المرن.

يُعرض الجدول داخل سطح بحواف مدوّرة وإطار رفيع (`DataTableStyle.radius/border`)، بترويسة هادئة (`surfaceContainerLow`) وإبراز عند المرور على الصف (`rowHover`)، والترقيم خارج الإطار. كل القيم من `DataTableStyle`؛ لا تلوّن الجدول من الميزة.


## اختيار اللون وتسميات الألوان ونغمات الأيقونات

- `AppColorPicker` لتعديل قيمة HEX مع null؛ استخدم `onInputChanged` إذا احتاج النموذج التحقق من النص الخام غير المكتمل، و`onChanged` للقيمة الصالحة. يحافظ على alpha الحالي عند تعديل RGB يدوياً أو اختيار preset، ويستبدله عند إدخال RGBA صريح؛ `AppColorSwatch` للعرض فقط. عند استخدام `onTap` في swatch قابل للاختيار، مرّر `semanticLabel` غير فارغ.
- `ColorNameResolver` اقتراح محلي تقريبي للاسم، وليس بديلاً عن قيمة HEX ولا مصدراً للبيانات.
- `AppIconTone`: `danger` للحذف/التعطيل/الخطر، `success` للتفعيل/النجاح، `warning` للتحذير، `info` للمعلومة، `primary` للإضافة، و`neutral` للتعديل/العرض/الثانوي. لا تمرر `color:` إلى AppIcon داخل Features.
- `SearchableDropdown`: استخدم `mode: SearchableDropdownMode.panel` لحقل يعرض القيمة الحالية ويفتح لوحة بحث مستقلة؛ يظهر خيار «الكل» (null) افتراضياً أولاً على desktop والهاتف، ويمكن تخصيص تسميته عبر `allOptionLabel`. تظهر علامة ✓ للقيمة المختارة، ويغلق الاختيار اللوحة فوراً. البحث يبدأ فارغاً عند كل فتح، والأسهم/Enter/Esc تعمل داخل اللوحة. أبقِ `SearchableDropdownMode.autocomplete` الافتراضي للحقول ذات البحث البعيد أو التي تعتمد عقد RawAutocomplete الحالي؛ `filterLocally: false` و`onQueryChanged` يبقيان مملوكين لمصدر البيانات. لا تضع debounce للفلترة داخل FilterBar؛ مالك البيانات/Cubit يتولى debounce. FilterBar يرسل البحث مباشرة (والـ debounce مسؤولية Cubit).

## نمط شاشة قائمة (SaaS)

```dart
ListPageTemplate(
  titleKey: K.title,
  stats: ...,                         // AppStatCard على القماش
  filterBar: FilterBar(leading: ViewModeSwitcher(...), trailing: primaryAction, sortOptions: [...]),
  errorKey: failure?.messageKey, onRetry: cubit.refresh,
  dataTable: AppDataView<T>(columns: [...], cardBuilder: ..., gridItemBuilder: ..., mode: chosenMode),
)
```
حفظ النمط: `ViewModeCubit(settings: sl<AppSettingsManager>(), screenId: 'feature.screen')..restore()`. مرجع كامل: شاشة الماركات.


## CRUD list-page composition

Use the shared list-page building blocks instead of recreating statistics, add buttons, or empty/no-results conditions in a feature:

- Describe search, filters, sort, view modes, and refresh with `ListToolbarConfig` passed to `ListPageTemplate.toolbar`.
- Supply summary tiles as `ListStatsBar<F>` with `StatItem<F>` values via `ListPageTemplate.stats`.
- Supply a `ListAddAction` to `ListPageTemplate.addAction`; pass the same action to `CrudEmptyState.addAction` when the data section owns its empty state.
- Compute `hasActiveFilters` once in the owning section and pass it to `CrudEmptyState`. The widget selects empty/no-results copy and omits the create action when filters are active.
- Keep every user-visible label as an `AppKey`; the feature owns its permission and callbacks.

See [List page template](../ui/list_page_template.md) for the preferred-slot table and a compact example.


## Paged CRUD list cubit

Use `PagedListCubit<T, Q, E>` when a list needs the shared request lifecycle, search debounce, pagination, refresh retention, and delete-page recovery. Implement the domain query with `PagedQuery<Q>` from `core/foundation/types/paged_query.dart`; it requires search, page, pageSize, hasActiveFilters, withSearch, withPage, and cleared. The cubit also retains its immutable `initialQuery`; use it only for restoring original presentation defaults, not as mutable list state. Keep this contract in Foundation so Domain does not depend on Presentation.

For list ordering, store criteria in `SortCriteria<Field>` from `core/foundation/types/sort_criteria.dart`, rather than separate primary-field/direction state. Use `SortCriteria.of([...])` to build an ordered unique list; `replaceField` preserves direction, `promote` preserves remaining criteria, and filter/search query copies should leave the criteria unchanged. Map the full list to server order terms and append a stable unique key such as `id` last.

`paged_list/paged_result.dart` exposes `PagedResult<T>` as an alias of the existing `core/foundation/types/paginated_result.dart` `PaginatedResult<T>`. Reuse that result type; do not create a parallel page model.

A feature cubit supplies:
- `fetch(query)` and `deleteItem(item)`
- optional `beforeDelete(item)` for feature-specific validation
- `deletedMessageKey` and `buildMutationEffect(kind)`
- feature-specific filters/sorting and other mutations

Use the protected `applyQueryAndLoad(query)` helper for filter/sort changes, `runMutation(...)` for status-like mutations that flash and reload, and `reloadAfterMutation(kind)` for create/update notifications. See `BrandsListCubit` for the feature adapter.


## CRUD lists: selection, bulk actions and confirmations

Import CrudSelectionScope, CrudBulkActions, and the feature's key enum. Use CrudSelectionScope<T> around the feature table. The feature supplies rows, row ID, ListSelectionCubit, server-authoritative permission, feature-specific bulk mutations, and table builder. Core owns page selection, access checking and the shared action bar:

```dart
CrudSelectionScope<Brand>(
  rows: rows,
  rowId: (brand) => brand.id,
  selection: cubit.selection,
  permission: Permissions.masterData.manage,
  actionsBuilder: (selected) => CrudBulkActions.statusAndDelete<Brand>(
    context: context,
    permission: Permissions.masterData.manage,
    selected: selected,
    itemLabel: (brand) => brand.name,
    activateLabelKey: BrandsKeys.bulkActivate,
    deactivateLabelKey: BrandsKeys.bulkDeactivate,
    deleteLabelKey: BrandsKeys.bulkDelete,
    deactivateTitleKey: BrandsKeys.bulkDeactivateTitle,
    deactivateMessageKey: BrandsKeys.bulkDeactivateMessage,
    deleteTitleKey: BrandsKeys.bulkDeleteTitle,
    deleteMessageKey: BrandsKeys.bulkDeleteMessage,
    onActivate: cubit.bulkActivate,
    onDeactivate: cubit.bulkDeactivate,
    onDelete: cubit.bulkDelete,
  ),
  builder: (context, selectedIds, onSelectionChanged) => FeatureTable(
    selectedIds: selectedIds,
    onSelectionChanged: onSelectionChanged,
  ),
)
```

CrudBulkActions owns the single result-dialog call. Complete success shows only the success flash; partial or complete failure is reported by the result dialog only. Bulk requests are sequential, not a transaction. Keep selection limited to the current page; recommend at most 50 records per batch (100 is the configured page-size ceiling and should be reserved for light operations).

CrudConfirmations.delete uses the shared critical delete confirmation; CrudConfirmations.status activates immediately and confirms deactivation. Feature Cubits own all mutations and failure mapping.

### Per-row delete explanations and optional grids

`CrudFlowsConfig<T, C>` can provide a row-specific `deleteDisabledReason` (`AppKey? Function(T)`) and optional interpolation args (`Map<String, String>? Function(T)`). A non-null row-specific key takes precedence over the fixed `deleteDisabledReasonKey`; use `CommonKeys.deleteBlockedInUse` for a confirmed usage block and `CommonKeys.deleteBlockedUsageUnknown` when the check could not be completed. The disabled icon action carries the explanation in its tooltip and semantics.

For bulk delete, `BulkResultDialog` preserves the `BulkResult` contract and shows success/skipped counts with expandable per-item reasons. It uses the “because in use” summary only if every failure carries `CommonKeys.deleteBlockedInUse`; mixed or unknown failures use the general failure summary rather than asserting an unverified cause.

`CrudDataSection.gridBuilder` is nullable. Without a builder, `AppDataView` omits grid from its supported modes and falls back to a supported display. `CrudListConfig.viewModes` separately controls the toolbar switcher; if a screen has no grid builder, its config must omit `AppViewMode.grid` there as well.


## Date-only values and picker (2026-11-28)
- For a date without a time, use `DateOnly` to serialize/parse `yyyy-MM-dd` without UTC offsets.
- For UI selection, use `AppDatePickerField`; do not call `showDatePicker` directly from feature code.
- For optional start/end values, use `AppValidator.validateDateRange(start: ..., end: ...)` and the approved blocking rule when the end precedes the start.


For transparent product/catalog imagery, use `Theme.of(context).extension<AppSaasColors>()?.imageSurface` (with a theme-surface fallback) and `context.ui.theme.colors.outlineVariant`; do not hardcode white or border colors in a feature.

## AppMatrixEditor (شبكة التقاطع)

```dart
final controller = MatrixController(
  rows: [for (final c in colors) MatrixAxisItem(id: c.id, label: c.name, data: c)],
  columns: [for (final s in sizes) MatrixAxisItem(id: s.id, label: s.name)],
  layers: const [
    MatrixLayer(id: 'price', labelKey: ProductKeys.price, kind: MatrixValueKind.money),
    MatrixLayer(id: 'qty', labelKey: ProductKeys.qty, kind: MatrixValueKind.integer),
    MatrixLayer(
      id: 'barcode',
      labelKey: ProductKeys.barcode,
      kind: MatrixValueKind.digits,
      unique: true,
      autoOnSave: true, // يولّده الـ backend عند الحفظ
    ),
    MatrixLayer(
      id: 'factory',
      labelKey: ProductKeys.factoryBarcode,
      kind: MatrixValueKind.digits,
      unique: true,
      scannable: true,
    ),
  ],
);

AppMatrixEditor(
  controller: controller,
  rowHeaderBuilder: (context, item) => AppColorSwatch(/* من item.data */),
);

// عند الحفظ: controller.valuesOf('price') و stateOf(key) ثم أرسلها.
// خلية auto بنص فارغ = «يولَّد عند الحفظ» (isPendingAuto).
```

- المالك ينشئ الـ controller ويتخلص منه (`dispose`) ويستمع إليه للحفظ.
- `locked` لخلية مستخدمة في عمليات سابقة: تبقى قيمها قابلة للتعديل ولا تُعطَّل.
- `setExternalConflicts(layerId, values)` لتمرير باركودات موجودة في القاعدة فتُعلَّم الخلية.
- لا تُنسخ المنطق في الشاشة: كل التطبيق الجماعي عبر `controller.apply`.



## AppCollapsible

استخدم `AppCollapsible(header: ..., child: ..., initiallyExpanded: false)` عندما يحتاج قسم مشترك إلى الطي. المكوّن يملك حالة التوسيع واللمس وSemantics والفاصل، بينما تملك الميزة محتوى الرأس والطفل. لا تلفه داخل `ExpansionTile` أو تعِد بناء سلوكه محلياً. المكوّن لا يضيف Card؛ ضعه داخل `AppCard` أو الإطار المناسب.


## AppScanInput (keyboard-wedge barcode input)

Inject `ScanService` from Core DI and pass it to `AppScanInput`; do not import a platform adapter from a feature. The field submits on Enter, normalizes scanner input and emits a `ScanEvent`. A future camera adapter can enable the camera action by advertising `capabilities.camera`; it owns its permission and capture lifecycle. The current v1 adapter is keyboard-only.

```dart
AppScanInput(
  scanService: sl<ScanService>(),
  onScan: barcodeScanCubit.submit,
)
```

A future sales or purchase invoice can use the same widget and port without depending on the CAT-02 feature.

## 15. الطباعة

كل مستند يطبعه التطبيق يطبّق عقد Core فقط؛ لا تستورد الميزة محولاً ملموساً. يسجل `initCoreDI()` خدمة `PrintService`، وتختار نقطة التركيب المحول. مثال لمستند فاتورة مستقبلي (المثال يوضح العقد ولا يعني أن ميزة الفواتير أو محول PDF موجودان):

```dart
import 'package:accounting_software/app/core/platform/print/print.dart';

class InvoiceDocument implements PrintableDocument {
  @override
  String get title => 'Invoice';

  @override
  PaperSpec get paper => const PaperSpec.a4();

  @override
  List<PrintFormat> get supportedFormats => const [PrintFormat.html];

  @override
  PrintPayload render(PrintFormat format) {
    if (format != PrintFormat.html) {
      throw UnsupportedError('Unsupported invoice format.');
    }
    return HtmlPrintPayload(renderInvoiceHtml());
  }
}

final result = await sl<PrintService>().print(
  PrintJob(document: invoiceDocument, copies: 1),
);
```

- `PrintJob.copies` عدد نسخ المستند؛ على المحول تطبيقه. `PrintCapabilities` يعلن الصيغ المتاحة، و`negotiateFormat` يختار أول صيغة مشتركة حسب تفضيل المستند.
- ملصقات الباركود في CAT-02 مستند Feature (`BarcodeLabelDocument`) يستخدم `buildLabelSheetHtml` العام. لا يخرج اسم/مفهوم كتالوج إلى Core.
- نقاط الامتداد: إضافة PDF لمحول Android، وصيغة حرارية/بروتوكول طابعة داخل adapter مستقل، ومستند فاتورة مستقل في Feature المستهلكة. لا تضف `PrintTarget` أو صيغاً غير مستعملة قبل وجود تنفيذ ومستهلك.
- الوضع الحالي: محول HTML للويب مكتوب لكنه لم يُختبر يدوياً على متصفح/طابعة؛ محولات Android وWindows والطابعة الحرارية وPDF غير موجودة. مقاس 50×30 مم افتراض أولي غير متحقق. خط IBM Plex Sans Arabic غير مضمّن في HTML، ولا توجد موارد خارجية.


## CAT-02 barcode label printing follow-up

- `PrintJob.copies` repeats the complete rendered document. It is not the per-label copy count.
- Barcode label copies are expanded by `BarcodeLabelDocument.copiesPerLabel` in label order (A,A,B,B), and the print job is dispatched with `copies: 1`.
- `PrintableLabel.caption` is an optional escaped, left-to-right human-readable caption rendered below the SVG barcode. Keep SVG barcode text disabled; the caption is the escaped text path.
- The HTML browser adapter uses the pure `repeatHtmlBody` helper only for whole-document copies. Physical printer layout and barcode readability remain unverified until tested on the target printer.
- Per-label counts are validated by `BarcodeLabelLimits`; the adapter must not multiply these counts again after the document has expanded them.


## اختيار كيان عام خارج CatalogLookupKind

استخدم `CoreEntityPickerField<T>` عندما تكون بيانات الاختيار مملوكة لميزة ولا تمثل أحد أنواع `CatalogLookupKind`:

```dart
CoreEntityPickerField<int>(
  options: [
    for (final item in items)
      AppEntityOption<int>(
        value: item.id,
        label: item.name,
        isActive: item.isActive,
      ),
  ],
  selected: selectedId == null ? const [] : [selectedId!],
  onChanged: (values) => onChanged(values.isEmpty ? null : values.first),
  onQueryChanged: (query, filters, sort, direction) => load(query),
)
```

للاختيار المفرد اترك `selectionMode` على default؛ استخدم `LookupPickerField` أو `LookupSinglePickerField` داخل تفاصيل المنتج بدلاً من تجاوز قالب الميزة.


## V2 Intake B — document and allocation widgets

- `StatusStepper`: مرّر خطوات `StatusStep(label: AppKey, hasError: ...)` ومؤشر الحالة الحالي المشتق في Feature. لا تنفذ ترحيل المستند من الواجهة.
- `StickySummaryBar`: مرّر `StickySummaryItem(label: AppKey, value: Widget)` بقيم محسوبة في Feature؛ ضعه في `Scaffold.bottomNavigationBar` أو pinned sliver ليبقى ثابتاً. مرّر mismatch بعد التحقق في Feature.
- `BalanceStrip`: مرّر عنواني وقيمتي قبل/بعد؛ `BalanceChange` للعرض فقط ولا يحسب الفرق.
- `AllocationTable`: مرّر `AllocationTableRow` بتاريخ ومصدر وWidget للمتبقي ومحرر المبلغ. Core يرتب من الأقدم؛ تحقق العملة والحدود والتوزيع في Feature/Domain.
- `VariantMatrixEntry`: مرّر `MatrixController` مبنياً من محاور اللون/المقاس وطبقات القيم. استخدم bulk fill في `AppMatrixEditor` لنطاق all ثم row/column/cell؛ لا تنشئ MatrixController موازياً في Feature.

- VariantMatrixEntry: الخلايا غير المتاحة للمتغيرات لا يمكن إعادة تفعيلها من الواجهة (allowEnableDisabledCells=false)، مع اختبار عقد المكوّن المشترك.
