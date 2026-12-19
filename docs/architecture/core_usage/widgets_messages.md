# 5. الودجتات المشتركة — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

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
