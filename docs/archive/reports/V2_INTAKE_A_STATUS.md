# حالة تنفيذ مسار إدخال البضاعة — A

> **تحديث Backend 2026-12-19 (الحالة الحالية، والسجل أدناه تاريخي):** A-76 وB-75 مطبّقان + مختبَران SQL مُحاكى، REST/JWT غير متحقق. نطاق الأرصدة/دلالة sign أصبحا موثقين؛ كود A6/A7 لم يُنفَّذ في هذا التوثيق، ولا ترفع إخفاء restricted totals قبل تحقق JWT/RLS. A3 يحتاج نقل الحفظ المرحلي إلى save_party_role وإضافة ERP33 وحفظ النسختين. راجع [سجل الدفعة](../../backend/applied_migrations/2026-12-19/README.md) والمواصفات المحدّثة.

**الفرع:** `feat/v2-intake-a`  
**الأساس:** `vscode`  
**تاريخ البدء:** 2026-12-18  
**آخر تحديث:** 2026-12-19  
**الحالة:** A0–A2 اجتازتا CI؛ A3 نُفّذ الكود ويجري تصحيح/تحقق CI؛ A4 أضيفت البنوك والصناديق والحسابات المالية؛ التحقق الكامل CI معلق.

## 1. حدود المسار

يمتلك A: `system_settings` و`org` و`parties` و`accounting`، ووحدات `finance/banks` و`cashboxes` و`financial_accounts` و`categories` و`payment_reasons` و`balances` و`statements` و`balance_adjustments`.

لا تعديل لأي مسار مملوك لـB: `purchasing` و`inventory` و`finance/payments` و`finance/opening_balances`. لا تعديل للكتالوج أو التسعير أو العملات أو أسعار الصرف. تم العثور لاحقاً على فرع `feat/v2-intake-b` وملف حالته؛ تمت قراءة حالته قبل أي انتقال إلى مرحلة لاحقة. B1 اجتاز CI وB2/B3 قيد عمل الطرف الآخر بحسب آخر قراءة؛ تبقى ملكية ملفات B منفصلة.

## 2. مراجع مقروءة على vscode
- [تحليل الشاشات المتبقية في المسارين A وB]( https://github.com/AhmadKabawa/my_accounting_software/blob/feat/finance-module-foundation/docs/implementation/REMAINING_SCREENS_A_B.md ) — شرح الواجهات والتبويبات والمحررات والاعتماديات المتبقية.

- `AGENTS.md` و`CLAUDE.md`.
- `docs/architecture/ARCHITECTURE_RULES.md` و`CORE_MAP.md` و`CORE_USAGE.md` و`FEATURE_CHECKLIST.md` و`FEATURE_TEMPLATE.md` و`KNOWN_PITFALLS.md` و`LOCALIZATION.md` و`QUICK_CREATE_CONTRACT.md` و`SECURITY_DECISIONS.md`.
- ADR-0004؛ لم يوجد ملفان بالمسارين المتوقعين `ADR/0007-quick-create-launcher.md` و`ADR/0008-quick-create-entity-picker.md` (NOT_FOUND). العقد الحالي موجود في QUICK_CREATE_CONTRACT.md ويشير إلى ADR-quick-create-unified.
- `docs/design/SCREEN_BUILD_PLAYBOOK.md` و`docs/design/README.md`.
- `docs/product/V1_SCOPE.md` و`V2_SCOPE.md`، و`docs/OPEN_DECISIONS.md`.
- `docs/backend/DATA_MODEL.md` و`SUPABASE_API_INTEGRATION.md` و`GET_MY_ACCESS.md) و`BACKEND_REQUESTS.md`.
- سيناريوهات `02_structure_settings` و`04_parties` و`06_purchasing` و`08_finance` و`09_accounting_reports` وملحقات `A1` و`A2` و`A3` و`A4`.
- `ERP_Screen_Navigation_Map.md` و`ERP_System_Dependency_Map.md) وملفات خطة المكوّنات ذات الصلة.
- ملاحظة مسار: مرجع القاعدة الرسمي على الفرع هو `docs/backend/DATA_MODEL.md` وليس `docs/architecture/DATA_MODEL.md`.

## 3. مصفوفة الخلفية الأولية

**دلالة الحالة:** «مكتوب» = موثق في مستند؛ «مطبّق بحسب اللقطة» = DATA_MODEL المستخرج من قاعدة الاختبار في 2026-12-02 يصف الكائن ككائن حي/موجود؛ «متحقّق» لا يُمنح هنا لأي كائن لأن لا REST/JWT أو تحقق حي جديد نُفّذ في هذه المهمة. هذه المصفوفة ليست إثباتاً مستقلاً للقاعدة الحية الحالية.

