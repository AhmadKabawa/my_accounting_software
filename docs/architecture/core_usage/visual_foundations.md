# 1. الألوان — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

## 1. الألوان

```dart
final colors = context.ui.theme.colors;             // ColorScheme فقط
final semantic = context.ui.theme.semanticColors;   // success / warning / info / debit / credit

Container(color: colors.surface, child: ...);
AppIcon(AppIcons.check, tone: AppIconTone.success);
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
      const AppText(CommonKeys.save),
      context.ui.spacing.gap(AppSpacing.sm),   // محور المسافة يُستنتج من Row/Column
      AppIcon(AppIcons.add, tone: AppIconTone.primary),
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

- طبق [قواعد التخطيط](../../ui/layout_rules.md): `AppPageBody` يستخدم `AppSpacing.md` لحشوة الصفحة، `FormSection` و`FormFieldRow` يستخدمان `smMd` للحقول، وبين الأقسام `mdLg`. لا تضف حشوة أخرى إذا كانت الصفحة أو البطاقة تملكها. أحجام الحقول وصفوفها والقوالب الجديدة مذكورة في المرجع نفسه.
