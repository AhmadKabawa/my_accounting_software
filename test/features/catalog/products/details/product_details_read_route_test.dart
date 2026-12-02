import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_route_guard.dart';

class _AccessRepository implements AccessRepository {
  _AccessRepository(this.result);

  final Either<Failure, AccessSnapshot> result;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => result;
}

AccessSnapshot _snapshot({Set<Permission> permissions = const <Permission>{}}) => AccessSnapshot(
  userId: 'test-user',
  username: 'test-user',
  email: null,
  isSuperAdmin: false,
  roles: [],
  permissions: permissions,
  branches: [],
  warehouses: [],
  posTerminals: [],
);

AccessCubit _access(Either<Failure, AccessSnapshot> result) =>
    AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository(result)));

GoRouter _router(
  AccessCubit access, {
  String initialLocation = '/catalog/products/7',
}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/catalog/products/new',
      redirect: (context, state) =>
          productCreateRedirect(access, () => true, context, state),
      builder: (context, state) =>
          const Scaffold(body: Text('create product')),
    ),
    GoRoute(
      path: '/catalog/products/:id',
      redirect: (context, state) =>
          productDetailsReadRedirect(access, () => true, context, state),
      builder: (context, state) =>
          const Scaffold(body: Text('readable product')),
    ),
    GoRoute(
      path: AccessRoutes.denied.path,
      builder: (context, state) => const Scaffold(body: Text('access denied')),
    ),
  ],
);

void main() {
  testWidgets('catalog.manage user can enter product creation', (tester) async {
    final access = _access(
      Right(_snapshot(permissions: {const Permission('catalog.manage')})),
    );
    final router = _router(access, initialLocation: '/catalog/products/new');

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('create product'), findsOneWidget);
    expect(find.text('access denied'), findsNothing);

    router.dispose();
    await access.close();
  });

  testWidgets('read-only user is denied creation but can read a product', (
    tester,
  ) async {
    final access = _access(Right(_snapshot()));
    final createRouter = _router(
      access,
      initialLocation: '/catalog/products/new',
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: createRouter));
    await tester.pumpAndSettle();

    expect(find.text('access denied'), findsOneWidget);
    createRouter.dispose();

    final detailsRouter = _router(access);
    await tester.pumpWidget(MaterialApp.router(routerConfig: detailsRouter));
    await tester.pumpAndSettle();

    expect(find.text('readable product'), findsOneWidget);
    expect(find.text('access denied'), findsNothing);

    detailsRouter.dispose();
    await access.close();
  });

  testWidgets('failed access snapshot denies product creation', (tester) async {
    final access = _access(const Left(ServerFailure()));
    final router = _router(access, initialLocation: '/catalog/products/new');

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('access denied'), findsOneWidget);
    expect(find.text('create product'), findsNothing);

    router.dispose();
    await access.close();
  });

  testWidgets('authenticated user without catalog.manage can read details', (
    tester,
  ) async {
    final access = _access(Right(_snapshot()));
    final router = _router(access);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('readable product'), findsOneWidget);
    expect(find.text('access denied'), findsNothing);

    router.dispose();
    await access.close();
  });

  testWidgets('failed access snapshot fails closed', (tester) async {
    final access = _access(const Left(ServerFailure()));
    final router = _router(access);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('access denied'), findsOneWidget);
    expect(find.text('readable product'), findsNothing);

    router.dispose();
    await access.close();
  });
}
