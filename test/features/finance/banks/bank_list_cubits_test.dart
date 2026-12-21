import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';

class _Banks extends Mock implements BanksRepository {}

class _Access extends Mock implements AccessRepository {}

const _bank = Bank(id: 1, draft: BankDraft(name: 'Bank'), active: true);

void main() {
  late AccessCubit access;
  late _Banks repository;
  late _Access accessRepo;

  setUp(() {
    accessRepo = _Access();
    repository = _Banks();
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
  });
  tearDown(() => access.close());

  Future<void> grant(Set<Permission> permissions) async {
    when(accessRepo.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'u', username: 'u', email: null, isSuperAdmin: false,
        roles: [], permissions: permissions, warehouses: [], posTerminals: [],
        branches: const [
          AccessBranch(id: 3, code: 'A', name: 'A',
            canView: true, canOperate: false),
          AccessBranch(id: 4, code: 'B', name: 'B',
            canView: true, canOperate: true),
        ],
      ),
    ));
    await access.load();
  }

  test('banks reject reads and writes before an access snapshot', () async {
    final cubit = BanksListCubit(
      repository,
      BankAccess(access),
      FlashMessages(),
    );
    await cubit.load();
    expect(cubit.state.failure, isA<PermissionFailure>());
    final save = await cubit.save(const BankDraft(name: 'Bank'));
    expect(save.fold((failure) => failure, (_) => null),
        isA<PermissionFailure>());
    verifyZeroInteractions(repository);
    await cubit.close();
  });

  test('view-only access cannot manage or delete banks', () async {
    await grant({Permissions.finance.view});
    final grants = BankAccess(access);
    expect(grants.readAccounts, isTrue);
    expect(grants.manageBanks, isFalse);
    final cubit = BanksListCubit(repository, grants, FlashMessages());
    expect(cubit.canDelete(_bank), isFalse);
    await cubit.close();
  });

  test('master data management may maintain banks but not accounts', () async {
    await grant({Permissions.masterData.manage});
    final grants = BankAccess(access);
    expect(grants.manageBanks, isTrue);
    expect(grants.manageAccounts, isFalse);
    final cubit = BankAccountsCubit(repository, grants, FlashMessages(), _bank);
    await cubit.load();
    expect(cubit.state.failure, isA<PermissionFailure>());
    verifyZeroInteractions(repository);
    await cubit.close();
  });

  test('accounts reject view-only branch and other bank mutations', () async {
    await grant({Permissions.finance.manage});
    final grants = BankAccess(access);
    expect(grants.operatingBranchIds, [4]);
    final cubit = BankAccountsCubit(repository, grants, FlashMessages(), _bank);
    for (final draft in const [
      BankAccountDraft(bankId: 1, currencyId: 1, branchId: 3, name: 'A'),
      BankAccountDraft(bankId: 2, currencyId: 1, branchId: 4, name: 'B'),
    ]) {
      final result = await cubit.save(draft);
      expect(result.fold((failure) => failure, (_) => null),
          isA<PermissionFailure>());
    }
    verifyZeroInteractions(repository);
    await cubit.close();
  });
}
