// Reviewed exact-file baseline. Remove entries when their detector no longer matches.
// Keep registry classification in docs/ui/screen_registry.md; this is the exception source.
enum CrudExceptionType { hierarchy, compositeDocument, readOnlyLog, temporaryDebt }

class CrudException {
  const CrudException(this.path, this.type, this.reason, {
    this.addedOn = '2026-12-19', this.plannedFix, this.detector,
  });
  final String path;
  final CrudExceptionType type;
  final String reason;
  final String addedOn;
  final String? plannedFix;
  final String? detector;
}

const _debt = CrudExceptionType.temporaryDebt;

const listExceptions = <CrudException>[
  CrudException(
    'lib/app/features/costs/presentation/costs_history_screen.dart',
    _debt, 'Flat audit list bypasses engine; migrate to read-only CrudListScreen.',
    plannedFix: 'CAT-05: migrate Costs and CostsHistory to CrudListScreen.',
  ),
  CrudException(
    'lib/app/features/costs/presentation/costs_screen.dart',
    _debt, 'Flat cost list bypasses engine; migrate to shared CRUD/read-only policy.',
    plannedFix: 'CAT-05: migrate Costs and CostsHistory to CrudListScreen.',
  ),
  CrudException(
    'lib/app/features/org/presentation/org_screen.dart',
    CrudExceptionType.hierarchy, 'Existing parent/child composition; branch-scoped warehouses, not independent flat list.',
  ),
  CrudException(
    'lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart',
    _debt, 'Existing flat alerts list owns fetch, pagination and retry; migrate to read-only engine.',
    plannedFix: 'Migrate pricing alerts to read-only CrudListScreen.',
  ),
  CrudException(
    'lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart',
    CrudExceptionType.compositeDocument, 'One composite purchase document; index is registered read-only list.',
  ),
];

// These are nested detail tables, not independent screens. Their exact
// classification is checked against the screen registry and actual code.
const embeddedListContexts = <String, String>{
  'lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section_content.part.dart': 'Pricing overview rows share parent product scope, selection and detail state; no independent paged route.',
  'lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_management_body.part.dart': 'Assigned pricing rules share parent product scope, selection and detail state; no independent paged route.',
  'lib/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab_content.part.dart': 'Quantity rows share parent product scope, selection and detail state; no independent paged route.',
  'lib/app/features/catalog/products/details/variants/presentation/sections/variant_sku_preview_sales_units_table.part.dart': 'Variant draft/saved rows share parent product scope, selection and detail state; no independent paged route.',
  'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_impact_preview.dart': 'Read-only impact preview within a product cost dialog; no independent route.',
  'lib/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart': 'Local child relationship table scoped to one product type; selection and search stay within its parent.',
  'lib/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart': 'Shared sales-unit rows are scoped to product details and its tab/selection controller; no independent route.',
};

const editorExceptions = <CrudException>[
  CrudException(
    'lib/app/features/catalog/products/details/barcodes/presentation/sections/barcode_factory_dialog.dart',
    CrudExceptionType.compositeDocument, 'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_form_content.dart',
    CrudExceptionType.compositeDocument, 'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_dialog.dart',
    _debt, 'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
    plannedFix: 'CAT-02: review shared editor lifecycle for product-scoped forms.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_form.dart',
    _debt, 'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
    plannedFix: 'CAT-02: review shared editor lifecycle for product-scoped forms.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_history_dialog.dart',
    CrudExceptionType.readOnlyLog, 'Read-only product-cost history; no independent entity save lifecycle.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_impact_preview.dart',
    CrudExceptionType.compositeDocument, 'Read-only computed impact rows within the product-cost transaction preview.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart',
    _debt, 'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
    plannedFix: 'CAT-02: review shared editor lifecycle for product-scoped forms.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart',
    _debt, 'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
    plannedFix: 'CAT-02: review shared editor lifecycle for product-scoped forms.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/variants/presentation/sections/variant_matrix_panel_state.part.dart',
    CrudExceptionType.compositeDocument, 'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
  ),
  CrudException(
    'lib/app/features/costs/presentation/cost_editor_dialog.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'CAT-05: migrate cost editor to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/finance/banks/presentation/dialogs/bank_account_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 finance editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/finance/banks/presentation/dialogs/bank_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 finance editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/finance/cashboxes/presentation/dialogs/cashbox_currency_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 finance editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/finance/cashboxes/presentation/dialogs/cashbox_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 finance editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/finance/categories_reasons/presentation/finance_master.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 finance editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/finance/financial_accounts/presentation/dialogs/financial_account_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 finance editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/org/presentation/dialogs/branch_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 organization editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/org/presentation/dialogs/warehouse_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 organization editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/parties/presentation/dialogs/address_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 parties editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/parties/presentation/dialogs/supplier_note_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 parties editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/parties/presentation/widgets/party_role_editor.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'V2 parties editor migration to EntityEditor.',
  ),
  CrudException(
    'lib/app/features/pricing/price_lists/presentation/price_list_editor_loader.dart',
    _debt, 'Existing initial load/error dialog wrapper; preserve load context, then delegate editor lifecycle.',
    plannedFix: 'Migrate the owning feature editor or loading wrapper to shared lifecycle.',
  ),
  CrudException(
    'lib/app/features/pricing/price_rules/presentation/price_rule_editor_loader.dart',
    _debt, 'Existing initial load/error dialog wrapper; preserve load context, then delegate editor lifecycle.',
    plannedFix: 'Migrate the owning feature editor or loading wrapper to shared lifecycle.',
  ),
  CrudException(
    'lib/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'Migrate the owning feature editor or loading wrapper to shared lifecycle.',
  ),
  CrudException(
    'lib/app/features/print_templates/presentation/print_template_editor_dialog.dart',
    _debt, 'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix: 'Migrate the owning feature editor or loading wrapper to shared lifecycle.',
  ),
];

const deprecatedExceptions = <CrudException>[
  CrudException(
    'lib/app/features/catalog/attributes/presentation/attributes_list_config.dart',
    _debt, 'Attribute flow still passes the deprecated hide-delete option.',
    plannedFix: 'Migrate Attributes to canDelete and a localized reason.',
    detector: 'hide_delete',
  ),
  CrudException(
    'lib/app/features/catalog/categories/presentation/categories_list_config.dart',
    _debt, 'Category flow still passes the deprecated hide-delete option.',
    plannedFix: 'Migrate Categories to canDelete and a localized reason.',
    detector: 'hide_delete',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_form.dart',
    _debt, 'Market cost currency is an ID-based entity choice.',
    plannedFix: 'CAT-02: use CoreEntityPickerField for currency.',
    detector: 'entity_dropdown',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart',
    _debt, 'Product price currency is an ID-based entity choice.',
    plannedFix: 'CAT-02: use CoreEntityPickerField for currency.',
    detector: 'entity_dropdown',
  ),
  CrudException(
    'lib/app/features/catalog/size_systems/groups/presentation/widgets/size_group_editor_fields.dart',
    _debt, 'Size-group gender selects a reference entity rather than an enum.',
    plannedFix: 'Migrate size group gender to the shared entity picker.',
    detector: 'entity_dropdown',
  ),
];

// Existing spacing findings retain the exact previous gate, not a blanket exemption.
const spacingExceptions = <String, int>{
  'lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart:spacing:6': 1,
  'lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart:runSpacing:4': 1,
  'lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart:spacing:8': 1,
  'lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart:runSpacing:2': 1,
  'lib/app/features/finance/categories_reasons/presentation/finance_master.dart:spacing:8': 1,
};
