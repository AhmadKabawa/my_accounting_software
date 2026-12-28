import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/pos_terminals/domain/org_pos_models.dart';
import 'package:accounting_software/app/features/org/pos_terminals/domain/org_pos_repository.dart';
import 'package:accounting_software/app/features/org/pos_terminals/presentation/localization/org_pos_keys.dart';
import 'package:accounting_software/app/features/org/pos_terminals/presentation/org_pos_form_cubit.dart';
import 'package:accounting_software/app/features/org/pos_terminals/presentation/pages/org_pos_terminals_page.dart';
import 'package:accounting_software/app/features/org/pos_terminals/presentation/pages/org_pos_wizard_page.dart';
import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/localized_app.dart';

class _AccessRepository extends Mock implements AccessRepository {}

class _Settings extends Mock implements AppSettingsManager {}

const _terminal = OrgPosTerminal(
  id: 3,
  name: 'Front terminal',
  code: 'FRONT',
  active: true,
  hasOpenShift: true,
  cashbox: OrgPosReference(10, 'Till cashbox'),
  warehouse: OrgPosReference(20, 'Sales warehouse'),
  bank: OrgPosReference(30, 'Bank account'),
);
const _cashier = OrgPosCashier(
  employeeId: 7,
  employeeName: 'Assigned employee',
  userId: 'test-cashier',
  username: 'cashier.account',
  accountActive: true,
  assigned: true,
  isDefault: true,
  canAssign: true,
  canManageAssignment: true,
  hasOpenShift: true,
);
const _noAccount = OrgPosCashier(
  employeeId: 8,
  employeeName: 'Employee without account',
  accountActive: false,
  assigned: false,
  isDefault: false,
  canAssign: false,
  canManageAssignment: false,
  hasOpenShift: false,
);

PaginatedResult<T> _page<T>(List<T> items) => PaginatedResult(
  items: items,
  totalCount: items.length,
  currentPage: 1,
  totalPages: 1,
);

class _Repository extends Fake implements OrgPosRepository {
  @override
  String newCreationRequest() => 'request-${saves.length}';

  final queries = <(int, OrgPosTab, OrgPosQuery)>[];
  final saves = <(int, OrgPosDraft, String?)>[];

  @override
  Future<Either<Failure, OrgPosPage>> list(
    int branch,
    OrgPosTab tab,
    OrgPosQuery query,
  ) async {
    queries.add((branch, tab, query));
    return Right(
      tab == OrgPosTab.terminals
          ? OrgPosPage(_page<OrgPosRow>([_terminal]), const {
              OrgPosStatus.active: 1,
              OrgPosStatus.inactive: 0,
            })
          : OrgPosPage(_page<OrgPosRow>([_cashier, _noAccount]), const {
              OrgPosStatus.assigned: 1,
              OrgPosStatus.unassigned: 0,
              OrgPosStatus.noAccount: 1,
            }),
    );
  }

  @override
  Future<Either<Failure, PaginatedResult<OrgPosReference<int>>>> options(
    int branch,
    OrgPosReferenceKind kind,
    String search,
    int page,
  ) async => Right(_page([_terminal.reference]));

  @override
  Future<Either<Failure, PaginatedResult<OrgPosReference<String>>>>
  cashierOptions(int branch, String search, int page) async =>
      Right(_page([const OrgPosReference('test-cashier', 'cashier.account')]));

  @override
  Future<Either<Failure, int>> save(
    int branch,
    OrgPosDraft draft, {
    int? terminal,
    String? request,
  }) async {
    saves.add((branch, draft, request));
    return saves.length == 1 ? const Left(NetworkFailure()) : const Right(3);
  }
}