| الكائن | الأعمدة/العقد والقيود الفعلية الموثقة | صلاحية RLS/الدالة | الحالة |
|---|---|---|---|
| branches | id, code, name, address, phone, is_active؛ UNIQUE(code) | قراءة branch(branches.id)، كتابة org.manage | مكتوب + مطبّق بحسب لقطة 02-12؛ REST/JWT غير متحقق |
| warehouses | branch_id nullable, code, name, warehouse_type default GENERAL, is_sellable, is_online_fulfillment, address, is_active؛ FK branches؛ UNIQUE(code) | read can_access_warehouse(id)، write org.manage | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| parties | code, party_type, name, phone, whatsapp, email, address, is_active؛ UNIQUE(code)؛ طرف موحد | parties.view / parties.manage | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| suppliers | party_id, company_name, supplier_code, payment_terms_days default 0, default_currency_id, is_active؛ FK parties/currencies؛ UNIQUE(party_id), UNIQUE(supplier_code)؛ payment_terms_days >= 0 | parties.view أو purchasing.view أو accounting.view للقراءة؛ parties.manage أو purchasing.create للكتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| customers | party_id, customer_code, credit_limit, credit_limit_currency_id, default_price_list_id, is_active؛ FK parties/currencies/price_lists؛ UNIQUE(customer_code), UNIQUE(party_id)؛ الحد غير سالب ويتطلب عملة عند وجوده | parties.view/sales.view/sales.create/accounting.view؛ parties.manage للكتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| customer_addresses | customer_id, label, city, address NOT NULL, phone, is_default؛ FK cascade؛ فهرس فريد جزئي لعنوان افتراضي واحد لكل زبون | قراءة عبر وجود customer؛ parties.manage للكتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| supplier_notes | supplier_id, purchase_invoice_id, type, note, status default OPEN, created_by, created_at, resolved_at؛ CHECK يطابق RESOLVED مع resolved_at غير NULL | purchasing.view/parties.view قراءة؛ purchasing.create/parties.manage كتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| banks | name, code, is_active؛ UNIQUE(code) | القراءة true؛ finance.manage أو masterdata.manage كتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| bank_accounts | bank_id, branch_id, currency_id, account_name, account_number, is_active؛ FK banks/branches/currencies؛ UNIQUE(bank_id, account_number) | finance.view/finance.manage/finance.payments/accounting.view/pos.session/pos.manage/reconcile.cash/sales.post مع نطاق الفرع؛ finance.manage كتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| cashboxes | branch_id, name, code, is_active؛ FK branches؛ UNIQUE(code) | مجموعة صلاحيات القراءة المالية/المحاسبية/POS مع can_access_branch؛ finance.manage أو pos.manage للكتابة مع operate | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| cashbox_accounts | cashbox_id, currency_id, is_active؛ FK cashboxes/currencies؛ UNIQUE(cashbox_id,currency_id) | القراءة عبر cashbox؛ finance.manage أو pos.manage مع تشغيل فرع الصندوق | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| financial_accounts | name, type, currency_id, branch_id, cashbox_account_id, bank_account_id, gl_account_id, is_active؛ مصدر واحد CASH أو BANK؛ UNIQUE لكل source FK؛ financial_account_guard | finance.view/finance.manage/finance.payments/accounting.view/POS/reconcile/sales مع نطاق الفرع؛ finance.manage كتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| expense_categories | name, code, gl_account_id, is_active؛ UNIQUE(code)، FK gl_accounts | القراءة true؛ accounting.manage أو finance.manage كتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| payment_reasons | code, name, applies_to, payment_type, gl_account_id, is_active؛ UNIQUE(code)؛ CHECK لأنواع payment_type | القراءة true؛ accounting.manage أو finance.manage كتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| gl_accounts (دليل الحسابات) | parent_id, code, name, account_type, normal_balance, is_postable, is_system, is_active؛ UNIQUE(code)؛ FK ذاتي؛ منع parent_id=self؛ guard | القراءة بحسب accounting.view/accounting.manage/finance.view/finance.manage؛ الكتابة accounting.manage | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| gl_account_mappings | mapping_key, branch_id nullable, gl_account_id؛ FK؛ UNIQUE NULLS NOT DISTINCT(mapping_key,branch_id) | accounting.view/accounting.manage/finance.view/finance.manage قراءة؛ accounting.manage كتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| journal_entries | entry_number, entry_date, fiscal_period_id, branch_id, description, source_type/source_id, status, reversal_of_id, created/posted metadata؛ UNIQUE(entry_number)، قيد مصدر واحد، عكس واحد، حماية POSTED وERP16 | accounting.view/manage/post للقراءة ضمن الفرع؛ accounting.manage أو accounting.post للكتابة ضمن operate | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| journal_entry_lines | journal_entry_id, gl_account_id, party_id, currency_id, debit/credit, exchange_rate, debit_base/credit_base, description؛ CHECK مبالغ موجبة/أحادية الجانب وسعر موجب | القراءة عبر journal entry؛ accounting.manage/accounting.post للكتابة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| fiscal_periods | name, start_date, end_date, status default OPEN, closed_by/closed_at؛ UNIQUE(start_date,end_date)، CHECK start_date <= end_date، fiscal_period_guard | accounting.view/manage/finance.view/finance.manage قراءة؛ accounting.manage كتابة | مكتوب + مطبّق بحسب اللقطة؛ RPC إدارة الفترات تحتاج مطابقة عقدها قبل أي تحرير |
| v_party_balances | party_id/name/type, customer/supplier flags, currency_id/code, total_debit/credit, balance, last_entry_date؛ invoker | RLS للجداول المصدر؛ صلاحيات الأطراف/المالية/المحاسبة بحسب السيناريو | مكتوب + View في اللقطة؛ REST/JWT غير متحقق |
| v_open_documents | doc_type/id/number, branch, party, currency, dates, total/paid/remaining, payment_status, days_overdue؛ لا تخصم المرتجعات (N-06) | invoker؛ صلاحيات مصادره | مكتوب + View في اللقطة؛ REST/JWT غير متحقق |
| party_ledger_entries | party_id, currency_id, entry_date, entry_type, debit, credit, source_type/id؛ CHECK طرف واحد موجب؛ append-only | parties.view/accounting.view/finance.view/reports.view قراءة؛ لا كتابة مباشرة | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| list_party_advances | يعيد allocations للسلف المتبقية بترتيب payment_date ثم id، مع العملة والفرع والمبلغ الأصلي/المستخدم/المتبقي | finance.payments أو finance.view أو accounting.view أو parties.view، مع نطاق فروع القراءة | موثق كـ Stable في DATA_MODEL؛ REST/JWT غير متحقق |
| apply_advance | party + currency + allocations JSON؛ إما sale_id أو purchase_invoice_id دون خلط؛ الأقدم أولاً؛ ذري، بلا حركة نقدية | finance.payments + صلاحية تشغيل فرع الفواتير؛ ERP16/22/18/10/08/13 | موثق ومذكور مطبق في سجل s2؛ REST/JWT غير متحقق |
| balance_adjustments | adjustment_number, party_id, currency_id, side, amount, reason_id, adjustment_date, status, reversal_of_id, metadata؛ amount > 0، UNIQUE(number)، عكس واحد، reason_guard('ADJUSTMENT')، حماية POSTED | accounting.view/parties.view/balance.adjust/finance.view قراءة؛ balance.adjust كتابة؛ الترحيل والعكس RPC فقط | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| settings | scope_type, branch_id, user_id, setting_key, value_text, updated_by؛ CHECK تطابق أعمدة النطاق؛ unique partial لكل نطاق/مفتاح | GLOBAL للجميع، BRANCH عبر can_access_branch، USER لصاحبه، settings.manage؛ الكتابة settings.manage أو صاحب USER | مكتوب + مطبّق بحسب اللقطة؛ REST/JWT غير متحقق |
| opening_readiness | RPC بلا معاملات ترجع jsonb؛ صلاحيتها accounting.manage أو accounting.view وفق S68/S68 في السيناريو | accounting.manage/accounting.view | موثقة كدالة في DATA_MODEL/API؛ تفاصيل JSON وعقد REST/JWT غير متحققين |

### الربط المحاسبي الموثق

الربوط العامة الـ24 في DATA_MODEL §7: AP_SUPPLIERS→2101، AR_CUSTOMERS→1201، CASH_OVER→4202، CASH_SHORT→6110، COGS→5101، CUSTOMER_ADVANCES→2102، EMPLOYEE_ADVANCES→1203، FX_GAIN→4201، FX_LOSS→6108، INVENTORY→1301، INVENTORY_ADJUSTMENT→5102، INVENTORY_IN_TRANSIT→1302، OPENING_BALANCE_EQUITY→3104، OWNER_CAPITAL→3101، OWNER_DRAWINGS→3102، RETAINED_EARNINGS→3103، ROUNDING_DIFF→6109، SALARIES_PAYABLE→2103، SALES_DISCOUNT→4103، SALES_RETURNS→4102، SALES_REVENUE→4101، SUPPLIER_ADVANCES→1202، TAX_INPUT→1401، TAX_OUTPUT→2201. غياب المفتاح يؤدي ERP22 حسب الوثيقة. يجب التحقق من الحسابات المرتبطة وقابليتها للترحيل والتفعيل قبل بناء محرر الربط.

### الإعدادات المعروفة

لقطة DATA_MODEL §7 وS78 تسجل: NEGATIVE_STOCK_POLICY=BLOCK، COST_METHOD=LAST، REQUIRE_COST_ON_SALE=N، DISCOUNT_MAX_PERCENT=10، TIMEZONE=Asia/Damascus. COST_METHOD أساس تسعير لا حساب ربح. DISCOUNT_MAX_PERCENT للعرض فقط ويُعدّل عبر set_discount_cap في مسار البيع. لا نفترض قيم ENUM/قواعد إضافية. REQUIRE_COST_ON_SALE=Y يبقى محجوباً ما لم يثبت اكتمال opening_readiness؛ إن لم يُثبت العقد أو الإتاحة يبقى الإجراء معطلاً.

## 4. جرد Core الأولي

