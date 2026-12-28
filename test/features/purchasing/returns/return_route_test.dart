import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/purchase_return_repository.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/purchase_return.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_draft.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/localized_app.dart';
import 'return_fixture.dart';

class _Access extends Mock implements AccessRepository {}

void main() {
  testWidgets(
    'the return route restores an allocated voucher and retries the same return',
    (tester) async {
      useTranslations(const Locale('en'));
      setScreenSize(tester, const Size(1200, 900));
      final repo = _Access();
      when(repo.getMyAccess).thenAnswer((_) async => Right(returnSnapshot()));
      final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
      await access.load();
      final returns = ReturnRepositoryFake()
        ..savedDraft = ReturnDraft(
          date: DateTime.utc(2026, 12, 28),
          requestId: ReturnDraft.newRequestId(),
          warehouse: 2,
          reason: 'Damaged',
          quantities: const {10: '1'},
          settlement: ReturnSettlement.cashRefund,
        )
        ..allocated = const ReturnRefund(42, 'REF-42', posted: true)
        ..postFailure = const NetworkFailure();
      sl.registerSingleton<PurchaseReturnRepository>(returns);
      final router = GoRouter(
        initialLocation: ReturnsRoutes.detailPath(7),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
          ShellRoute(
            builder: (_, _, child) => Scaffold(body: child),
            routes: ReturnsRoutes.build(access),
          ),
        ],
      );
      addTearDown(() async {
        router.dispose();
        await access.close();
        await sl.reset();
      });
      await tester.pumpWidget(
        buildTestApp(router: router, direction: TextDirection.ltr),
      );
      await tester.pumpAndSettle();

      Future<void> tryPosting() async {
        expect(find.text(ReturnKeys.retryPost.en), findsOneWidget);
        expect(find.text(ReturnKeys.voucher.en), findsOneWidget);
        expect(find.text(ReturnKeys.openRefund.en), findsNothing);
        expect(find.text(ReturnKeys.save.en), findsNothing);
        await tester.tap(find.text(ReturnKeys.retryPost.en));
        await tester.pumpAndSettle();
        await tester.tap(find.text(CommonKeys.confirm.en));
        await tester.pumpAndSettle();
      }

      await tryPosting();
      expect(returns.refundId, 42);
      expect(returns.posts, 1);
      router.go('/');
      await tester.pumpAndSettle();
      router.go(ReturnsRoutes.detailPath(7));
      await tester.pumpAndSettle();
      returns.postFailure = null;
      await tryPosting();
      expect(returns.links, 1);
      expect(returns.posts, 2);
      expect(find.text(ReturnKeys.posted.en), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
