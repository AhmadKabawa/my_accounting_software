# التدقيق الشامل لوحدة المالية — UI/Core وClean Architecture

- **تاريخ التدقيق:** 2026-12-28
- **المستودع:** `AhmadKabawa/my_accounting_software`
- **فرع التقرير:** `docs/audit-pricing-parties-2026-12-27`
- **مرجع الكود:** `main` — `56f4de0e3380e323e059684b2817c32b7b24a958`
- **الفرع قبل هذا التقرير:** يتضمن تقارير Pricing/Parties وPurchasing/Organization وتقارير تدقيق أخرى؛ أُضيف هذا الملف دون تغيير تلك الملفات.
- **طبيعة العمل:** فحص ساكن للمصدر، سجل الشاشات، Briefs، قواعد المعمارية، الاختبارات، ووثائق Backend المتاحة.

> هذا التقرير لا يعني تشغيل Flutter Analyze أو اختبارات Flutter أو CI. لم أشغّل التطبيق، ولم أختبر REST/RPC/RLS أو قاعدة Supabase مباشرة. لا أستنتج نجاح العمليات المالية أو صحة قيودها المحاسبية من مجرد وجود كود استدعاء.

## 1. نطاق التدقيق

المالية هنا ليست صفحة واحدة. راجعت الوحدة على مستوى المسارات والمكونات والتبعيات، وشملت:

1. **نظرة المالية والتنقل والصلاحيات**.
2. **الحسابات النقدية والبنكية:** البنوك، حسابات البنوك، الصناديق، عملات الصناديق، الحسابات المالية.
3. **البيانات المرجعية المالية:** فئات المصروفات وأسباب الدفع.
4. **العملات وأسعار الصرف:** راجعتها بسبب ارتباطها المالي ووجودها في مسارات Finance، مع تسجيل ملكية التنقل في Organization كمسألة مشتركة.
5. **الأرصدة والكشوف والتسويات:** أرصدة الأطراف والحسابات، كشف حساب الطرف، تسويات الأرصدة وعكسها.
6. **المدفوعات والسندات:** القائمة، إنشاء/تعديل المسودة، التفاصيل، الترحيل والعكس والتخصيصات والسلف.
7. **المصروفات:** القائمة، المراجعة، التفاصيل، الإيصالات والعكس.
8. **المصروفات المؤجلة وإعادة تقييم الفترات**.
9. **الرواتب الشهرية** بوصفها شاشة مالية مرتبطة بالموظفين.
10. **المحاسبة المرتبطة بالمالية:** دليل الحسابات وربط الحسابات، بوصفها نطاقاً مجاوراً وليس جزءاً من التدقيق التفصيلي لكل وظائف المحاسبة.

### خارج النطاق التفصيلي
- POS والمطابقة النقدية وإدارة الورديات، باستثناء أثرها في صلاحيات الحسابات النقدية والبنكية.
- المشتريات والمبيعات والمخزون والأطراف كميزات مستقلة؛ أذكر أي ارتباط أو خلل ظاهر فيها فقط.
- تدقيق SQL/ERD شاملاً أو مطابقة كل عمود وقيد ودالة.
- إثبات سلوك قاعدة البيانات الحية أو RLS أو نشر RPC.
- فحص بصري فعلي على متصفح أو جهاز لكل مقاس واتجاه وثيم.

## 2. المسارات والصفحات المفحوصة

| المجال | المسار | نوع الشاشة حسب السجل |
|---|---|---|
| Finance | `/finance` | Module Overview |
| Accounts | `/finance/accounts` | CRUD |
| Banks | `/finance/banks` | CRUD |
| Bank Accounts | `/finance/banks/:id/accounts` | CRUD ضمن نطاق البنك |
| Cashboxes | `/finance/cashboxes` | CRUD |
| Cashbox Currencies | `/finance/cashboxes/:id/currencies` | CRUD ضمن الصندوق |
| Master Data | `/finance/categories-reasons?kind=...` | CRUD يتغير حسب النوع |
| Currencies | `/finance/currencies` | CRUD |
| Exchange Rates | `/finance/exchange-rates` | CRUD |
| Balances | `/finance/balances` | Read-only |
| Statements | `/finance/statements/:partyId` | Read-only ledger/report |
| Balance Adjustments | `/finance/balance-adjustments` | CRUD index |
| Adjustment Detail | `/finance/balance-adjustments/:id` | Detail |
| Payments | `/finance/payments` | Read-only index + actions |
| Payment Editor | `/finance/payments/new` و`/:id` | Composite document / transaction dialog |
| Expenses | `/finance/expenses` | CRUD index / scoped document workflow |
| Expense Review | `/finance/expenses/review` | Read-only review list |
| Expense Detail | `/finance/expenses/:id` | Detail |
| Deferred Expenses | `/finance/deferred-expenses` | CRUD index + transaction operations |
| Revaluation | `/finance/revaluation` | Read-only period index |
| Revaluation Detail | `/finance/revaluation/:period` | Period detail / composite operation |
| Payroll | `/finance/payroll` | Monthly CRUD-like index |
| Payroll Employee | `/finance/payroll?employee=...` | Employee/month detail |
| Accounting — خارج المالية المباشرة | `/accounting/chart`, `/accounting/mapping` | Hierarchy exception |

