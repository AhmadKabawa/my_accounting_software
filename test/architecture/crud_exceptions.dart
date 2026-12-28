// Reviewed exact-file baseline. Remove entries when their detector no longer matches.
// Keep registry classification in docs/ui/screen_registry.md; this is the exception source.
enum CrudExceptionType {
  hierarchy,
  compositeDocument,
  readOnlyLog,
  workflowDialog,
  temporaryDebt,
}

class CrudException {
  const CrudException(
    this.path,
    this.type,
    this.reason, {
    this.addedOn = '2026-12-19',
    this.plannedFix,
    this.detector,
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
    'lib/app/features/accounting/presentation/accounting_screen.dart',
    CrudExceptionType.hierarchy,
    'Owner-approved ACC-01 nested chart and mapping companion use one route-controlled frame.',
    addedOn: '2026-12-27',
  ),
  CrudException(
    'lib/app/features/purchasing/returns/presentation/pages/return_document_page.dart',
    CrudExceptionType.compositeDocument,
    'PUR-04 owns an atomic draft, invoice reference, stock quantities and supplier settlement in FormPageTemplate. Its index uses CrudListScreen.',
    addedOn: '2026-12-28',
  ),
  CrudException(
    'lib/app/features/inventory/transfers/presentation/transfer_document_page.dart',
    CrudExceptionType.compositeDocument,
    'INV-02 owns one scoped transfer document, selecting the draft editor or detail. Its index uses CrudListScreen.',
    addedOn: '2026-12-27',
  ),
  CrudException(
    'lib/app/features/inventory/transfers/presentation/transfer_editor_page.dart',
    CrudExceptionType.compositeDocument,
    'INV-02 uses FormPageTemplate for a single atomic draft header and grouped variant lines, with a fixed summary.',
    addedOn: '2026-12-27',
  ),
  CrudException(
    'lib/app/features/pos/presentation/pos_workspace_page.dart',
    CrudExceptionType.compositeDocument,
    'POS shift, basket, payment, receipt and reconciliation are one transactional workspace.',
    addedOn: '2026-12-26',
  ),
  CrudException(
    'lib/app/features/inventory/adjustments/presentation/count_document_page.dart',
    CrudExceptionType.compositeDocument,
    'B7 routes own a single count snapshot and choose editor or detail; index uses CrudListScreen.',
    addedOn: '2026-12-26',
  ),
  CrudException(
    'lib/app/features/inventory/adjustments/presentation/count_editor_page.dart',
    CrudExceptionType.compositeDocument,
    'B7 grouped variant count, fixed scan and summary, single atomic document lifecycle.',
    addedOn: '2026-12-26',
  ),
  CrudException(
    'lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart',
    _debt,
    'Existing flat alerts list owns fetch, pagination and retry; migrate to read-only engine.',
    plannedFix: 'Migrate pricing alerts to read-only CrudListScreen.',
  ),
  CrudException(
    'lib/app/features/finance/payments/presentation/pages/payment_editor_screen.dart',
    CrudExceptionType.compositeDocument,
    'Single payment with lines and allocations; index uses CrudListScreen.',
  ),
  CrudException(
    'lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart',
    CrudExceptionType.compositeDocument,
    'One composite purchase document; index is registered read-only list.',
  ),
];

// These are nested detail tables, not independent screens. Their exact
// classification is checked against the screen registry and actual code.
const embeddedListContexts = <String, String>{
  'lib/app/features/finance/revaluation/presentation/revaluation_positions.dart':
      'Positions belong to a single selected fiscal period and use the persisted snapshot.',
  'lib/app/features/finance/payments/presentation/pages/payment_voucher_detail.dart':
      'Displays the fixed allocations of one posted voucher. The parent document owns identity, scope and lifecycle.',
  'lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section_content.part.dart':
      'Pricing overview rows share parent product scope, selection and detail state; no independent paged route.',
  'lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_management_body.part.dart':
      'Assigned pricing rules share parent product scope, selection and detail state; no independent paged route.',
  'lib/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab_content.part.dart':
      'Quantity rows share parent product scope, selection and detail state; no independent paged route.',
  'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_impact_preview.dart':
      'Read-only impact preview within a product cost dialog; no independent route.',
  'lib/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart':
      'Local child relationship table scoped to one product type; selection and search stay within its parent.',
  'lib/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart':
      'Shared sales-unit rows are scoped to product details and its tab/selection controller; no independent route.',
};

const editorExceptions = <CrudException>[
  CrudException(
    'lib/app/features/inventory/reorder_levels/presentation/reorder_dialogs.dart',
    CrudExceptionType.compositeDocument,
    'B9 bulk fill and source-copy preview stage many cells; no entity writes inside the dialogs.',
    addedOn: '2026-12-26',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/barcodes/presentation/sections/barcode_factory_dialog.dart',
    CrudExceptionType.compositeDocument,
    'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_form_content.dart',
    CrudExceptionType.compositeDocument,
    'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_dialog.dart',
    _debt,
    'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
    plannedFix:
        'CAT-02: review shared editor lifecycle for product-scoped forms.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_form.dart',
    _debt,
    'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
    plannedFix:
        'CAT-02: review shared editor lifecycle for product-scoped forms.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_history_dialog.dart',
    CrudExceptionType.readOnlyLog,
    'Read-only product-cost history; no independent entity save lifecycle.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_impact_preview.dart',
    CrudExceptionType.compositeDocument,
    'Read-only computed impact rows within the product-cost transaction preview.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart',
    _debt,
    'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
    plannedFix:
        'CAT-02: review shared editor lifecycle for product-scoped forms.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart',
    _debt,
    'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
    plannedFix:
        'CAT-02: review shared editor lifecycle for product-scoped forms.',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/variants/presentation/sections/variant_matrix_panel_state.part.dart',
    CrudExceptionType.compositeDocument,
    'Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit.',
  ),
  CrudException(
    'lib/app/features/pricing/price_lists/presentation/price_list_editor_loader.dart',
    _debt,
    'Existing initial load/error dialog wrapper; preserve load context, then delegate editor lifecycle.',
    plannedFix:
        'Migrate the owning feature editor or loading wrapper to shared lifecycle.',
  ),
  CrudException(
    'lib/app/features/pricing/price_rules/presentation/price_rule_editor_loader.dart',
    _debt,
    'Existing initial load/error dialog wrapper; preserve load context, then delegate editor lifecycle.',
    plannedFix:
        'Migrate the owning feature editor or loading wrapper to shared lifecycle.',
  ),
  CrudException(
    'lib/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart',
    _debt,
    'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix:
        'Migrate the owning feature editor or loading wrapper to shared lifecycle.',
  ),
  CrudException(
    'lib/app/features/print_templates/presentation/print_template_editor_dialog.dart',
    _debt,
    'Existing independent editor; migrate lifecycle retaining fields, permission and domain save result.',
    plannedFix:
        'Migrate the owning feature editor or loading wrapper to shared lifecycle.',
  ),
  CrudException(
    'lib/app/features/print_templates/presentation/print_template_json_import_dialog.dart',
    CrudExceptionType.workflowDialog,
    'The approved import flow validates a transfer file, reviews it and creates a new template through the guarded save contract.',
    addedOn: '2026-12-21',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/print/presentation/print_panel.part.dart',
    CrudExceptionType.workflowDialog,
    'The approved save-as dialog collects a name for the composed print job without editing a persisted entity.',
    addedOn: '2026-12-21',
  ),
  CrudException(
    'lib/app/features/finance/payments/presentation/pages/receipt_payment_dialog.dart',
    CrudExceptionType.workflowDialog,
    'Collects payment instructions before invoice posting without persisting an independent entity.',
    addedOn: '2026-12-26',
  ),
  CrudException(
    'lib/app/features/purchasing/invoices/presentation/matrix/purchase_draft_lines_dialog.dart',
    CrudExceptionType.compositeDocument,
    'Edits draft lines inside the parent purchase invoice and saves through its editor; it has no independent entity lifecycle.',
    addedOn: '2026-12-23',
  ),
  CrudException(
    'lib/app/features/purchasing/invoices/presentation/widgets/form/purchase_entry_dialog.dart',
    CrudExceptionType.compositeDocument,
    'Collects one product\'s lines for the parent purchase invoice; nothing is persisted by the dialog.',
    addedOn: '2026-12-24',
  ),
];

const deprecatedExceptions = <CrudException>[
  CrudException(
    'lib/app/features/catalog/attributes/presentation/attributes_list_config.dart',
    _debt,
    'Attribute flow still passes the deprecated hide-delete option.',
    plannedFix: 'Migrate Attributes to canDelete and a localized reason.',
    detector: 'hide_delete',
  ),
  CrudException(
    'lib/app/features/catalog/categories/presentation/categories_list_config.dart',
    _debt,
    'Category flow still passes the deprecated hide-delete option.',
    plannedFix: 'Migrate Categories to canDelete and a localized reason.',
    detector: 'hide_delete',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_form.dart',
    _debt,
    'Market cost currency is an ID-based entity choice.',
    plannedFix: 'CAT-02: use CoreEntityPickerField for currency.',
    detector: 'entity_dropdown',
  ),
  CrudException(
    'lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart',
    _debt,
    'Product price currency is an ID-based entity choice.',
    plannedFix: 'CAT-02: use CoreEntityPickerField for currency.',
    detector: 'entity_dropdown',
  ),
  CrudException(
    'lib/app/features/catalog/size_systems/groups/presentation/widgets/size_group_editor_fields.dart',
    _debt,
    'Size-group gender selects a reference entity rather than an enum.',
    plannedFix: 'Migrate size group gender to the shared entity picker.',
    detector: 'entity_dropdown',
  ),
];

// Existing spacing findings retain the exact previous gate, not a blanket exemption.
const spacingExceptions = <String, int>{};
