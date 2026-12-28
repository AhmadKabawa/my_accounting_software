import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import '../../../presentation/finance_permissions.dart';
import '../financial_account_keys.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class FinancialAccountsRoutes {
  static const accounts = RouteItem('/finance/accounts', 'finance.accounts');
  static const accountsLabel = FinancialAccountKeys.accounts;
  static bool canRead(AccessCubit access) =>
      access.can(FinancePermissions.financialRead);

  static const all = <RouteItem>[accounts];
}