Future<AccessCubit> _access({bool grantsManage = true}) async {
  final repository = _AccessRepository();
  when(repository.getMyAccess).thenAnswer(
    (_) async => Right(
      AccessSnapshot(
        userId: 'manager',
        username: 'manager',
        email: null,
        isSuperAdmin: false,
        roles: const [],
        permissions: {if (grantsManage) Permissions.pos.manage},
        branches: const [
          AccessBranch(
            id: 1,
            code: 'BR',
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
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repository));
  await access.load();
  return access;
}

void main() {
  setUp(() {
    final settings = _Settings();
    when(
      () => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')),
    ).thenAnswer((_) async => null);
    sl.registerSingleton<AppSettingsManager>(settings);
  });
  tearDown(() async => sl.unregister<AppSettingsManager>());

  testWidgets('denies the route before reading the terminal directory', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final access = await _access(grantsManage: false);
    addTearDown(access.close);
    final repository = _Repository();
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: OrgPosTerminalsPage(
            access: access,
            repository: repository,
            messages: FlashMessages(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.queries, isEmpty);
  });

  testWidgets('desktop terminal list shows its configured references', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(1440, 900));
    final access = await _access();
    addTearDown(access.close);
    final repository = _Repository();
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: OrgPosTerminalsPage(
            access: access,
            repository: repository,
            messages: FlashMessages(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(_terminal.name), findsOneWidget);
    expect(find.text(_terminal.cashbox!.name), findsOneWidget);
    expect(find.text(_terminal.warehouse!.name), findsOneWidget);
    expect(find.text(_terminal.bank!.name), findsOneWidget);
    expect(repository.queries.single.$1, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'narrow RTL roster distinguishes accounts and employees without accounts',
    (tester) async {
      useTranslations(const Locale('ar'));
      setScreenSize(tester, const Size(390, 920));
      final access = await _access();
      addTearDown(access.close);
      final repository = _Repository();
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.rtl,
          textScale: 1.5,
          home: Scaffold(
            body: OrgPosTerminalsPage(
              access: access,
              repository: repository,
              messages: FlashMessages(),
              tab: OrgPosTab.cashiers,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.queries, isEmpty);
      final picker = tester.widget<CoreEntityPickerField<int>>(
        find.byType(CoreEntityPickerField<int>),
      );
      picker.onChanged([_terminal.id]);
      await tester.pumpAndSettle();
      expect(repository.queries.single.$3.terminal?.id, _terminal.id);
      expect(find.text(_cashier.username!), findsOneWidget);
      expect(find.text(_noAccount.employeeName), findsOneWidget);
      expect(find.text(OrgPosKeys.noAccount.ar), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  test('setup retains input and reuses the request on retry', () async {
    final access = await _access();
    addTearDown(access.close);
    final repository = _Repository();
    final form = OrgPosFormCubit(repository, access, 1);
    addTearDown(form.close);
    expect(form.canAdvance, isFalse);
    form.change(
      const OrgPosDraft(cashbox: OrgPosReference(10, 'Till cashbox')),
    );
    expect(form.canAdvance, isTrue);
    form.stepTo(1);
    expect(form.canAdvance, isFalse);
    form.change(
      form.state.draft.copyWith(
        name: _terminal.name,
        code: _terminal.code,
        warehouse: _terminal.warehouse,
        initialUser: const OrgPosReference('test-cashier', 'cashier.account'),
      ),
    );
    form.stepTo(2);
    final first = await form.submit();
    expect(first.isLeft(), isTrue);
    expect(form.state.draft.initialUser?.id, 'test-cashier');
    expect(await form.submit(), const Right(3));
    expect(repository.saves.first.$3, isNotNull);
    expect(repository.saves.first.$3, repository.saves.last.$3);
  });

  testWidgets('setup validates the dependent steps before writing anything', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(1280, 900));
    final access = await _access();
    addTearDown(access.close);
    final repository = _Repository();
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: OrgPosWizardPage(
            repository: repository,
            access: access,
            branch: 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final next = find.byWidgetPredicate(
      (widget) => widget is AppButton && widget.labelKey == OrgKeys.next,
    );
    expect(tester.widget<AppButton>(next).onPressed, isNull);
    tester
        .widget<CoreEntityPickerField<int>>(
          find.byType(CoreEntityPickerField<int>),
        )
        .onChanged([3]);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(tester.widget<AppButton>(next).onPressed, isNull);
    final name = find.byWidgetPredicate(
      (widget) =>
          widget is AppTextField && widget.labelKey == OrgPosKeys.nameLabel,
    );
    final code = find.byWidgetPredicate(
      (widget) => widget is AppTextField && widget.labelKey == OrgPosKeys.code,
    );
    await tester.enterText(
      find.descendant(of: name, matching: find.byType(EditableText)),
      'Till A',
    );
    await tester.enterText(
      find.descendant(of: code, matching: find.byType(EditableText)),
      'A',
    );
    final warehouse = find.byWidgetPredicate(
      (widget) =>
          widget is CoreEntityPickerField<int> &&
          widget.label == OrgPosKeys.warehouse.en,
    );
    tester.widget<CoreEntityPickerField<int>>(warehouse).onChanged([3]);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.byType(CoreEntityPickerField<String>), findsOneWidget);
    expect(repository.saves, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
