import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/localization/portal_cart_keys.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/localization/portal_keys.dart';
import 'package:accounting_software/app/features/admin/audit/presentation/audit_keys.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/assignment_keys.dart';
import 'package:accounting_software/app/features/finance/cash_counts/presentation/cash_keys.dart';
import 'package:accounting_software/app/features/admin/presentation/admin_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/reports/presentation/localization/report_keys.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/localization/return_keys.dart';
import 'package:accounting_software/app/features/inventory/damaged/presentation/damaged_keys.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/ledger_keys.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_failure_keys.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/accounting_keys.dart';
import 'package:accounting_software/app/features/accounting/domain/accounting_failure_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_workspace_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_floor_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_collection_keys.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_keys.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/count_failures.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_keys.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_failures.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_keys.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/product_reorder_keys.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustment_keys.dart';
import 'package:accounting_software/app/features/finance/statements/presentation/statement_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/localization/stock_report_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_quantity_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_cost_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/localization/variant_scope_keys.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
// [catalogD:begin]
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';
// [catalogD:end]
import 'package:accounting_software/app/core/access/keys/access_keys.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/money_keys.dart';
import 'package:accounting_software/app/core/localization/keys/scan_keys.dart';
import 'package:accounting_software/app/core/localization/keys/quick_create_keys.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/keys/badge_keys.dart';
import 'package:accounting_software/app/core/localization/keys/dialog_keys.dart';
import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/field_keys.dart';
import 'package:accounting_software/app/core/localization/keys/image_keys.dart';
import 'package:accounting_software/app/core/localization/keys/matrix_keys.dart';
import 'package:accounting_software/app/core/localization/keys/message_keys.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/keys/scope_keys.dart';
import 'package:accounting_software/app/core/localization/keys/shell_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/keys/server_error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/theme_keys.dart';
import 'package:accounting_software/app/core/localization/keys/validation_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/auth/presentation/localization/auth_keys.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/on_boarding/presentation/localization/onboarding_keys.dart';
import 'package:accounting_software/app/features/profile/presentation/localization/profile_keys.dart';
import 'package:accounting_software/app/features/print_templates/presentation/localization/print_template_editor_keys.dart';
import 'package:accounting_software/app/features/print_templates/presentation/localization/print_template_editor_property_keys.dart';
import 'package:accounting_software/app/features/print_templates/presentation/localization/print_template_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/localization/finance_keys.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/localization/opening_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchase_entry_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failure_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failure_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/failures/exchange_rate_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/failures/brand_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/localization/materials_keys.dart';
import 'package:accounting_software/app/features/catalog/materials/domain/failures/material_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/localization/fabric_types_keys.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/failures/fabric_type_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/localization/care_instructions_keys.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/failures/care_instruction_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/failures/season_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/localization/collections_keys.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/failures/collection_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/localization/units_keys.dart';
import 'package:accounting_software/app/features/catalog/units/domain/failures/unit_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/failures/size_system_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/localization/size_systems_keys.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/localization/option_sets_keys.dart';
import 'package:accounting_software/app/features/catalog/option_sets/domain/failures/option_set_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/attribute_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/domain/failures/category_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/failures/color_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/sports/presentation/localization/sports_keys.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/localization/tags_keys.dart';
import 'package:accounting_software/app/features/catalog/sports/domain/failures/sport_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/tags/domain/failures/tag_failure_keys.dart';
import 'package:accounting_software/app/core/foundation/color/color_name_keys.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/localization/genders_keys.dart';
import 'package:accounting_software/app/features/catalog/genders/domain/failures/gender_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/localization/age_groups_keys.dart';
import 'package:accounting_software/app/features/catalog/age_groups/domain/failures/age_group_failure_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_picker/app_color_picker_keys.dart';
// [cat02:begin]
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/localization/preview_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_scan_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_print_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/product_publish_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/core/localization/keys/product_print_keys.dart';
// [track-a:begin]
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
// [track-a:end]
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_report_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_panel_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs_keys.dart';
// [cat02:end]
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/pos_terminals/domain/org_pos_failure_keys.dart';
import 'package:accounting_software/app/features/org/pos_terminals/presentation/localization/org_pos_keys.dart';
import 'package:accounting_software/app/features/org/domain/org_failure_keys.dart';
import 'package:accounting_software/app/features/parties/domain/party_failure_keys.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_failure_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_failure_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_failure_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_keys.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_keys.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_keys.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_failure_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/system_settings/domain/failures/system_settings_failure_keys.dart';

