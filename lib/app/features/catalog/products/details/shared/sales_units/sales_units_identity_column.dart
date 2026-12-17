import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_widths.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_identity_cell.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';

SalesUnitsColumn<SalesUnitsTableRow<T>> salesUnitsIdentityColumn<T>({
  AppKey titleKey = SalesUnitsKeys.identityColumn,
}) =>
    SalesUnitsColumn<SalesUnitsTableRow<T>>(
      id: 'identity',
      titleKey: titleKey,
      width: SalesUnitsColumnWidths.identity,
      priority: DataTableColumnPriority.primary,
      controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
      displayCellBuilder: (context, row) =>
          SalesUnitsIdentityCell<T>(row: row),
    );
