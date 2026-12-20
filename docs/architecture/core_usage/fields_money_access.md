# الأيقونات والأزرار والحقول (الدفعة C) — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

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
- حالة التحقق: `NOT_RUN` (لم يُشغَّل Flutter). انظر [ADR-0005](../ADR/0005-money-type-and-amount-formatter.md).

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
