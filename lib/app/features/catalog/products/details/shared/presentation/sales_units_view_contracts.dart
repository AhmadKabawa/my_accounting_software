/// Public details/shared bridge for independent sales-units tab owners.
///
/// The controller remains owned by sales_units; sibling detail folders import
/// this facade rather than depending on the sales_units folder directly.
export 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/localization/sales_units_keys.dart'
    show SalesUnitsKeys;
export 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_query.dart'
    show
        SalesUnitsQuery,
        SalesUnitsQuantityFilter,
        SalesUnitsSortKeys,
        SalesUnitsStatusFilter,
        SalesUnitsTab,
        SalesUnitsViewState;
export 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_view_controller.dart'
    show SalesUnitsViewController;
