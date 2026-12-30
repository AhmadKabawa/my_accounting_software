import 'dart:async';

import 'package:accounting_software/app/features/admin/presentation/admin_user_detail_page.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:accounting_software/app/features/admin/domain/admin_models.dart';
import 'package:accounting_software/app/features/admin/domain/admin_repository.dart';
import 'package:accounting_software/app/features/admin/presentation/admin_keys.dart';
import 'package:accounting_software/app/features/admin/presentation/admin_widgets.dart';
import 'package:accounting_software/app/features/admin/presentation/routing/admin_go_routes.dart';
import 'package:accounting_software/app/features/admin/presentation/routing/admin_routes.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/memory_storage.dart';

const _id = '5d5d968e-578a-4a75-9407-c78343796e33';
const _cashier = AdminRole(1, 'CASHIER', 'Cashier', system: true);
const _manager = AdminRole(2, 'MANAGER', 'Manager', system: true);
const _super = AdminRole(
  3,
  'SUPER_ADMIN',
  'System administrator',
  system: true,
);
const _branch = AdminChoice(1, 'MAIN', 'Main branch');
const _grant = AdminBranchGrant(1);

class _Access implements AccessRepository {
  const _Access(this.allowed);
  final bool allowed;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'administrator',
      username: 'administrator',
      email: null,
      isSuperAdmin: true,
      roles: const [],
      permissions: {if (allowed) AdminRoutes.permission},
      branches: const [],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

class _Repository extends Fake implements AdminRepository {
  static const userRecord = AdminUser(
    id: _id,
    username: 'shop.user',
    name: 'Shop employee',
    active: true,
    mustChangePassword: true,
    roles: [_cashier],
    branches: [_grant],
  );
  var reads = 0, creates = 0, lookups = 0, resets = 0, roleSaves = 0;
  AdminRole? roleSnapshot;
  Set<int>? writtenPermissions;
  AdminProvision? draft;
  AdminIssue? createError, resetError, roleSaveError;
  String? provisionResponse = _id;
  Completer<AdminUser>? afterReset;

  PaginatedResult<T> _page<T>(List<T> items) => PaginatedResult(
    items: items,
    totalCount: items.length,
    currentPage: 1,
    totalPages: 1,
  );

  @override
  Future<Either<Failure, PaginatedResult<AdminRole>>> roles(
    AdminQuery query,
  ) async {
    reads++;
    return Right(_page([_manager]));
  }

  @override
  Future<Either<Failure, PaginatedResult<AdminUser>>> users(
    AdminQuery query,
  ) async {
    reads++;
    return Right(_page([userRecord]));
  }

  @override
  Future<AdminUser> user(String id) async {
    reads++;
    if (resets > 0 && afterReset != null) return afterReset!.future;
    return userRecord;
  }

  @override
  Future<AdminRole> role(int id) async {
    reads++;
    return _manager;
  }

  @override
  Future<List<AdminRole>> roleChoices() async => [_cashier, _manager, _super];
  @override
  Future<List<AdminChoice>> branchChoices() async => [_branch];
  @override
  Future<List<AdminPermission>> permissions() async => const [
    AdminPermission(1, 'pos.manage', 'Manage point of sale', 'pos', null),
  ];
  @override
  Future<AdminParty> party(AdminPartySource source, int partyId) async =>
      AdminParty(partyId, 'Existing owner');
  @override
  Future<AdminUser?> userByUsername(String username) async {
    lookups++;
    return userRecord;
  }

  @override
  Future<String?> provision(
    AdminProvision draft,
    String temporaryPassword,
  ) async {
    creates++;
    this.draft = draft;
    if (createError case final issue?) throw issue;
    return provisionResponse;
  }

  @override
  Future<void> resetPassword(String userId, String temporaryPassword) async {
    resets++;
    if (resetError case final issue?) throw issue;
  }

