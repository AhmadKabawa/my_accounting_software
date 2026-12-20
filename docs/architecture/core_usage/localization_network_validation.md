# 7. الترجمة — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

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
- لا تنشئ `app_keys.dart` أو ملفي `app_ar.dart` و`app_en.dart`؛ تفاصيل التسجيل والاختبارات في [LOCALIZATION.md](../LOCALIZATION.md).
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
- سياسة Retry وidempotency، بما فيها السماح بإعادة عمليات الكتابة، موضحة في [قواعد المعمارية §6](../ARCHITECTURE_RULES.md).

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