## 3. الملفات الأساسية التي تمت مراجعتها

### Finance navigation and Core
- `lib/app/features/finance/presentation/finance_overview_screen.dart`
- `lib/app/features/finance/presentation/finance_permissions.dart`
- `lib/app/features/finance/presentation/routing/finance_routes.dart`
- `lib/app/features/finance/presentation/routing/finance_go_routes.dart`

### Accounts, banks, cashboxes and master data
- `lib/app/features/finance/banks/presentation/pages/banks_page.dart`
- `lib/app/features/finance/banks/presentation/banks_list_config.dart`
- `lib/app/features/finance/banks/presentation/bank_access.dart`
- `lib/app/features/finance/banks/presentation/dialogs/bank_editor.dart`
- `lib/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart`
- `lib/app/features/finance/cashboxes/presentation/cashboxes_list_config.dart`
- `lib/app/features/finance/cashboxes/presentation/cashbox_access.dart`
- `lib/app/features/finance/cashboxes/presentation/dialogs/cashbox_editor.dart`
- `lib/app/features/finance/financial_accounts/presentation/pages/financial_accounts_page.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_accounts_list_config.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_account_access.dart`
- `lib/app/features/finance/financial_accounts/presentation/dialogs/financial_account_editor.dart`
- `lib/app/features/finance/categories_reasons/presentation/finance_master.dart`
- `lib/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart`
- `lib/app/features/finance/categories_reasons/domain/finance_master_models.dart`
- `lib/app/features/finance/categories_reasons/domain/finance_master_repository.dart`
- `lib/app/features/finance/categories_reasons/data/finance_master_repository_impl.dart`

### Currencies and FX
- `lib/app/features/finance/currencies/presentation/pages/currencies/currencies_screen.dart`
- `lib/app/features/finance/currencies/presentation/pages/currencies/currencies_list_config.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_screen.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart`
- `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart`

### Balances, statements and adjustments
- `lib/app/features/finance/balances/presentation/balances_page.dart`
- `lib/app/features/finance/balances/domain/balances_repository.dart`
- `lib/app/features/finance/balances/data/balances_repository_impl.dart`
- `lib/app/features/finance/statements/presentation/statement_page.dart`
- `lib/app/features/finance/statements/data/statement_repository.dart`
- `lib/app/features/finance/balance_adjustments/presentation/adjustments_page.dart`
- `lib/app/features/finance/balance_adjustments/presentation/adjustment_detail_page.dart`
- `lib/app/features/finance/balance_adjustments/data/adjustment_repository.dart`

### Payments, expenses and period operations
- `lib/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart`
- `lib/app/features/finance/payments/presentation/pages/payment_editor_screen.dart`
- `lib/app/features/finance/payments/presentation/pages/payment_voucher_detail.dart`
- `lib/app/features/finance/payments/presentation/cubit/payment_vouchers_list_cubit.dart`
- `lib/app/features/finance/payments/domain/payment_vouchers_repository.dart`
- `lib/app/features/finance/payments/data/payment_lookups.dart`
- `lib/app/features/finance/expenses/presentation/expenses_page.dart`
- `lib/app/features/finance/expenses/presentation/expense_review_page.dart`
- `lib/app/features/finance/expenses/presentation/expense_detail_page.dart`
- `lib/app/features/finance/expenses/data/expenses_repository.dart`
- `lib/app/features/finance/deferred_expenses/presentation/deferred_expense_page.dart`
- `lib/app/features/finance/deferred_expenses/data/deferred_expense_remote.dart`
- `lib/app/features/finance/revaluation/presentation/revaluation_page.dart`
- `lib/app/features/finance/revaluation/data/revaluation_remote.dart`
- `lib/app/features/finance/payroll/presentation/payroll_page.dart`
- `lib/app/features/finance/payroll/data/payroll_remote.dart`

### خارج النطاق المباشر، تمت مراجعته بسبب الارتباط
- `lib/app/features/accounting/presentation/accounting_screen.dart`
- `lib/app/features/org/presentation/organization_overview_screen.dart`
- `docs/briefs/module-overview.md`
- `docs/design/specs/ERP_NAVIGATION_REDESIGN_PLAN.md`