| المكوّن المطلوب | نتيجة البحث في CORE_MAP ومجلد widgets |
|---|---|
| TreeView | لم يظهر في CORE_MAP ولم يظهر مجلد/مكوّن مطابق في widgets؛ غير موجود بحسب الفهرس والشجرة الحالية |
| PeriodPicker | لم يظهر في CORE_MAP أو widgets؛ غير موجود بحسب الفهرس والشجرة الحالية |
| AppStepper | موجود: `app_stepper/`، مؤشر خطوات للمعالجات؛ الشاشة/Cubit يملكان الحالة |
| AppDataTable | موجود: `app_data_table/`؛ ثلاث تمثيلات حسب عرض الحاوية، فرز وترقيم من الخادم |
| FormPageTemplate | موجود ضمن `app_page_template/` |
| AppFormDialog | موجود: `app_form_dialog/` + `showAppFormDialog` |
| SearchableDropdown | موجود: `app_searchable_dropdown/` |
| AppRowActions | موجود: `app_row_actions/` |
| SecretReveal | لم يظهر في CORE_MAP أو مجلد widgets؛ غير موجود بحسب الفهرس والشجرة الحالية |

لم يُنشأ مكوّن Core في A0. TreeView وPeriodPicker يُدرسان عند A6/A7 وفق قاعدة فجوة Core، ولا يُنشأ SecretReveal إلا إذا أثبتت حقول سرية فعلية حاجة مستقلة له.

## 5. الهيكل والمسارات والتنقل

على `vscode` مجلدات Features الحالية: access, auth, catalog, finance, home, on_boarding, pricing, print_templates, profile, splash. لم تظهر Features `system_settings` أو `org` أو `parties` أو `accounting` ولا routes الخاصة بها. الموجود في finance حالياً: currencies وexchange_rates وpresentation وshared فقط. هذا يعني أن مسارات A المطلوبة لا يمكن استيرادها بعد وفق ADR-0004. تُضاف routes داخل ملفات ميزات A عند بنائها، وتُسجل في AppRouter/route registry وDI والتنقل وفق البنية الفعلية؛ أي روابط إلى B أو غيرها تبقى نصاً بلا رابط حتى وجود ملف routes على vscode. يلزم تدقيق ملف تسجيل المسارات وDI بدقة قبل أول commit كود.

المسارات المقترحة حسب العقد المقدم: /settings/system؛ /org/branches و/org/branches/:id؛ /parties/suppliers و/new و/:id؛ /parties/customers و/new و/:id؛ /finance/banks؛ /finance/cashboxes؛ /finance/accounts؛ /finance/categories-reasons؛ /accounting/chart؛ /accounting/mapping؛ /accounting/journal و/:id؛ /accounting/periods؛ /finance/balances؛ /finance/statements/:partyId؛ /finance/balance-adjustments و/new و/:id. إذا تعارضت مع route_registry الفعلية يُتبع نمط المشروع وتوثق الفروقات.

## 6. سجل المرحلة

### A0 — الاكتشاف والتوثيق

- **المنجز:** إنشاء الفرع؛ قراءة المراجع الأساسية المذكورة أعلاه؛ بناء المصفوفة الأولية؛ جرد Core؛ تحديد غياب ميزات A وroutes؛ تحديد الفجوات بين توثيق القاعدة والتحقق REST/JWT؛ إضافة قرارات I-01 إلى I-16 إلى OPEN_DECISIONS (مطلوب في نفس PR).
- **الملفات:** `docs/archive/reports/V2_INTAKE_A_STATUS.md`، `docs/OPEN_DECISIONS.md`.
- **الاختبارات:** لا اختبارات Dart؛ مرحلة توثيق فقط. CI الخاص بالـPR مطلوب بعد الدفع. لا Flutter/Dart/Supabase محلياً.
- **SHA:** يُحدّث بعد إنشاء commit.
- **CI:** FAIL في run #12871 المرتبط بـSHA `a4f683392d236eceb40650f8636bbae9067f8ee7`؛ Analyze وshards 0/2/4 ناجحة، وshards 1/3 وCI gate فاشلة. لا يوجد run أخضر.
- **طلبات Backend:** لا طلب جديد في A0. تُسجل B-xx عند إثبات غياب كائن مطلوب أثناء مرحلة تنفيذه.
- **روابط معلّقة:** كل انتقال من A إلى ميزات B، وكذلك روابط A غير المنشأة حتى وجود route file معتمد.
- **قرارات اتخذت:** DATA_MODEL.md في docs/backend هو مرجع البيانات؛ snapshot بتاريخ 2026-12-02 دليل مكتوب/مطبّق بحسب الوثيقة لا تحقق REST/JWT؛ لا إنشاء بديل مكوّن Core في A0؛ لا اعتبار غياب مجلد Feature دليلاً على غياب كل كائن خلفي.
- **NOT_VERIFIED:** القاعدة الحية بعد 2026-12-02؛ REST/JWT/RLS؛ صلاحيات الأدوار السبعة؛ opening_readiness response؛ تفاصيل RPC الفترات؛ جميع اختبارات الواجهة/المقاسات؛ حالات الفشل الجزئي؛ صحة بيانات القيم المعدودة مقابل live CHECK.
- **اختبارات القبول المتبقية للمالك:** اختبار JWT للأدوار السبعة؛ رفض ERP16 لكل مورد كتابة؛ RLS نطاق الفروع؛ الفترة المغلقة ERP08/ERP13؛ العكس؛ مطابقة الدفتر والأرصدة؛ قبول الواجهات بصرياً على 360/600/900/1200 وRTL/LTR وفاتح/داكن.
- **المرحلة التالية:** A1 محجوبة حتى إصلاح فشل CI الأساسي خارج ملكية A وظهور run أخضر؛ تمت قراءة حالة B بتاريخ 2026-12-18.

## 7. قائمة بوابات القبول المتبقية للمالك (تتكرر وتتحدث لكل مرحلة)

1. JWT بالأدوار السبعة على القراءة والكتابة والرفض ERP16.
2. رفض كل مورد كتابة خارج الصلاحية ونطاق الفرع.
3. اختبار فترة مغلقة ERP08/ERP13 لكل مسار ترحيل ذي صلة.
4. اختبار العكس بمستند معاكس وعدم تعديل/حذف POSTED.
5. مطابقة أرصدة الأطراف والقيود والمجاميع مع مصادرها.
6. اختبار opening_readiness قبل تفعيل REQUIRE_COST_ON_SALE.
7. اعتماد بصري Responsive/RTL/LTR/Light/Dark.

## 8. تحديث الجلسة — تشخيص بوابة CI (2026-12-18)

### نتيجة A0 على PR #249

- **SHA المختبَر:** `a4f683392d236eceb40650f8636bbae9067f8ee7`.
- **Flutter CI run #12871:** https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50412512133 — FAIL.
- Analyze: SUCCESS.
- Shards 0/5 و2/5 و4/5: SUCCESS.
- Shards 1/5 و3/5: FAILURE.
- CI gate: FAILURE.
- لا توجد تغييرات Dart في PR؛ الملفات المعدّلة فقط `docs/OPEN_DECISIONS.md` و`docs/archive/reports/V2_INTAKE_A_STATUS.md`.

### نص الفشل

1. Shard 1:
   - `ui_quality_gate_test.dart / P-06`: ملفات تتجاوز حد الأسطر:
     - `finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart` (399).
     - `finance/currencies/presentation/dialogs/currency_editor_dialog.dart` (306).
     - `catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart` (313).
   - `crud_screens_use_engine_test.dart`: `finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart` تجاوز 250 سطراً.
2. Shard 3:
   - `catalog_lookup_kind_consistency_test.dart`: اختبار إسقاط kind يتوقع أن تكون brands/categories/tags في فرع slug واحد، لكن تنسيق switch في الملف لا يطابق النص الذي يفحصه الاختبار.

### إثبات أن المشكلة سابقة للفرع

