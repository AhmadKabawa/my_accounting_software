import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/org/employees/domain/employees_repository.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_keys.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_editor.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employees_page.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/memory_storage.dart';
import '../../../helpers/screen_matrix.dart';

class _Access extends Mock implements AccessRepository {}

class _Repository implements EmployeesRepository {
  final requests = <String>[];

  @override
  Future<EmployeeSaveResult> save(
    EmployeeDraft draft, {
    Employee? original,
    required bool Function() authorized,
  }) async {
    requests.add(draft.requestId);
    return switch (requests.length) {
      1 => const EmployeeSaveResult(failure: NetworkFailure()),
      2 => const EmployeeSaveResult(
        failure: ValidationFailure(),
        createIssue: EmployeeCreateIssue.requestConflict,
      ),
      _ => const EmployeeSaveResult(createdId: 8),
    };
  }

  @override
  Future<Either<Failure, List<EmployeeParty>>> availableParties() async =>
      const Right([]);
  @override
  Future<Either<Failure, PaginatedResult<Employee>>> list(
    EmployeeQuery query,
    List<int> branches,
  ) async => Right(
    PaginatedResult(
      items: const [
        Employee(
          id: 8,
          partyId: 7,
          party: EmployeeParty(
            id: 7,
            name: 'Very long employee name for responsive layout',
          ),
          code: 'EMPLOYEE-VERY-LONG-CODE',
          job: 'Very long employee job title',
          branch: 4,
          branchName: 'Long branch name',
          active: true,
        ),
      ],
      totalCount: 1,
      totalPages: 1,
      currentPage: query.page,
    ),
  );
}

Future<AccessCubit> _access(bool canManage) async {
  final repo = _Access();
  when(repo.getMyAccess).thenAnswer(
    (_) async => Right(
      AccessSnapshot(
        userId: 'u',
        username: 'test',
        email: null,
        isSuperAdmin: false,
        roles: const [],
        permissions: {
          const Permission('hr.view'),
          const Permission('parties.view'),
          const Permission('hr.manage'),
          if (canManage) const Permission('parties.manage'),
        },
        branches: const [
          AccessBranch(
            id: 4,
            code: 'B',
            name: 'Branch',
            canView: true,
            canOperate: true,
          ),
        ],
        warehouses: const [],
        posTerminals: const [],
      ),
    ),
  );
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
  await access.load();
  return access;
}

void main() {
  testWidgets('one request per editor through disconnect and conflict', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final access = await _access(true);
    addTearDown(access.close);
    final repo = _Repository();
    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: EmployeeEditor(repository: repo, access: access),
      ),
    );
    final name = find.byWidgetPredicate(
      (w) => w is AppTextField && w.labelKey == EmployeeKeys.name,
    );
    await tester.enterText(name, 'Employee');
    await tester.pump();
    final editor = tester.widget<EntityEditor>(find.byType(EntityEditor));
    expect(await editor.config.onSave(), isA<EntityEditorFailure>());
    final conflict = await editor.config.onSave() as EntityEditorFailure;
    expect(conflict.messageKey, EmployeeKeys.requestConflict);
    expect(await editor.config.onSave(), isA<EntityEditorSuccess>());
    expect(repo.requests, hasLength(3));
    expect(repo.requests.toSet(), hasLength(1));
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('employee editor $width $direction dark=$dark', (
          tester,
        ) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final access = await _access(true);
          addTearDown(access.close);
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: EmployeeEditor(
                repository: _Repository(),
                access: access,
                original: const Employee(
                  id: 8,
                  partyId: 7,
                  party: EmployeeParty(
                    id: 7,
                    name: 'Very long employee name for responsive layout',
                  ),
                  code: 'EMPLOYEE-VERY-LONG-CODE',
                  job: 'Very long employee job title',
                  branch: 4,
                  active: true,
                ),
              ),
            ),
          );
          expect(find.byType(EmployeeEditor), findsOneWidget);
        });
        testWidgets('employees $width $direction dark=$dark', (tester) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final access = await _access(true);
          sl.registerFactory<FlashMessages>(FlashMessages.new);
          sl.registerSingleton<AppSettingsManager>(
            AppSettingsManager(storage: MemoryStorage()),
          );
          addTearDown(() async {
            await access.close();
            await sl.reset();
          });
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: EmployeesPage(
                repository: _Repository(),
                access: access,
                flashMessages: FlashMessages(),
              ),
            ),
          );
          expect(
            find.byWidgetPredicate((w) => w is CrudListScreen),
            findsOneWidget,
          );
        });
      }
    }
  }
  testWidgets('missing parties.manage hides add with a visible reason', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final access = await _access(false);
    sl.registerFactory<FlashMessages>(FlashMessages.new);
    sl.registerSingleton<AppSettingsManager>(
      AppSettingsManager(storage: MemoryStorage()),
    );
    addTearDown(() async {
      await access.close();
      await sl.reset();
    });
    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: EmployeesPage(
          repository: _Repository(),
          access: access,
          flashMessages: FlashMessages(),
        ),
      ),
    );
    expect(find.text(EmployeeKeys.add.en), findsNothing);
    expect(find.text(EmployeeKeys.missingPermissions.en), findsOneWidget);
  });
}
