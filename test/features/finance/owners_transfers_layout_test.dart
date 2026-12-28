import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_detail_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_page.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_editor.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_screen.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_page.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_editor_screen.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_editor_cubit.dart';
import '../../helpers/localized_app.dart';
import 'owners_transfers_fixtures.dart';

class _Settings extends Mock implements AppSettingsManager {}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        for (final screen in ['O1', 'O2', 'O3', 'O4', 'T1', 'T2', 'T3']) {
          testWidgets('$screen $width $direction dark=$dark', (tester) async {
            useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
            final auth = FixtureAccess();
            final access = await fixtureAccess(auth);
            final owners = FixtureOwners();
            final transfers = FixtureTransfers();
            final settings = _Settings();
            when(() => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')))
                .thenAnswer((_) async => width == 360 ? 'cards' : 'table');
            sl.registerSingleton<AppSettingsManager>(settings);
            sl.registerSingleton<OwnerRepository>(owners);
            sl.registerSingleton<TransferRepository>(transfers);
            final ownerPayments = FixtureOwnerPayments();
            final ownerPayment = OwnerPaymentCubit(ownerPayments, access, fixtureOwner);
            final transferEditor = TransferEditorCubit(transfers, access, fixtureTransfer);
            addTearDown(() async {
              await ownerPayment.close();
              await transferEditor.close();
              await access.close();
              await sl.reset();
            });
            final Widget page = switch (screen) {
              'O1' => OwnerListPage(createCubit: () => OwnerListCubit(owners, access, FlashMessages())),
              'O2' => OwnerEditor(repository: owners, access: access, original: fixtureOwner),
              'O3' => const OwnerListPage(id: 7),
              'O4' => OwnerPaymentEditor(cubit: ownerPayment, kind: OwnerMovementKind.contribution),
              'T1' => TransferListPage(createCubit: () => TransferListCubit(transfers, access, FlashMessages())),
              'T2' => TransferEditor(cubit: transferEditor, original: fixtureTransfer),
              _ => const TransferListPage(id: 15),
            };
            final isList = screen == 'O1' || screen == 'T1';
            final isDetail = screen == 'O3' || screen == 'T3';
            if (screen == 'O1') owners.pendingList = Completer<Either<Failure, PaginatedResult<Owner>>>();
            if (screen == 'T1') transfers.pendingList = Completer<Either<Failure, PaginatedResult<MoneyTransfer>>>();
            if (screen == 'O3') owners.pendingDetail = Completer<Either<Failure, Owner>>();
            if (screen == 'T3') transfers.pendingDetail = Completer<Either<Failure, MoneyTransfer>>();
            setScreenSize(tester, Size(width, 900));
            await tester.pumpWidget(buildTestApp(
              locale: Locale(direction == TextDirection.rtl ? 'ar' : 'en'),
              direction: direction, theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: BlocProvider<AccessCubit>.value(value: access, child: Scaffold(body: page))));
            await tester.pump();
            if (isList) {
              expect(tester.widget<ListPageTemplate>(find.byType(ListPageTemplate)).state, AppPageState.loading);
            } else if (isDetail) {
              expect(tester.widget<DetailPageTemplate>(find.byType(DetailPageTemplate)).state, AppPageState.loading);
            }
            owners.pendingList?.complete(Right(fixturePage([fixtureOwner])));
            transfers.pendingList?.complete(Right(fixturePage([fixtureTransfer])));
            owners.pendingDetail?.complete(Right(fixtureOwner));
            transfers.pendingDetail?.complete(Right(fixtureTransfer));
            owners.pendingList = null;
            transfers.pendingList = null;
            owners.pendingDetail = null;
            transfers.pendingDetail = null;
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            if (screen == 'O1' || screen == 'T1') {
              expect(find.byWidgetPredicate((w) => w is CrudListScreen), findsOneWidget);
            } else if (screen == 'O3' || screen == 'T3') {
              expect(find.byType(DetailPageTemplate), findsOneWidget);
            } else {
              expect(find.byType(EntityEditor), findsOneWidget);
            }
            if (isList) {
              await _listStates(tester, screen, auth, access, owners, transfers);
            } else if (isDetail) {
              await _detailStates(tester, screen, auth, access, owners, transfers);
            } else {
              await _editorStates(tester, screen, auth, access, owners, transfers, ownerPayments,
                ownerPayment, transferEditor);
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          });
        }
      }
    }
  }
}

Future<void> _listStates(WidgetTester tester, String screen, FixtureAccess auth, AccessCubit access,
    FixtureOwners owners, FixtureTransfers transfers) async {
  final template = find.byType(ListPageTemplate);
  final ctx = tester.element(template);
  final isOwner = screen == 'O1';
  final owner = isOwner ? ctx.read<OwnerListCubit>() : null;
  final transfer = isOwner ? null : ctx.read<TransferListCubit>();
  Future<void> search(String value) => isOwner
      ? owner!.setQuery(owner.state.query.withSearch(value))
      : transfer!.setQuery(transfer.state.query.withSearch(value));
  Future<void> refresh() => isOwner ? owner!.refresh() : transfer!.refresh();
  expect(tester.widget<ListPageTemplate>(template).state, AppPageState.content);
  await search('missing');
  await tester.pumpAndSettle();
  expect(find.byWidgetPredicate((w) => w is AppEmptyState &&
    w.titleKey == (isOwner ? PartyKeys.noResults : MoneyTransferKeys.noResults)), findsOneWidget);
  owners.empty = true;
  transfers.empty = true;
  await search('');
  await tester.pumpAndSettle();
  expect(find.byWidgetPredicate((w) => w is AppEmptyState &&
    w.titleKey == (isOwner ? OwnerKeys.empty : MoneyTransferKeys.empty)), findsOneWidget);
  owners.error = true;
  transfers.error = true;
  await refresh();
  await tester.pumpAndSettle();
  expect(tester.widget<ListPageTemplate>(template).refreshErrorKey, isNotNull);
  owners.error = false;
  transfers.error = false;
  owners.empty = false;
  transfers.empty = false;
  await refresh();
  await tester.pumpAndSettle();
  auth.grants = {Permissions.accounting.view};
  await access.retry();
  await tester.pumpAndSettle();
  expect(tester.widget<ListPageTemplate>(template).addAction, isNull);
  await _denied(tester, isOwner, auth, access);
}