  @override
  Future<void> saveRole({
    AdminRole? original,
    required String code,
    required String name,
    required String? description,
    required bool active,
    required Set<int> permissions,
  }) async {
    roleSaves++;
    roleSnapshot = original;
    writtenPermissions = permissions;
    if (roleSaveError case final issue?) throw issue;
  }
}

Future<GoRouter> _open(
  WidgetTester tester,
  _Repository repository,
  String path, {
  bool allowed = true,
  double width = 900,
  bool dark = false,
  bool arabic = false,
}) async {
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(_Access(allowed)));
  await access.load();
  final router = GoRouter(
    initialLocation: path,
    routes: [
      ShellRoute(
        builder: (_, _, child) => Scaffold(body: child),
        routes: [
          ...buildAdminGoRoutes(
            access: access,
            repository: () => repository,
            flash: FlashMessages.new,
          ),
        ],
      ),
      GoRoute(
        path: AccessRoutes.denied.path,
        builder: (_, _) => const Text('denied test route'),
      ),
    ],
  );
  addTearDown(() async {
    router.dispose();
    await access.close();
  });
  final locale = Locale(arabic ? 'ar' : 'en');
  useTranslations(locale);
  setScreenSize(tester, Size(width, 900));
  await tester.pumpWidget(
    buildTestApp(
      router: router,
      locale: locale,
      direction: arabic ? TextDirection.rtl : TextDirection.ltr,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _next(WidgetTester tester, AdminKeys action) async {
  final target = find.text(action.en).last;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _fillOwnerWizard(WidgetTester tester) async {
  final field = find.byWidgetPredicate(
    (w) => w is AppTextField && w.labelKey == AdminKeys.username,
  );
  await tester.enterText(
    find.descendant(of: field, matching: find.byType(EditableText)),
    'shop.user',
  );
  await _next(tester, AdminKeys.next);
  final roles = tester.widget<AdminRolePicker>(find.byType(AdminRolePicker));
  expect(roles.choices.map((role) => role.code), ['MANAGER', 'SUPER_ADMIN']);
  roles.onChanged({_manager.id});
  await tester.pumpAndSettle();
  await _next(tester, AdminKeys.next);
  tester
      .widget<AdminBranchFields>(find.byType(AdminBranchFields))
      .onChanged(_grant);
  await tester.pumpAndSettle();
  await _next(tester, AdminKeys.next);
}

void main() {
  setUp(() {
    sl.registerSingleton(AppSettingsManager(storage: MemoryStorage()));
  });
  tearDown(() => sl.unregister<AppSettingsManager>());

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final arabic in [true, false]) {
      for (final dark in [true, false]) {
        testWidgets('admin routes at $width ar=$arabic dark=$dark', (
          tester,
        ) async {
          final repo = _Repository();
          final router = await _open(
            tester,
            repo,
            AdminRoutes.users.path,
            width: width,
            dark: dark,
            arabic: arabic,
          );
          for (final (path, title) in [
            (AdminRoutes.users.path, AdminKeys.users),
            ('/admin/users/$_id', AdminKeys.user),
            (AdminRoutes.newUser.path, AdminKeys.addUser),
            (AdminRoutes.roles.path, AdminKeys.roles),
            ('/admin/roles/2', AdminKeys.role),
          ]) {
            router.go(path);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: path);
            expect(
              find.text(arabic ? title.ar : title.en),
              findsWidgets,
              reason: path,
            );
          }
        });
      }
    }
  }

  testWidgets('direct administrative links fail closed without users.manage', (
    tester,
  ) async {
    final repo = _Repository();
    final router = await _open(
      tester,
      repo,
      AdminRoutes.newUser.path,
      allowed: false,
    );
    for (final path in [
      '/admin/users',
      '/admin/users/$_id',
      '/admin/users/new',
      '/admin/roles',
      '/admin/roles/2',
      '/admin/roles/new',
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AccessRoutes.denied.path,
      );
    }
    expect(repo.reads, 0);
  });

  testWidgets(
    'owner account creation uses the same party, reveals once without a returned ID',
    (tester) async {
      final repo = _Repository()..provisionResponse = null;
      await _open(tester, repo, AdminRoutes.grant(37, owner: true));
      await _fillOwnerWizard(tester);
      await _next(tester, AdminKeys.create);
      expect(repo.creates, 1);
      expect(repo.draft?.partyId, 37);
      expect(repo.draft?.name, '');
      expect(repo.draft?.branches.single.operate, isFalse);
      expect(find.text(AdminKeys.secretHint.en), findsOneWidget);
      await _next(tester, AdminKeys.done);
      expect(find.text(AdminKeys.secretHint.en), findsNothing);
      await _next(tester, AdminKeys.lookup);
      expect(repo.lookups, 1);
      expect(repo.creates, 1);
    },
  );

  testWidgets(
    'uncertain create reconciles the username without repeating the write',
    (tester) async {
      final repo = _Repository()..createError = AdminIssue.uncertain;
      await _open(tester, repo, AdminRoutes.grant(37, owner: true));
      await _fillOwnerWizard(tester);
      await _next(tester, AdminKeys.create);
      expect(find.text(AdminKeys.uncertain.en), findsOneWidget);
      expect(find.text(AdminKeys.secretHint.en), findsNothing);
      await _next(tester, AdminKeys.lookup);
      expect(repo.creates, 1);
      expect(repo.lookups, 1);
      expect(find.text(AdminKeys.found.en), findsOneWidget);
    },
  );

  testWidgets(
    'reset flag failure distinguishes successful password update and closes the reveal',
    (tester) async {
      final repo = _Repository()..resetError = AdminIssue.flagFailed;
      await _open(tester, repo, '/admin/users/$_id');
      await _next(tester, AdminKeys.reset);
      await _next(tester, AdminKeys.reset);
      expect(repo.resets, 1);
      expect(find.text(AdminKeys.flagFailed.en), findsWidgets);
      expect(find.text(AdminKeys.secretHint.en), findsOneWidget);
      await _next(tester, AdminKeys.done);
      expect(find.text(AdminKeys.secretHint.en), findsNothing);
    },
  );
  testWidgets('uncertain reset blocks old account actions during reload', (
    tester,
  ) async {
    final reload = Completer<AdminUser>();
    final repo = _Repository()
      ..resetError = AdminIssue.uncertain
      ..afterReset = reload;
    await _open(tester, repo, '/admin/users/$_id');
    await _next(tester, AdminKeys.reset);
    await tester.tap(find.text(AdminKeys.reset.en).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(repo.resets, 1);
    expect(find.text(AdminKeys.editAccess.en), findsNothing);
    expect(find.text(AdminKeys.reset.en), findsNothing);
    reload.complete(_Repository.userRecord);
    await tester.pumpAndSettle();
    expect(find.text(AdminKeys.uncertain.en), findsOneWidget);
    expect(find.text(AdminKeys.reset.en), findsOneWidget);
  });

  testWidgets(
    'row opens account details and the breadcrumb returns to the list',
    (tester) async {
      final repo = _Repository();
      await _open(tester, repo, AdminRoutes.users.path);
      await tester.tap(find.text('shop.user').first);
      await tester.pumpAndSettle();
      expect(find.byType(AdminUserDetailPage), findsOneWidget);
      await _next(tester, AdminKeys.users);
      expect(find.byType(AdminUserDetailPage), findsNothing);
    },
  );

  testWidgets(
    'role matrix sends complete changes once and disables saving a stale draft',
    (tester) async {
      final repo = _Repository()..roleSaveError = AdminIssue.conflict;
      await _open(tester, repo, '/admin/roles/2');
      final toggle = tester.widget<AppSwitch>(
        find.byWidgetPredicate(
          (widget) =>
              widget is AppSwitch &&
              widget.semanticsKey == AdminKeys.permissions,
        ),
      );
      toggle.onChanged!(true);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save').last);
      await tester.tap(find.text('Save').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(CommonKeys.confirm.en).last);
      await tester.pumpAndSettle();
      expect(repo.roleSaves, 1);
      expect(repo.roleSnapshot?.id, 2);
      expect(repo.roleSnapshot?.permissions, isEmpty);
      expect(repo.writtenPermissions, {1});
      expect(find.text(AdminKeys.conflict.en), findsOneWidget);
      final now = tester.widget<AppSwitch>(
        find.byWidgetPredicate(
          (widget) =>
              widget is AppSwitch &&
              widget.semanticsKey == AdminKeys.permissions,
        ),
      );
      expect(now.onChanged, isNull);
    },
  );
}