final List<AppKey> allKeys = <AppKey>[
  ...CommonKeys.values,
  ...MoneyKeys.values,
  ...WorkPanelKeys.values,
  ...ScanKeys.values,
  ...QuickCreateDialogKeys.values,
  ...CatalogUiKeys.values,
  ...BadgeKeys.values,
  ...MatrixKeys.values,
  ...DialogKeys.values,
  ...DatePickerKeys.values,
  ...ScopeKeys.values,
  ...ShellKeys.values,
  ...TemplateKeys.values,
  ...PrintTemplateKeys.values,
  ...PrintTemplateEditorKeys.values,
  ...PrintTemplateEditorPropertyKeys.values,
  ...PrintTemplateTransferKeys.values,
  ...FieldKeys.values,
  ...ImageKeys.values,
  ...ValidationKeys.values,
  ...ErrorKeys.values,
  ...ServerErrorKeys.values,
  ...ErpErrorKeys.values,
  ...ThemeKeys.values,
  ...NavKeys.values,
  ...MessageKeys.values,
  ...AccessKeys.values,
  ...AuthKeys.values,
  ...ProfileKeys.values,
  ...BrandsKeys.values,
  ...ProductsKeys.values,
  ...UnitsKeys.values,
  ...UnitFailureKeys.values,
  ...SizeSystemFailureKeys.values,
  ...SizeSystemsKeys.values,
  ...OptionSetsKeys.values,
  ...OptionSetFailureKeys.values,
  ...AttributesKeys.values,
  ...AttributeFailureKeys.values,
  ...CategoriesKeys.values,
  ...CategoryFailureKeys.values,
  ...ColorsKeys.values,
  ...ColorFailureKeys.values,
  ...SportsKeys.values,
  ...GendersKeys.values,
  ...GenderFailureKeys.values,
  ...AgeGroupsKeys.values,
  ...AgeGroupFailureKeys.values,
  ...SportFailureKeys.values,
  ...TagsKeys.values,
  ...TagFailureKeys.values,
  ...ColorNameKeys.values,
  ...AppColorPickerKeys.values,
  ...BrandFailureKeys.values,
  ...ProductTypesKeys.values,
  ...ProductTypeFailureKeys.values,
  ...CatalogHubKeys.values,
  // [catalogD:begin]
  ...CountriesKeys.values,
  // [catalogD:end]
  ...FinanceKeys.values,
  ...CashCountKeys.values,
  ...AssignmentKeys.values,
  ...AuditKeys.values,
  ...OpeningKeys.values,
  ...DeferredExpenseKeys.values,
  ...ExpenseKeys.values,
  ...ExpenseReviewKeys.values,
  ...EmployeeKeys.values,
  ...InventoryKeys.values,
  ...StockReportKeys.values,
  ...CountKeys.values,
  ...CountFailureKeys.values,
  ...TransferKeys.values,
  ...TransferFailureKeys.values,
  ...DamagedKeys.values,
  ...ReturnKeys.values,
  ...ReorderKeys.values,
  ...ProductReorderKeys.values,
  ...RevaluationKeys.values,
  ...PayrollKeys.values,
  ...CurrenciesKeys.values,
  ...PurchasingInvoiceKeys.values,
  ...PurchaseEntryKeys.values,
  ...PaymentVoucherKeys.values,
  ...ExchangeRatesKeys.values,
  ...PricingKeys.values,
  ...PricingFailureKeys.values,
  ...PricingRuleFailureKeys.values,
  ...CostsKeys.values,
  ...SystemSettingsKeys.values,
  ...SystemSettingsFailureKeys.values,
  ...OrgKeys.values,
  ...AdminKeys.values,
  ...OrgPosKeys.values,
  ...OrgPosFailureKey.values,
  ...OrgFailureKeys.values,
  ...PartyFailureKeys.values,
  ...BanksFailureKeys.values,
  ...BankKeys.values,
  ...CashboxesFailureKeys.values,
  ...CashboxKeys.values,
  ...FinanceBreadcrumbKeys.values,
  ...FinancialAccountsFailureKeys.values,
  ...FinancialAccountKeys.values,
  ...FinanceMasterKeys.values,
  ...AccountingKeys.values,
  ...AccountingFailureKeys.values,
  ...LedgerKeys.values,
  ...LedgerFailureKeys.values,
  ...BalanceKeys.values,
  ...StatementKeys.values,
  ...AdjustmentKeys.values,
  ...FinanceMasterFailureKeys.values,
  ...PartyKeys.values,
  ...OwnerKeys.values,
  ...MoneyTransferKeys.values,
  ...CurrencyFailureKeys.values,
  ...ExchangeRateFailureKeys.values,
  ...MaterialsKeys.values,
  ...MaterialFailureKeys.values,
  ...FabricTypesKeys.values,
  ...FabricTypeFailureKeys.values,
  ...CareInstructionsKeys.values,
  ...CareInstructionFailureKeys.values,
  ...SeasonsKeys.values,
  ...SeasonFailureKeys.values,
  ...CollectionsKeys.values,
  ...CollectionFailureKeys.values,
  // [cat02:begin]
  ...ProductDetailsShellKeys.values,
  ...ProductPreviewKeys.values,
  ...ProductWizardKeys.values,
  ...ProductBasicKeys.values,
  ...ProductColorsKeys.values,
  ...ProductSizesKeys.values,
  ...ProductVariantsKeys.values,
  ...ProductBarcodesKeys.values,
  ...BarcodeScanKeys.values,
  ...BarcodePrintKeys.values,
  ...ProductDescriptiveKeys.values,
  ...ProductAttributesKeys.values,
  ...ProductImagesKeys.values,
  ...ProductPublishKeys.values,
  ...ProductPublishFailureKeys.values,
  ...ProductPricingKeys.values,
  ...ProductPrintKeys.values,
  // [track-a:begin]
  ...PricingRulesKeys.values,
  // [track-a:end]
  ...SalesUnitsKeys.values,
  ...SalesUnitsReportKeys.values,
  ...SalesUnitsShellKeys.values,
  ...SalesUnitsPanelKeys.values,
  ...VariantScopeKeys.values,
  ...ProductTaskKeys.values,
  ...ProductCostKeys.values,
  ...ProductPriceKeys.values,
  ...ProductQuantityKeys.values,
  ...PickersKeys.values,
  ...AppStepperKeys.values,
  ...AppTabsKeys.values,
  // [cat02:end]
  ...PortalKeys.values,
  ...PortalCartKeys.values,
  ...PosKeys.values,
  ...PosWorkspaceKeys.values,
  ...PosFloorKeys.values,
  ...PosCollectionKeys.values,
  ...SalesKeys.values,
  ...HomeKeys.values,
  ...InsightKeys.values,
  ...OnboardingKeys.values,
  ...ReportKeys.values,
];
