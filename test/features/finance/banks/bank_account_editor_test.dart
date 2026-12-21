import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/dialogs/bank_account_editor.dart';
import '../../../helpers/localized_app.dart';

class _Repository extends Mock implements BanksRepository {}
class _Access extends Mock implements AccessRepository {}

const _bank = Bank(
  id: 1,
  draft: BankDraft(name: 'Main bank'),
  active: true,
);

const _original = BankAccount(
  id: 2,
  draft: BankAccountDraft(
    bankId: 1,
    currencyId: 3,
    branchId: 4,
    name: 'Current account',
    number: '12345',
  ),
  active: true,
  branch: BankReference(id: 4, name: 'Main branch', code: 'MAIN'),
  currency: BankReference(id: 3, name: 'US Dollar', code: 'USD'),
);

void main() {
  testWidgets('failed account save preserves editor values', (tester) async {
    useTranslations(const Locale('en'));
    final accessRepository = _Access();
    when(accessRepository.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'editor',
        username: 'editor',
        email: null,
        isSuperAdmin: false,
        roles: [],
        permissions: {Permissions.finance.manage},
        branches: const [
          AccessBranch(
            id: 4,
            code: 'MAIN',
            name: 'Main branch',
            canView: true,
            canOperate: true,
          ),
        ],
        warehouses: [],
        posTerminals: [],
      ),
    ));
    final access = AccessCubit(
      getMyAccess: GetMyAccessUseCase(accessRepository),
    );
    await access.load();

    final repository = _Repository();
    registerFallbackValue(_original.draft);
    when(
      () => repository.saveAccount(
        any(),
        original: any(named: 'original'),
      ),
    ).thenAnswer((_) async => const Left(ValidationFailure()));

    final cubit = BankAccountsCubit(
      repository,
      BankAccess(access),
      FlashMessages(),
      _bank,
    );
    await tester.pumpWidget(buildTestApp(
      home: Scaffold(
        body: BankAccountEditor(
          cubit: cubit,
          original: _original,
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));
    await tester.pumpAndSettle();

    expect(find.byType(EntityEditor), findsOneWidget);
    await tester.enterText(
      find.byType(EditableText).first,
      'Updated current account',
    );
    final saveButton = tester.widget<AppButton>(find.byType(AppButton).last);
    expect(saveButton.onPressed, isNotNull);
    await tester.tap(find.byType(AppButton).last);
    await tester.pumpAndSettle();

    verify(
      () => repository.saveAccount(
        const BankAccountDraft(
          bankId: 1,
          currencyId: 3,
          branchId: 4,
          name: 'Updated current account',
          number: '12345',
        ),
        original: _original,
      ),
    ).called(1);
    expect(
      tester.widget<EditableText>(find.byType(EditableText).first)
          .controller.text,
      'Updated current account',
    );
    expect(find.byType(EntityEditor), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    await cubit.close();
    await access.close();
  });
}