- `vscode` عند SHA `fc8f2d9ba450d849842f5a1b58160ef0b8be990f` لديه Flutter CI run #12702: https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50404327865 — FAIL.
- على التشغيل الأساسي نفسه، shard 1 وshard 3 فشلتا في الاختبارات نفسها. هذه ليست regression أدخلها PR #249.
- مقارنة الفرعين تؤكد أن A متقدم باثنين من commits فقط، ولا توجد تغييرات Dart في PR.

### قراءة حالة الطرف B

- الفرع: `feat/v2-intake-b`.
- رأس الفرع عند الفحص: `45421befcbb7946032af42cfb889fdccb840dd8e`.
- ملف الحالة: `docs/archive/reports/V2_INTAKE_B_STATUS.md`.
- B0 يذكر فشل CI مماثلاً على الأساس نفسه، ويؤكد أن ملفات الفشل خارج ملكية B أيضاً. لم تُعدّل ملفات B ولم يُدفع أي commit إلى فرعه.

### القرار والقيود

- لا يمكن إصلاح أخطاء CI ضمن A دون تعديل ملفات العملات أو أسعار الصرف أو الكتالوج أو التسعير، وهي ملفات ممنوعة صراحةً في تقسيم الملكية.
- لم أعدّل `vscode` أو workflow أو أي ملف Dart، ولم أتجاوز CI.
- A1 وما بعده متوقفة حتى يصلح مالك الملفات المشتركة/المحظورة فشل الأساس ويصبح CI أخضر.
- لا توجد طلبات Backend جديدة من هذا التشخيص.
- الروابط المعلقة كما هي؛ لا يمكن ربط routes B قبل ظهورها في `vscode`.
- اختبارات قبول المالك تبقى NOT_VERIFIED: JWT للأدوار السبعة، ERP16، RLS الفروع، الفترات المغلقة، العكس، مطابقة الأرصدة والقيود، والقبول البصري على المقاسات والاتجاهات والثيمات.

## 9. بدء A1 — system_settings / ADM-06 (2026-12-19)

### النطاق المثبت من المراجع
- المفاتيح: `NEGATIVE_STOCK_POLICY`, `COST_METHOD`, `REQUIRE_COST_ON_SALE`, `DISCOUNT_MAX_PERCENT`, `TIMEZONE`.
- النطاقات: GLOBAL / BRANCH / USER؛ أولوية القيمة الفعلية USER ثم BRANCH ثم GLOBAL عبر `erp.get_setting(key, branch, user)`.
- الصلاحية: `settings.manage`؛ لا تُعد إخفاءات الواجهة بديلاً عن RLS.
- `DISCOUNT_MAX_PERCENT` للعرض فقط؛ تغيير سقف الخصم من مسار `set_discount_cap`.
- `REQUIRE_COST_ON_SALE=Y` محجوب حتى اكتمال `opening_readiness()`، ويظل fail-closed عند تعذر التحقق.

### توثيق A1 المنجز
- أضيف `docs/implementation/v2_intake_a/system_settings_field_coverage.md`.
- أضيف `docs/implementation/v2_intake_a/system_settings_integration_impact.md`.
- تم تثبيت حدود الأعمدة وقيود النطاق والفهارس الجزئية وسياسات RLS من DATA_MODEL.
- لم تُخترع خيارات لقيم NEGATIVE_STOCK_POLICY أو COST_METHOD أو TIMEZONE؛ DATA_MODEL يذكر القيم الحالية فقط ولا يوثق قوائم بدائلها.
- شكل JSON لـ `opening_readiness()` غير موثق في DATA_MODEL/API؛ لذلك لا يجوز افتراض مفتاح `ready` أو تفسير قيم غير معروفة على أنها اكتمال.

### حالة التنفيذ
- **A1: تم تنفيذ طبقة البيانات والمستودع وCubit والشاشة والربط والاختبارات؛ اجتاز SHA `9a7cdb5` CI الكامل.**
- لا تعديل على ملفات B أو قاعدة البيانات أو migrations أو dependencies.
- إصلاح أساس CI اجتاز run #12927 على SHA `7d979f7`؛ نُقلت إصلاحاته إلى فرع A فقط.


## 12. بوابة A1 الخضراء — 2026-12-19

- **الحالة:** A1 (system_settings / ADM-06) اجتازت بوابة CI الرسمية على الرأس السابق.
- **SHA المختبَر:** `9a7cdb501f59d7f7d9cf263ffbee27de4d5f039a`.
- **Flutter CI run #13060:** https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50426827024 — SUCCESS.
- Analyze: SUCCESS.
- Full tests shard 0/5 و1/5 و2/5 و3/5 و4/5: SUCCESS.
- CI gate: SUCCESS.
- Targeted test: SKIPPED (متوقع؛ ليس بديلاً عن shards).
- لا توجد تغييرات قاعدة أو migrations أو dependencies أو workflow. لم يُدمج PR #249 ولم يتغير `vscode`.
- **حدود الإثبات:** نجاح CI يثبت التحليل والاختبارات الآلية فقط؛ لا يثبت REST/PostgREST أو JWT/RLS أو صحة الأدوار السبعة أو عقد `opening_readiness()` الحي. يبقى REQUIRE_COST_ON_SALE=Y محجوباً fail-closed.

### مراجعة A1 بعد CI
- تم فحص Repository وRemote Data Source وCubit وScreen وDraft model.
- تحرير الإعدادات محصور بالمفتاح REQUIRE_COST_ON_SALE وبالقيم N/Y؛ المفاتيح الأخرى للعرض فقط لغياب مجموعات قيم بديلة موثقة.
- `opening_readiness()` يُستدعى لكن لا يُفسّر؛ لا يجوز اعتباره إثبات جاهزية. يظل تفعيل Y مرفوضاً في Repository حتى توثيق العقد واختباره.
- حفظ الإعداد عبر PostgREST يستخدم قراءة ثم PATCH/POST؛ القيد الفريد في قاعدة البيانات هو الحارس النهائي عند التزامن. لم يُجر اختبار تنافس REST فعلي.
- لا يمكن إعلان قبول A1 تشغيلياً قبل اختبارات JWT/RLS وقبول المالك المدرجة في §7.

### المرحلة التالية — A2 / org (S04)
- **النطاق:** الفروع والمستودعات فقط (`branches`, `warehouses`) وفق S04 وI-11 وI-16.
- **قبل الكود:** تغطية الحقول والأثر، جرد Core، مراجعة عقد RLS والصلاحيات `org.manage` و`warehouse.central.access` و`can_access_branch/can_access_warehouse`، وقواعد DAMAGED/RETURNS و`is_sellable=false`.
- **القبول:** خادم الترقيم والبحث والفرز حيث ينطبق، فرع ومستودعاته، مستودع مركزي فقط مع الصلاحية، منع الكتابة من دون org.manage، وتلميح إنشاء DAMAGED عند إنشاء فرع.
- لا تُنشأ POS terminals أو cashboxes ضمن A2؛ cashboxes تبقى مرحلة finance منفصلة. لا استيراد من purchasing/inventory.
- لا تبدأ A3 قبل نجاح CI كامل على SHA A2؛ ولا يُدمج أي شيء في `vscode` دون موافقة صريحة.


## 13. تنفيذ A2 — S04 الفروع والمستودعات

