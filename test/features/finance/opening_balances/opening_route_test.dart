import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/wizard_scaffold/wizard_scaffold.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_models.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_repository.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/localization/opening_keys.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_cubit.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_page.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_go_routes.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/routing/route_guards.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';
import 'opening_fixture.dart';

const fullAccess = {
  Permission('accounting.manage'),
  Permission('costs.view'),
  Permission('parties.view'),
  Permission('settings.manage'),
};

class _Access implements AccessRepository {
  _Access(this.permissions);
  Set<Permission> permissions;
  String user = 'accountant';

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: user,
      username: user,
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: permissions,
      branches: const [
        AccessBranch(
          id: 1,
          code: 'B',
          name: 'Test',
          canView: true,
          canOperate: true,
        ),
      ],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

Future<AccessCubit> _access(_Access repo) async {
  final cubit = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
  addTearDown(cubit.close);
  await cubit.load();
  return cubit;
}

OpeningCubit _flow(WidgetTester tester) =>
    tester.element(find.byType(WizardScaffold)).read<OpeningCubit>();

Future<void> _cash(OpeningCubit flow) async {
  await flow.goTo(OpeningStep.cash);
  flow.edit(
    (draft) => draft
      ..targetId = 2
      ..amount = '10'
      ..date = DateTime(2026, 12, 28),
  );
  flow.makePreview();
}

void main() {
  testWidgets('finance card and direct route keep production posting locked', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(1200, 900));
    final access = await _access(_Access(fullAccess));
    final fixture = OpeningFixture();
    sl.registerSingleton<OpeningRepository>(fixture);
    addTearDown(() => sl.unregister<OpeningRepository>());
    final router = GoRouter(
      initialLocation: FinanceRoutes.overview.path,
      routes: [
        ShellRoute(
          builder: (_, _, child) => Scaffold(body: child),
          routes: buildFinanceGoRoutes(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: access,
        child: buildTestApp(direction: TextDirection.ltr, router: router),
      ),
    );
    await tester.pumpAndSettle();
    final card = find.text(OpeningKeys.title.en);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      FinanceRoutes.openingBalances.path,
    );
    expect(protectedRoutes, contains(FinanceRoutes.openingBalances.path));
    final flow = _flow(tester);
    await _cash(flow);
    await tester.pumpAndSettle();
    final post = find.widgetWithText(AppButton, OpeningKeys.post.en);
    expect(tester.widget<AppButton>(post).onPressed, isNull);
    expect(find.text(OpeningKeys.blocked.en), findsOneWidget);
    await flow.goTo(OpeningStep.readiness);
    await tester.pumpAndSettle();
    expect(fixture.readinessReads, 1);
    expect(
      find.textContaining(OpeningKeys.stockedWithoutCost.en),
      findsOneWidget,
    );
    router.go(FinanceRoutes.overview.path);
    await tester.pumpAndSettle();
    router.go('/finance/opening-balances');
    await tester.pumpAndSettle();
    expect(find.byType(WizardScaffold), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, CommonKeys.cancel.en));
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      FinanceRoutes.overview.path,
    );
  });

  testWidgets(
    'equivalent access refresh preserves draft; relevant permission change purges it',
    (tester) async {
      useTranslations(const Locale('en'));
      final fixture = OpeningFixture();
      final accessRepo = _Access(fullAccess);
      final access = await _access(accessRepo);
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: BlocProvider.value(
              value: access,
              child: OpeningPage(repository: fixture),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final old = _flow(tester);
      await _cash(old);
      await tester.pumpAndSettle();
      await access.load();
      await tester.pumpAndSettle();
      expect(_flow(tester), same(old));
      expect(old.draft.amount, '10');
      accessRepo.permissions = {const Permission('finance.manage')};
      await access.load();
      await tester.pumpAndSettle();
      final current = _flow(tester);
      expect(current, isNot(same(old)));
      expect(current.allows(OpeningStep.readiness), isFalse);
      await current.goTo(OpeningStep.cash);
      expect(current.draft.amount, isEmpty);
    },
  );

  testWidgets(
    'critical dialog requires target name and recovers via read after timeout',
    (tester) async {
      useTranslations(const Locale('en'));
      setScreenSize(tester, const Size(1200, 900));
      final access = await _access(_Access(fullAccess));
      final fixture = OpeningFixture();
      final pending = Completer<OpeningResult>();
      var posts = 0;
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: BlocProvider.value(
              value: access,
              child: OpeningPage(
                repository: fixture,
                writer: (_) {
                  posts++;
                  return pending.future;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _cash(_flow(tester));
      await tester.pumpAndSettle();
      final button = find.widgetWithText(AppButton, OpeningKeys.post.en);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final dialog = find.byType(ConfirmDialogContent);
      final confirm = find.descendant(of: dialog, matching: button);
      expect(tester.widget<AppButton>(confirm).onPressed, isNull);
      await tester.enterText(
        find.descendant(of: dialog, matching: find.byType(EditableText)),
        'Test bank',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pump();
      expect(tester.widget<AppButton>(confirm).isLoading, isTrue);
      pending.complete(OpeningResult.unknown);
      await tester.pumpAndSettle();
      expect(find.text(OpeningKeys.unknown.en), findsOneWidget);
      final check = find.widgetWithText(AppButton, OpeningKeys.check.en);
      await tester.ensureVisible(check);
      await tester.tap(check);
      await tester.pumpAndSettle();
      expect(fixture.evidenceRequests, hasLength(1));
      expect(posts, 1);
    },
  );

  for (final (width, direction, dark, scale) in [
    (360.0, TextDirection.rtl, true, 1.3),
    (600.0, TextDirection.ltr, false, 1.0),
    (900.0, TextDirection.rtl, false, 1.0),
    (1200.0, TextDirection.ltr, true, 1.3),
  ]) {
    testWidgets('stock and readiness at $width $direction', (tester) async {
      useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
      final access = await _access(_Access(fullAccess));
      await pumpScreenMatrix(
        tester,
        width: width,
        direction: direction,
        dark: dark,
        textScale: scale,
        home: Scaffold(
          body: BlocProvider.value(
            value: access,
            child: OpeningPage(repository: OpeningFixture()),
          ),
        ),
      );
      final flow = _flow(tester);
      flow.chooseTarget(1);
      flow.chooseProduct(8);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await flow.goTo(OpeningStep.readiness);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