Future<void> _detailStates(WidgetTester tester, String screen, FixtureAccess auth, AccessCubit access,
    FixtureOwners owners, FixtureTransfers transfers) async {
  final template = find.byType(DetailPageTemplate);
  final ctx = tester.element(template);
  final isOwner = screen == 'O3';
  final owner = isOwner ? ctx.read<OwnerDetailCubit>() : null;
  final transfer = isOwner ? null : ctx.read<TransferDetailCubit>();
  Future<void> reload() => isOwner ? owner!.load() : transfer!.load();
  expect(tester.widget<DetailPageTemplate>(template).state, AppPageState.content);
  owners.error = true;
  transfers.error = true;
  await reload();
  await tester.pumpAndSettle();
  expect(tester.widget<DetailPageTemplate>(template).state, AppPageState.error);
  owners.error = false;
  transfers.error = false;
  await reload();
  await tester.pumpAndSettle();
  auth.grants = {Permissions.accounting.view};
  await access.retry();
  await tester.pumpAndSettle();
  expect(tester.widget<DetailPageTemplate>(template).detailHeader!.actions, isEmpty);
  await _denied(tester, isOwner, auth, access);
}

Future<void> _denied(WidgetTester tester, bool isOwner, FixtureAccess auth, AccessCubit access) async {
  auth.grants = {};
  await access.retry();
  await tester.pumpAndSettle();
  if (isOwner) {
    expect(tester.widget<DetailPageTemplate>(find.byType(DetailPageTemplate)).state, AppPageState.error);
  } else {
    expect(find.byType(FinanceAccessPage), findsOneWidget);
  }
  expect(find.byWidgetPredicate((w) => w is CrudListScreen), findsNothing);
}

Future<void> _editorStates(WidgetTester tester, String screen, FixtureAccess auth, AccessCubit access,
    FixtureOwners owners, FixtureTransfers transfers, FixtureOwnerPayments payments,
    OwnerPaymentCubit ownerPayment, TransferEditorCubit transferEditor) async {
  final editor = find.byType(EntityEditor);
  EntityEditorConfig config() => tester.widget<EntityEditor>(editor).config;
  expect(config().isDirty(), isFalse);
  final label = switch (screen) {
    'O2' => OwnerKeys.percentage,
    'O4' => OwnerKeys.reference,
    _ => MoneyTransferKeys.notes,
  };
  final field = find.byWidgetPredicate((w) => w is AppTextField && w.labelKey == label);
  tester.widget<AppTextField>(field).controller.text = screen == 'O2' ? '26' : 'Changed';
  await tester.pumpAndSettle();
  expect(config().isDirty(), isTrue);
  await access.retry();
  await tester.pumpAndSettle();
  expect(config().isDirty(), isTrue);
  expect(config().canSave, isTrue, reason: 'Equivalent permission refresh must keep editing enabled.');
  late Future<Object?> operation;
  if (screen == 'O2') {
    owners.pending = Completer<Either<Failure, Owner>>();
    operation = config().onSave();
  } else if (screen == 'O4') {
    payments.pending = Completer<Either<Failure, int>>();
    operation = ownerPayment.submit(OwnerPaymentDraft(ownerId: 7, partyId: 9, branchId: 1,
      kind: OwnerMovementKind.contribution, date: DateTime.utc(2026, 12, 28),
      reason: const OwnerPaymentReason(3, 'Capital', OwnerMovementKind.contribution, 6),
      account: const OwnerBankAccount(1, 'Bank USD', 1, 'USD', 2, 1, 5),
      amount: Money.parse('2', 1), method: OwnerPaymentMethod.bankTransfer));
  } else {
    transfers.pending = Completer<Either<Failure, MoneyTransfer>>();
    operation = transferEditor.save(fixtureTransferDraft);
  }
  final writes = switch (screen) {
    'O2' => owners.writes,
    'O4' => payments.writes,
    _ => transfers.writes,
  };
  expect(writes, 1, reason: 'A real repository request must be in flight.');
  // Bloc emits on its stream; one pump drains the event and the next renders
  // the nested BlocBuilder. A busy spinner prevents pumpAndSettle here.
  for (var frame = 0; frame < 3 && !config().saving; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(config().saving, isTrue, reason: 'The in-flight operation must render busy.');
  expect(tester.widget<AppTextField>(field).enabled, isFalse);
  owners.pending?.complete(const Left(UnexpectedFailure()));
  payments.pending?.complete(const Left(UnexpectedFailure()));
  transfers.pending?.complete(const Left(UnexpectedFailure()));
  await operation;
  await tester.pumpAndSettle();
  expect(config().saving, isFalse);
  expect(config().isDirty(), isTrue);
  auth.grants = {Permissions.accounting.view};
  await access.retry();
  await tester.pumpAndSettle();
  expect(config().canSave, isFalse);
  expect(tester.widget<AppTextField>(field).enabled, isFalse);
  expect(config().isDirty(), isTrue);
}