- **فرع العمل:** `feat/v2-intake-a`، ضمن PR #249 المسودة، دون دمج إلى `vscode`.
- **التنفيذ:** أضيفت Feature `org` بطبقات domain/data/presentation، Repository، Cubit، DI، route، وترجمة ar/en.
- **API:** branches وwarehouses عبر PostgREST؛ بحث debounce 300ms، Pagination خادمي 25، وترتيب ثابت بخطوة id.
- **الكتابة:** إنشاء فرع/مستودع وتفعيل/تعطيل. route محمي بـ`org.manage`، وعمليات الكتابة ما زالت خاضعة لـRLS.
- **المركزي:** لا يظهر إلا وفق `warehouse.central.access` من AccessCubit، ويُنشأ بلا branch_id.
- **RETURNS/DAMAGED:** النموذج يفرض `is_sellable=false` حتى لو حاولت الواجهة إرسال true.
- **اختبار نطاقي:** قيود نوع المستودع المركزي وغير القابل للبيع.

### النواقص وحدود الإثبات في A2
- لم يكتمل بعد معالج إنشاء DAMAGED المرتبط بإنشاء الفرع؛ تظهر توصية فقط.
- المستودعات مجمعة بعناوين الفروع في تبويبها وفق بيانات الصفحة الحالية، وليست شجرة كاملة متداخلة داخل كل فرع.
- تحرير بيانات الاسم والعنوان والهاتف والرمز بعد الإنشاء غير متاح؛ سيناريو S04 يذكر مفاتيح التفعيل/التعطيل، لكن يلزم تأكيد نطاق التعديل إن كان مطلوباً.
- لا REST/JWT/RLS حي ولا اختبار بأدوار حقيقية. نجاح CI لا يثبت سياسات قاعدة البيانات.
- لا SQL أو migrations أو dependencies أو workflow. لا تعديلات على ملكية B.
- **التحقق:** CI لآخر SHA A2 مطلوب قبل إعلان المرحلة خضراء أو بدء A3.


## 14. مراجعة الاستمرارية وتصحيح A1/A2 — 2026-12-19

- بداية الجلسة: PR #249 Draft، رأس `642bd9eb4e039cf035616c9e78a2f240bb3c266e`، الأساس `fc8f2d9ba450d849842f5a1b58160ef0b8be990f`؛ ahead 81, behind 0. [Run 50431347838](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50431347838) ناجح مع Analyze وكل shards الخمسة وCI gate.
- راجعت ملف B: B1 أخضر، B2/B3 قيد التنفيذ؛ طلباته B-70..73؛ لا استيراد أو كتابة على B.
- نتيجة التدقيق: لم يكن أخضر CI وحده دليلاً على التكافؤ مع S04. A2 السابق يقرأ صفحة مستودعات مستقلة ويربطها بفروع الصفحة فقط؛ لا تحرير، ولا تحذير حقيقي عند فقد آخر مستودع تالف، ونوع CENTRAL قابل للاختيار بلا الصلاحية من بعض حالات النموذج؛ PATCH minimal لا يثبت تعديل صف. A1 يعرض قيم اللقطة كأنها حالية ويمنع دخول القراءة، ولا يحمي الإرسال المتكرر أو يعرض فشل الإجراء.
- التصحيح: مواصفات V2_ORG وV2_SYSTEM_SETTINGS وأثر التكامل/تغطية الحقول؛ فصل محرري org وتنسيقها؛ قوائم خادمية في سياق الفرع (توسيع داخل القائمة)، مركزية منفصلة، تعديل وتفعيل/تعطيل، قفل branch.code من payload، رسالة 23505، تحذير آخر DAMAGED بعد استعلام عدّ مستقل، معالجة فشل/تحميل/قراءة فقط، منع إرسال مكرر؛ /org/branches و/:id مع alias للمسار السابق. A1 يقرأ قيمة DB فقط، نطاق بشارة، ويفرض صلاحيات القراءة/الكتابة في Cubit، وحظر التفعيل Y مرئي (B-74). أضيفت وجهة قراءة للإعدادات والفروع.
- الاختبارات: org_models_test، org_cubit_test (نطاق / صلاحية / count / stale request، ومصفوفة شاشة قراءة 360/600/900/1200 × RTL/LTR × Light/Dark). CI الجديد مطلوب؛ لا تُعلن هذه الدفعة خضراء قبل إثبات SHA.
- **قرار:** المصدر والأنواع تُعرض كما وردت من القاعدة (لا تحويل نوع غير معروف إلى GENERAL). منع تغيير branch.code في Data حتى لو مررت قيمة مختلفة. تعديل مستودع ضمن الفرع الحالي فقط لتجنب نقل مخزون قائم بلا RPC؛ المركزي بلا فرع مستقل. لا فرض منع تعطيل آخر DAMAGED؛ تحذير محافظ إذا فشل العدّ.
- **B-74** طلب إثبات/توثيق readiness ومجموعات القيم؛ لا migration ولا كتابة حية. فترة المقارنة REST/JWT/RLS والأدوار السبعة وERP16 والفترة المغلقة والعكس وملكية الفرع لا تزال NOT_VERIFIED. لا اختبار بصري يدوي.
- **تنبيه بوابة CI السابق:** PR يحتوي استثناءات محددة لأربعة ملفات غير مملوكة (حد الأسطر)، وتطبيع whitespace في اختبار lookup. ليست معالجة للتجزئة في المصدر ولا تُثبت جودة تلك الملفات. لم أضف استثناءات جديدة.
- المرحلة التالية A3 لا تبدأ قبل تحقق CI على التصحيح الجديد.

- CI محاولة الإصلاح الأولى: SHA `be96b9bf7d333b83cb8543e904fea2cfbd6f8ce7` [run 50438210731](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50438210731)، Analyze فشل بسبب خطأَي expected_token في تعريف named parameters في `test/features/org/org_cubit_test.dart:38,49`. لا أخطاء تحليل في ملفات الإنتاج الجديدة. تم تصحيح بناء الاختبار وإعادة طلب CI للمرحلة نفسها؛ التشغيل الأول غير معتمد.

- CI محاولة ثانية: SHA `79da5a77787be85b16bb7d7ea9c23935973349cb` [run 50438539663](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50438539663): Analyze SUCCESS؛ shard 1/5 و3/5 أظهرا فشل اختبارات التنقل المترجمة وkey_registry_test (expected 3488/actual 3435). السبب الجذري 54 قيمة OrgKeys تعتمد getter `name` لكنه يتصادم مع قيمة enum المسماة name؛ يفقد 53 مفتاحاً. أُعيد getter القديم الذي يستخرج اسم القيمة من تمثيل instance وأضيف regression test. لم تُلغَ أي حالة Widget أو يُخفف اختبار Registry. إعادة CI مطلوبة، A3 لم تبدأ.


## 15. نقطة تفتيش A1/A2 الخضراء — 2026-12-19

- **SHA الكود المختبَر:** `2af8c3cca8845bd2e92b8735b6e7802e167ec716`.
- **Flutter CI #13250:** https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50439147486 — SUCCESS (2026-12-19).
- Analyze وshards 0/5 و1/5 و2/5 و3/5 و4/5 وCI gate: SUCCESS. Targeted test: skipped (متوقع).
- PR #249 ما زال Draft، وكان behind 0 وmergeable عند الفحص. لم يُدمج ولم يُدفع إلى vscode. سُجلت نقطة التفتيش في تعليق PR.
- هذه النقطة تحل محل الحالات التاريخية المعلقة في §12–14؛ لا تمحو إخفاقات CI السابقة.
- **المفتوح:** B-74 وعقد readiness والقيم المسموح بها؛ الاختبارات الحية REST/JWT/RLS والأدوار السبعة وERP16، ونطاق الفروع، والفترات المغلقة والعكس، والقبول البصري؛ لا تستنتج نجاحها من CI.
- A3: تمت قراءة حالة B في بداية الاكتشاف. ملكية purchasing/inventory/payments/opening_balances لـB؛ لا استيراد من ميزاته. المرحلة التالية الأطراف S12/S13/S24؛ لا كود إنتاج A3 مكتمل بعد.


