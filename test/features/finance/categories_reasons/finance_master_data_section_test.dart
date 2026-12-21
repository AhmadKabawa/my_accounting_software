import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/list_add_action.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_data_section.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import '../../../helpers/localized_app.dart';

class _Repository extends Mock implements FinanceMasterRepository {}
class _AccessRepository extends Mock implements AccessRepository {}

void main() {
  testWidgets('category and reason views expose different table columns',
      (tester) async {
    useTranslations(const Locale('en'));
    final access = AccessCubit(
      getMyAccess: GetMyAccessUseCase(_AccessRepository()),
    );
    final repository = _Repository();

    Future<void> pumpKind(FinanceMasterKind kind) async {
      final cubit = FinanceMasterCubit(
        repository,
        access,
        FlashMessages(),
        initialKind: kind,
      );
      final row = FinanceMasterRow(
        id: 1,
        kind: kind,
        name: 'Office',
        active: true,
        appliesTo: kind == FinanceMasterKind.paymentReason ? 'PAYMENT' : null,
        paymentType: kind == FinanceMasterKind.paymentReason
            ? 'SUPPLIER_PAYMENT'
            : null,
      );
      await tester.pumpWidget(
        buildTestApp(
          home: BlocProvider.value(
            value: access,
            child: Scaffold(
              body: Builder(
                builder: (context) => financeMasterDataSection(
                  CrudDataContext<
                    FinanceMasterRow,
                    FinanceMasterQuery,
                    FinanceMasterCubit
                  >(
                    context: context,
                    mode: AppViewMode.table,
                    rows: [row],
                    total: 1,
                    query: FinanceMasterQuery(kind: kind),
                    sortKey: null,
                    sortAscending: true,
                    onSort: (_) {},
                    permission: Permission.all,
                    loading: false,
                    refreshing: false,
                    failure: null,
                    busyIds: const {},
                    selectedIds: const {},
                    onSelectionChanged: null,
                    onRetry: () {},
                    onPageChanged: (_) {},
                    addAction: ListAddAction(
                      labelKey: CommonKeys.save,
                      permission: Permission.all,
                      onPressed: () {},
                    ),
                    cubit: cubit,
                    rowId: (value) => value.id,
                    itemLabel: (value) => value.name,
                    showAddAction: false,
                    showRowActions: false,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Office'), findsOneWidget);
      if (kind == FinanceMasterKind.expenseCategory) {
        expect(find.text(FinanceMasterKeys.appliesTo.en), findsNothing);
        expect(find.text(FinanceMasterKeys.paymentType.en), findsNothing);
      } else {
        expect(find.text(FinanceMasterKeys.appliesTo.en), findsOneWidget);
        expect(find.text(FinanceMasterKeys.paymentType.en), findsOneWidget);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await cubit.close();
    }

    await pumpKind(FinanceMasterKind.expenseCategory);
    await pumpKind(FinanceMasterKind.paymentReason);
    await access.close();
  });
}
