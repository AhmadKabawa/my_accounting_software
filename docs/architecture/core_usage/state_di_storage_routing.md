# 10. State management وEffects — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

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
- اتبع سياسة تخزين Tokens في [قواعد المعمارية §6](../ARCHITECTURE_RULES.md).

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