## 16. A3 — مواصفة الأطراف وإعداد مرحلة التنفيذ (2026-12-19)

- الملفات: docs/design/specs/V2_PARTIES.md؛ docs/implementation/v2_intake_a/parties_field_coverage.md؛ docs/implementation/v2_intake_a/parties_integration_impact.md؛ BACKEND_REQUESTS.md (B-75).
- المراجع: S12/S13/S24/S34، DATA_MODEL وSUPABASE_API_INTEGRATION (فحصان لعقد الحفظ الذري)، Core/FEATURE_CHECKLIST والقالب الفعلي؛ قراءة حالة B2 الحالية (لا تعديل ملكية B).
- القرار: RLS parties يتطلب parties.manage؛ purchasing.create منفرداً يكفي لكتابة supplier role وnotes لطرف موجود لكنه لا يسمح بإنشاء/تعديل parties. لا التفاف على القاعدة. partial save مع إعادة قراءة واستعمال id المحفوظ، لا حذف طرف غير مسودة. لا تعميم uniqueness الهاتف من quick_add_customer.
- B-75: عقد الحفظ الذري الكامل وتبديل العنوان الافتراضي، وتوثيق دلالة balance وRLS في view؛ لا RPC جاهزة مفترضة، لا migration أو SQL؛ عدم تأكيد الصيغة الفعلية للـbalance يوجب إظهار «—» بدلاً من تخمين الرصيد أو الصفر.
- A3 كود domain/data/DI/Cubit/UI/routes والاختبارات لم تُنفّذ في هذه الدفعة التوثيقية. ربط A7/B معلق. A4–A9 لم تبدأ. لا تُعلن نقطة A3 خضراء أو مكتملة لمجرد CI على التوثيق.
- قبول المالك: JWT بالأدوار السبعة وERP16، RLS، conversion بلا تكرار، partial save، uniqueness، الافتراضي، notes resolve/reopen، الائتمان، الأرصدة متعددة العملات، S13-AC1 بالتكامل مع B، الفترات المغلقة والعكس حيث ينطبق، قبول بصري. كل ذلك NOT_VERIFIED.


## 17. A3 — تنفيذ طبقة الأطراف (دفعة 1)

