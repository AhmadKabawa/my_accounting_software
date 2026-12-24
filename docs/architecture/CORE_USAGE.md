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
| محرر كيان موحد | `EntityEditor` / `EntityEditorConfig`؛ للـ CRUD الحالي `CrudEditorDialog` (محوّل توافق) | `widgets/entity_editor/entity_editor.dart` |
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


**قواعد الواجهة الملزمة:** [اختيار الشاشة](../ui/screen_type_decision.md) · [التخطيط والمسافات](../ui/layout_rules.md) · [المحرر](../ui/editors.md) · [منتقي الكيان](../ui/entity_picker.md) · [وصفة CRUD](../ui/new_crud_feature_recipe.md).
## 1. الألوان
[اقرأ القسم](core_usage/visual_foundations.md)
## 2. النصوص
[اقرأ القسم](core_usage/visual_foundations.md)
## 3. المسافات والأبعاد
[اقرأ القسم](core_usage/visual_foundations.md)
## 4. التخطيط المتجاوب
[اقرأ القسم](core_usage/visual_foundations.md)
## 5. الودجتات المشتركة
[اقرأ القسم](core_usage/widgets_messages.md)
## 6. الرسائل
[اقرأ القسم](core_usage/widgets_messages.md)
## 7. الترجمة
[اقرأ القسم](core_usage/localization_network_validation.md)
## 8. الشبكة والأخطاء
[اقرأ القسم](core_usage/localization_network_validation.md)
## 9. الإعدادات والتحقق من المدخلات
[اقرأ القسم](core_usage/localization_network_validation.md)
## 10. State management وEffects
[اقرأ القسم](core_usage/state_di_storage_routing.md)
### Quick Create
[اقرأ القسم](core_usage/state_di_storage_routing.md)
### قائمة قراءة فقط بلا مسار إنشاء
[اقرأ القسم](core_usage/state_di_storage_routing.md)
## 11. DI
[اقرأ القسم](core_usage/state_di_storage_routing.md)
## 12. التخزين
[اقرأ القسم](core_usage/state_di_storage_routing.md)
## 13. التنقل والصلاحيات
[اقرأ القسم](core_usage/state_di_storage_routing.md)
## 14. قاعدة ما قبل الإنشاء
[اقرأ القسم](core_usage/state_di_storage_routing.md)
## الأيقونات والأزرار والحقول (الدفعة C)
[اقرأ القسم](core_usage/fields_money_access.md)
## المبالغ المالية (Money وAmountFormatter)
[اقرأ القسم](core_usage/fields_money_access.md)
## رسائل تعيش بعد انتقال الصفحة
[اقرأ القسم](core_usage/fields_money_access.md)
## Cubit بأثر تنقل
[اقرأ القسم](core_usage/fields_money_access.md)
## الصلاحيات والوصول (C47)
[اقرأ القسم](core_usage/fields_money_access.md)
## تحديث — استخدام القشرة والقوالب (2026-11-18)
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## استخدام AUTH-04 — 2026-11-20
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## متابعة الاستخدام — 2026-11-19
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## تحديث الاستخدام — AppBadge وحارس التنقل (2026-11-19)
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## أمثلة استخدام Catalog UI — 2026-11-19
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## تحديث استخدام مكونات Catalog UI — مراجعة الجودة
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## تحديث استخدام Catalog UI — إصلاحات المراجعة 2026-11-19
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## AUTH-01: الدخول باسم المستخدم (قرار-66)
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## AUTH-03: اختيار الفرع (قرار-67)
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## AppValidator: pattern وhttpUrl
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## الشريط الجانبي: عناصر فرعية
[اقرأ القسم](core_usage/shell_auth_catalog.md)
## AppDataTable: الشكل
[اقرأ القسم](core_usage/lists_and_crud.md)
## اختيار اللون وتسميات الألوان ونغمات الأيقونات
[اقرأ القسم](core_usage/lists_and_crud.md)
## نمط شاشة قائمة (SaaS)
[اقرأ القسم](core_usage/lists_and_crud.md)
## CRUD list-page composition
[اقرأ القسم](core_usage/lists_and_crud.md)
## Paged CRUD list cubit
[اقرأ القسم](core_usage/lists_and_crud.md)
## CRUD lists: selection, bulk actions and confirmations
[اقرأ القسم](core_usage/lists_and_crud.md)
### Per-row delete explanations and optional grids
[اقرأ القسم](core_usage/lists_and_crud.md)
## Date-only values and picker (2026-11-28)
[اقرأ القسم](core_usage/matrix_date_scan.md)
## AppMatrixEditor (شبكة التقاطع)
[اقرأ القسم](core_usage/matrix_date_scan.md)
## AppCollapsible
[اقرأ القسم](core_usage/matrix_date_scan.md)
## AppScanInput (keyboard-wedge barcode input)
[اقرأ القسم](core_usage/matrix_date_scan.md)
## 15. الطباعة
[اقرأ القسم](core_usage/printing_picker_documents.md)
## CAT-02 barcode label printing follow-up
[اقرأ القسم](core_usage/printing_picker_documents.md)
## اختيار كيان عام خارج CatalogLookupKind
[اقرأ القسم](core_usage/printing_picker_documents.md)
## V2 Intake B — document and allocation widgets
[اقرأ القسم](core_usage/printing_picker_documents.md)


- Task panels: compose `WorkPanelHost` and `WorkPanelShell` with a typed `WorkPanelController`; see [WorkPanel](../ui/work_panel.md).


## Module overview pages
Use `AppModuleOverviewTemplate` and `AppModuleOverviewCard` for a grouped, searchable module landing page. Keep localized labels, route callbacks, permissions and data in the owning feature. A custom `cardBuilder` is only for verified feature-specific content; see [module overview contract](../ui/module_overview.md).