- تحقق CI على رأس التوثيق السابق `e895a5f297f4b12ece134a73a2fae5c4ddf25547`: [run #13271](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50440147311) SUCCESS.
- بناء domain/data/DI، endpoints حقيقية موثقة؛ نماذج PartyIdentity/PartyRole/Draft/Address/Note/Balance، Money للاِئتمان والرصيد، paging/search/SortCriteria/filter على الخادم، lookups مخصصة، partial save يعيد القراءة ويحفظ المعرف بلا حذف party؛ منع role duplicate مسبقاً وRLS/unique حارس نهائي. طلب B-75 قائم.
- اختبار النماذج والتحويل وعدم تكرار party بعد فشل الدور، حالة default/address، ملاحظة RESOLVED/OPEN. لا ادعاء أخضر لهذا الـSHA قبل ظهور CI.
- التنفيذ **جزئي**: شاشة/مسارات/صلاحيات Cubit ومصفوفة Widget بعد هذه الدفعة، ثم تحقق CI على الرأس الجامع؛ A4–A9 لم تبدأ. لا تغيير B أو Supabase أو workflow. REST/JWT والرؤية الحية ودلالة الرصيد NOT_VERIFIED.
- حسب توجيه المالك الجديد: متابعة العمل أثناء تشغيل CI، والعودة لإصلاح الفشل عند ظهوره؛ لا إعلان مرحلة مكتملة قبل تحقق SHA.

- CI #13280 [run 50441278505](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50441278505) على `13562508990b61db69e7861872059fe2b5a98063`: Analyze failed expected_token في signatures ذات named parameter بسبب فاصلة بعد الإغلاق }. أصلحت جميع المواضع المطابقة في remote/repository/query/test، ولم أخفف أي اختبار. بقية الشاشات قيد العمل بالتوازي.


## 18. A3 — واجهة الأطراف وربطها (دفعة 2؛ CI مطلوب)

- أضيفت 6 وجهات parties/suppliers وcustomers والقائمة وnew و:id، compositional DI وroute registry وdashboard، صلاحيات get_my_access fail closed. AppDataView/ListPageTemplate، search/filter/sort/pagination من الخادم، محرر بيانات الطرف والدور وإعادة استخدام طرف موجود عبر CoreEntityPickerField مع paging، Money exact، جلب العملات وقوائم الأسعار والفواتير بقراءة محلية للميزة، منع تكرار mutation.
- الحفظ الجزئي يعرض المعرف/بيانات إعادة القراءة ويوقف retry حتى المراجعة؛ المورد/الزبون يعطل الدور وحده. ملاحظات المورد OPEN/RESOLVED وإعادة فتح، فلاتر وحفظ resolved_at، اختيار فاتورة مقيدة بالمورد، وعناوين الزبون إضافة/تعديل/افتراضي. تتحقق هوية العنوان/الفاتورة من النطاق قبل التغيير. لا حذف طرف أو وضع افتراضي غير مراجع.
- **قرار احترازي:** B-75 مفتوح؛ الرصيد الصافي لا يُخمن، يعرض «—» مع سبب مرئي، ويمكن رؤية إجمالي المدين/الدائن الفعلي لكل عملة في تفاصيل الطرف. لا عرض صفر غير متحقق. إضافة العناوين في الخطوة الثانية من مسار إنشاء الزبون بعد حفظ سجل الزبون، مع انتهاء النموذج واختيار id، وكذلك من التفاصيل لاحقاً؛ لا ادعاء حفظ النموذج متعدد الجداول ذرياً. قائمة العملاء لا تعرض الائتمان وقائمة الأسعار لغير parties.manage؛ نافذة الكاشير خارج النطاق.
- الاختبارات: اختبار access، conversion، latest request، lookup؛ مصفوفة منفصلة 360/600/900/1200 × RTL/LTR × Light/Dark للقائمتين وصفحتي التفاصيل. يلزم اختبار تفاعلات المحرر والـHTTP والقبول البصري؛ لا ادعاء اكتمال المرحلة قبل CI وقبول المالك.
- روابط كشف الحساب A7 وفاتورة شراء B معلقة حتى routes على vscode. طلب B-75 مفتوح، REST/JWT/RLS والأدوار السبعة وERP16 والفترة المغلقة والعكس NOT_VERIFIED. لا تغيير B أو Supabase أو workflow أو dependencies.

### A3 — correction pending CI (2026-12-19)

- Run [#13301](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50441697360), SHA `91197383`: Analyze failed on missing AppKey translation extension in party lookup. Replaced the list composition with shared CrudListScreen/PagedListCubit and updated tests. New exact-SHA verification pending.
- Run #13290 on `3b856af3`: Analyze passed; test shards canceled by a subsequent push. Not a green checkpoint.
- A4 specification drafting in parallel per owner; no A4 feature implementation claimed yet.

- Run [#13305](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50442018571), SHA `899aa33d`: Analyze found one test-only const expression error accessing Permissions.parties.view. Corrected. Full tests not yet verified.

## A4 — المالية الأساسية (قيد التنفيذ؛ 2026-12-19)

- وثقت المواصفات والتغطية وأثر التكامل للبنوك والصناديق والحسابات المالية قبل كتابة كودها. مرجع DATA_MODEL وS37/S05؛ A4 ليس مكتملاً.
- قرارات: تثبيت مصدر العملة والفرع بعد إنشاء الحساب؛ خيار بلا فرع يجب اختياره صراحة عند إنشاء الحساب البنكي؛ لا تغيير أرصدة أو قيود من أي نموذج. إظهار صفر فقط إذا أعاده الخادم. لا ربط بمسار B قبل وجود routes في vscode.
- CI على A3 SHA `d356874a` [#13307](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50442235279) لم ينته عند إعداد هذه الدفعة. آخر أخضر مؤكّد كما سبق، ولا تعتبر A3 أو A4 جاهزة للدمج قبل فحص الرأس.
- NOT_VERIFIED: REST/JWT، حسابات الأدوار السبعة وERP16 وRLS الفرعي، عمليات المصدر المعطّل وERP20/ERP09، فحص UI الفعلي؛ القبول عند المالك.

### A4 — دفعة البنوك

- `lib/app/features/finance/banks`: نماذج Equatable وBankQuery، PostgREST مع escapeLike/SortCriteria، فشل 23505 مترجم، repository، Cubits تستخدم PagedListCubit، مستودعات مستقلة للفروع والعملات للقراءة فقط، DI، قوائم CrudListScreen للبنوك والحسابات، نماذج Core، تأكيد التعطيل، عرض readOnly وحجب الكتابة على الفرع غير المسموح. Route /finance/banks وبطاقة التنقل.
- `test/features/finance/banks`: اختبارات نموذج/استعلام/Repository وصلاحيات Cubit و32 حالة شاشة مستقلة للقائمتين. لم يُتحقق منها حتى خروج CI على SHA الدفعة.
- لم تُنفذ بعد شاشة الصناديق والعملات أو الحسابات المالية؛ مواصفاتها موجودة. لا تعد هذه الدفعة إغلاقاً لـA4. الروابط إلى B معلقة، لا تعديل لملفات B ولا Supabase.

### A4 — دفعة الصناديق وعملاتها

- أضيفت `finance/cashboxes` كميزة مستقلة: قائمة/نموذج صندوق بالفرع والرمز والاسم؛ عملات مرتبطة قابلة للإضافة والتفعيل/التعطيل فقط؛ صلاحيات finance.manage أو pos.manage مع canOperate للفرع؛ اختيار الفروع والعملات الفعالة باستعلامات مستقلة؛ بحث/فرز/ترقيم خادمي؛ DI، route /finance/cashboxes، مفاتيح ar/en وبطاقة التنقل.
- اختبارات Repository وscope و32 حالة للشاشتين؛ CI لم يتحقق بعد. Run #13312 على `ce872fdb`: Analyze PASS، shards قيد التشغيل وقت إعداد الدفعة.
- A4 تبقى الحسابات المالية GL والمصادر/الرصيد. لا ربط POS أو دفع/بيع/ترحيل هنا. قبول REST/JWT وRLS واختبار حقيقي للأدوار السبعة NOT_VERIFIED.

- Run [#13314](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50442702645) SHA `9909cd26`: Analyze failed on one misspelled repository type in CashboxReferencePicker. Fixed; exact head CI pending.

### A4 — الحسابات المالية (الكود والاختبارات؛ CI معلق)

- `finance/financial_accounts`: نموذج CASH/BANK ومصدر واحد؛ اشتقاق الفرع والعملة وإعادة قراءة المصدر قبل INSERT، تحقق GL فعال وقابل للترحيل عند تغييره، تثبيت مصدر الحساب عند التعديل، تصنيف فشل 23505 وERP Core، وتعطيل بتأكيد. قراءة قائمة server-side مع فلتر النوع والحالة، pagination/sort/search، بطاقات وأرصدة من v_financial_account_balances باستخدام Money؛ عدم عرض مبلغ عند غياب صلاحية قراءة الحركات أو الصف، وعدم اختراع صفر. إضافة route /finance/accounts وDI/Ar/En وبطاقة التنقل.
- `test/features/finance/financial_accounts`: نموذج/استعلام/Repository وسلامة المصدر، منع GL غير موجود، اختبار fail-closed و16 حالة شاشة مستقلة. A4 code موجود لكن لا شهادة خضراء إلى أن يكمل CI كل 5 shards. لا تدعي التحقق عبر HTTP/JWT.
- قرارات: عرض المصادر الفعالة حتى لو سبق ربطها، مع رفض 23505 من القاعدة عند التكرار؛ لا نقل حساب قائم إلى مصدر أو عملة أو فرع آخر. GL nullable وفق DB؛ يظهر تحذير إذا غير مرتبط، لا فرض قاعدة جديدة. اختيار بلا فرع صريح في نموذج البنك. لا تغيير بيانات B، ولا حساب رصيد محلي. قوائم/نماذج الصناديق والبنوك ضمن route واحد لكل وحدة؛ التفاصيل داخل القائمة بدلاً من مسار إضافي غير متفق عليه.
- اختبار قبول المالك: حسابات الأدوار السبعة، ERP16، RLS وcanOperate في الفرع، حساب بلا فرع، عملة المصدر، GL غير قابل للترحيل/ERP09، تعطيل المصدر/ERP20، عرض صفر من view لحساب مستحدث، تعارض الخصوصية والصلاحية؛ اختبار قبول Rest/JWT NOT_VERIFIED.
- A5 (الفئات والأسباب) ثم A6–A9 لم تُنفذ. B-75 ودلالة الرصيد والروابط المعلقة لا تزال مفتوحة.


## A5–A7 — متابعة فرع التنفيذ المستقل (2026-12-19)

- الفرع: `feat/v2-intake-a5-a7-finance-reasons-balances-statements`.
- الأساس: `integration/v2-intake-print-picker-combined` (كان متقدماً على `vscode` بـ409 commits وقت الإنشاء؛ لم يُدفع إلى vscode أو main).
- A5: أُنجزت مواصفة التصميم وتغطية الحقول وأثر التكامل في:
  - `docs/design/specs/V2_FINANCE_CATEGORIES_REASONS.md`
  - `docs/implementation/v2_intake_a/finance_categories_reasons_coverage.md`
  - `docs/implementation/v2_intake_a/finance_categories_reasons_integration_impact.md`
- **A5 غير مكتملة:** لم يبدأ كود الميزة أو الاختبارات؛ لم تُضف DI/Routes/sidebar/localization ولا CRUD ولا Picker. لا يُدّعى نجاح CI أو اختبار JWT.
- نقاط عقد ثابتة: `expense_categories.code` nullable في DATA_MODEL؛ `payment_reasons.applies_to` = PAYMENT/EXPENSE/ADJUSTMENT؛ payment_type nullable ومقيد بالقيم الموثقة؛ GL picker يقتصر على `is_active` و`is_postable`.
- B3 لم يُعدّل. نقطة الربط الموثقة فقط هي Picker عام يستقبل appliesTo/paymentType ويعيد السبب، ويستهلكه B3 لاحقاً عند جاهزية consumer.
- A6 وA7 لم تبدآ. A6 يظل محجوباً عن عرض الصافي حتى توثيق دلالة sign في B-75. A7 لا يستخدم `v_open_documents` لحساب الرصيد؛ لا يوجد ادعاء بوجود مكوّن تصدير قابل لإعادة الاستخدام حتى فحص Core.
- CI: لا يوجد SHA خاضع لفحص كامل ولا رابط CI أخضر لهذه الدفعة. آخر SHA توثيقي قبل تحديث هذا السجل: `f88b597b091c97cc1d20552e9f2e160d9b04e86e`.
- المتبقي: تنفيذ A5 كاملاً (Domain/Data/Cubit/Widget/DI/Routes/localization/sidebar/Picker والاختبارات المطلوبة)، ثم Analyze + 5 shards + CI gate على SHA واحد. لا تبدأ A6 قبل تحقق ذلك.


## A5 — تنفيذ أولي وكود/اختبارات مضافة (2026-12-19)

- الفرع: `feat/v2-intake-a5-a7-finance-reasons-balances-statements`.
- ملفات الميزة:
  - `lib/app/features/finance/categories_reasons/presentation/finance_master.dart`
  - `lib/app/features/finance/categories_reasons/presentation/finance_master_keys.dart`
  - `lib/app/features/finance/categories_reasons/presentation/finance_master_routes.dart`
  - `lib/app/features/finance/categories_reasons/di/finance_master_di.dart`
- تكامل مشترك بالإضافة فقط: `finance_go_routes.dart`, `route_registry.dart`, `app_di.dart`, `destinations.dart`, `key_registry.dart`.
- السلوك: CRUD للقائمتين، بحث/فرز/ترقيم خادمي، ترتيب ثابت بـID، GL فعال وقابل للترحيل، تعطيل/تفعيل بتأكيد، 23505 مترجم، PaymentReasonPicker بمرشحي applies_to/payment_type مع الأسباب العامة null.
- اختبارات أضيفت:
  - `test/features/finance/categories_reasons/finance_master_test.dart` (Domain).
  - `finance_master_repository_test.dart` (Data / 23505).
  - `finance_master_cubit_test.dart` (public read وfail-closed write/query).
  - `finance_master_screen_test.dart` (Widget matrix 360/600/900/1200 × RTL/LTR × light/dark).
- CI: Analyze نجح على SHA `aeae36b036f9bc4e2f1bbf5c9957eb674aa3fbac`. Shards الخمسة لم تكن مكتملة وقت إعداد هذا التحديث؛ لا CI gate أخضر مؤكد. هذا السجل نفسه ينشئ SHA جديداً ويستلزم إعادة فحصه كاملاً.
- **A5 غير مغلقة بعد:** يجب إصلاح أي فشل من shards ثم إعادة Analyze + 5 shards + CI gate على SHA واحد. لا تبدأ A6 قبل ذلك.
- A6/A7 لم تبدآ. روابط كشف الحساب A7 في A3 لم تُفعّل بعد.
- لا تعديل لملفات B، ولا migrations أو SQL.
 

## تصحيح حالة A5 وبوابة A6 (2026-12-19)

- **تحقق CI النهائي لـA5:** تشغيل PR رقم `50537451893` نجح بالكامل على SHA `2c6655db1cb28458bff5d6e77f541f3ab0fa6cb0`: Analyze PASS، shards 0–4 PASS، وCI gate PASS. الاختبار targeted كان skipped وفق إعداد workflow ولا يمثل فشلاً.
- عولج خطأ compile سابق كان يسبب فشل الاختبارات الخمسة: إزالة `const` من DropdownMenuItem الذي يحتوي ترجمة `.tr()`. لم نعتبر أخطاء shards الخمسة خمسة عيوب مستقلة؛ كانت نتيجة compile error مشترك.
- **مراجعة A5 بعد CI:** GL picker يحمّل حالياً أول 100 حساب فقط (`limit=100`) ولا يثبت تغطية الدليل كاملاً؛ هذه ملاحظة وظيفية متبقية يجب إصلاحها أو إثبات حد الخادم قبل إغلاق A5. لا يُخفى هذا القيد.
- **A6 اكتشاف/مواصفة فقط حتى الآن:** أضيفت `docs/design/specs/V2_FINANCE_BALANCES.md` وملفا field coverage وintegration impact. لم يبدأ كود A6.
- **مانع أمني مثبت:** `v_party_balances` و`party_ledger_entries` لا يعرضان `branch_id` في العقد الموثق، ولذلك لا يمكن ضمان تجميع طرف آمن لمستخدم محدود الفروع. B-75 لا يوثق sign لـ`v_party_balances.balance`. كما أن sign لـ`v_financial_account_balances.balance` غير موثق. أضيف طلب Backend جديد A-76 إلى `docs/backend/BACKEND_REQUESTS.md`. لا نعرض هذه الأرصدة أو صافيها بالتخمين.
- آخر SHA بعد تحديث الوثائق: سيؤخذ من GitHub branch head ويجب أن يجتاز CI كاملاً قبل أي مرحلة تالية.
- **A7 لم تبدأ**؛ تبقى ممنوعة حتى تنفيذ A6 واجتياز CI الكامل على SHA واحد. لا تعديل لملفات B ولا SQL/migrations.


## 10. A5 إغلاق التنفيذ والتحقق؛ A6/A7 محجوبتان بعقد Backend (2026-12-19)

- رأس PR #261 الحالي: `24c4bf7745c8b0aa9e042cfa98bf15a54623aa69` على الفرع `feat/v2-intake-a5-a7-finance-reasons-balances-statements` إلى `vscode`؛ PR ما زال Draft. لا دفع إلى `vscode` أو `main`.
- CI PR run [50539722280](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50539722280) اكتمل بنجاح على merge ref `c279895183d4044499a450293453bfe1acae741f` الذي يختبر رأس PR أعلاه: Analyze PASS، shards 0–4 PASS، CI gate PASS. كل shard طبع `All tests passed!`; targeted test skipped لأن `TARGETED_REQUESTED=false` في workflow، والـgate تحقق من نجاح مصفوفة الاختبارات الكاملة.
- **A5 مغلقة من ناحية الكود واختبارات CI.** تم إصلاح GL picker ليجلب الصفحات المتتابعة بدلاً من حد 100؛ يوجد اختبار يثبت تحميل 101 حساب عبر صفحتين. كما أُصلح خطأ توقيع fake في اختبار المستودع، ثم نجح Analyze ومصفوفة الاختبارات الكاملة. لا يوجد تخفيف للاختبارات.
- مراجعة السجلات: لا فشل اختبار. التحذيرات الظاهرة كانت localization keys داخل fixtures/اختبارات عامة وتحذيرات deprecation من Node/url؛ لا تسببت في فشل CI.
- **A6 لم يبدأ كودها**؛ مواصفة وتغطية الحقول وأثر التكامل جاهزة. لا يمكن تنفيذ عرض party aggregates بأمان قبل إغلاق A-76: `v_party_balances` و`party_ledger_entries` لا يقدمان branch scope موثقاً، ودلالات sign لكل من balance views غير موثقة. إظهار المجموع لمستخدم restricted-branch قد يكشف بيانات فروع أخرى؛ client filtering ليس حلاً. يبقى صافي الرصيد مخفياً حتى توثيق sign. المطلوب Backend + SQL acceptance + REST/JWT restricted-branch كما هو موثق في A-76.
- الحسابات المالية في A4 تعرض بالفعل حقول total_in/total_out من view ضمن شاشة الحسابات، لكن ذلك لا يغلق A6 ولا يثبت branch/RLS acceptance المطلوب لهذا المسار. لا نكرر أو نعلن تغطية أوسع دون عقد واختبار.
- **A7 لم تبدأ**؛ تبقى تابعة لإغلاق A6. لا يجوز اشتقاق رصيد الكشف من `v_open_documents` (N-06)، ولا افتراض افتتاح/ختام أو export contract غير موثق.
- المتبقي لإكمال A6/A7: إغلاق A-76 من Backend، ثم تنفيذ A6 واختبارات الوصول/الفروع والعملات، CI كامل؛ بعدها A7 مع party ledger statement وافتتاح/ختام لكل عملة واختبارات وCI كامل. اختبارات JWT الحية للأدوار السبعة وERP16 والـRLS والقبول البصري تبقى تحققاً يدوياً/Backend، ولا يمكن ادعاء تنفيذها من CI.
