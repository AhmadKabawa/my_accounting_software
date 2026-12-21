import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_pagination_bar.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/parties/presentation/dialogs/address_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/parties/presentation/party_stats_cubit.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/presentation/party_access.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_config.dart';
import 'package:accounting_software/app/features/parties/presentation/party_lookup_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/pages/party_list_page.dart';
import 'package:accounting_software/app/features/parties/presentation/pages/party_detail_page.dart';
import '../../helpers/localized_app.dart';

const _identityDraft = PartyDraft(type: PartyType.company, name: 'Example Co');
const _identity = PartyIdentity(id: 5, draft: _identityDraft, active: true);
PartyRole _row(PartyKind kind) => PartyRole(
  id: 7, partyId: 5, draft: PartyRoleDraft(kind: kind),
  active: true, party: _identity,
);
PaginatedResult<T> _page<T>(List<T> items) => PaginatedResult(
  items: items, totalCount: items.length, currentPage: 1, totalPages: 1,
);

class _FakeRepository implements PartiesRepository {
  int reads = 0;
  int writes = 0;
  final queries = <PartyQuery>[];
  bool exact = true;
  bool pagedAddresses = false;
  final noteQueries = <(int, SupplierNoteStatus?, int, int)>[];
  final addressQueries = <(int, int, int)>[];
  Completer<Either<Failure, PaginatedResult<PartyRole>>>? pending;

  @override
  Future<Either<Failure, PaginatedResult<PartyRole>>> roles(
    PartyKind kind, PartyQuery query,
  ) async {
    reads++;
    queries.add(query);
    final next = pending;
    pending = null;
    return next != null ? await next.future : Right(PaginatedResult(
      items: [_row(kind)], totalCount: query.active == true ? 8 :
          query.active == false ? 2 : 10, currentPage: query.page,
      totalPages: 1, totalIsExact: exact,
    ));
  }
  @override
  Future<Either<Failure, PartyRole>> role(PartyKind kind, int id) async {
    reads++;
    return Right(_row(kind));
  }
  @override
  Future<Either<Failure, PaginatedResult<PartyIdentity>>> parties(
    String search, int page,
  ) async => Right(_page([_identity]));
  @override
  Future<Either<Failure, PaginatedResult<PartyReference>>> references(
    PartyReferenceKind kind, String search, int page, {int? supplierId}
  ) async => Right(_page(<PartyReference>[]));
  @override
  Future<Either<Failure, PartyRole>> save(PartySaveRequest request) async {
    writes++;
    return Right(_row(request.role.kind));
  }
  @override
  Future<Either<Failure, PartyRole>> setActive(
    PartyKind kind, int roleId, bool active,
  ) async {
    writes++;
    return Right(_row(kind));
  }
  @override
  Future<Either<Failure, List<PartyBalance>>> balances(
    List<int> partyIds,
  ) async => const Right([]);
  @override
  Future<Either<Failure, PaginatedResult<CustomerAddress>>> addresses(
    int customerId, int page, {int pageSize = 25}
  ) async {
    addressQueries.add((customerId, page, pageSize));
    if (pagedAddresses) {
      return Right(PaginatedResult(
        items: [CustomerAddress(id: page, customerId: customerId,
          draft: CustomerAddressDraft(address: 'Address $page'))],
        totalCount: 2, totalPages: 2, currentPage: page,
      ));
    }
    return Right(_page(<CustomerAddress>[]));
  }
  @override
  Future<Either<Failure, CustomerAddress>> saveAddress(
    int customerId, CustomerAddressDraft draft, {int? addressId}
  ) async {
    writes++;
    return Right(CustomerAddress(id: 1, customerId: customerId, draft: draft));
  }
  @override
  Future<Either<Failure, PaginatedResult<SupplierNote>>> notes(
    int supplierId, SupplierNoteStatus? status, int page, {int pageSize = 25}
  ) async {
    noteQueries.add((supplierId, status, page, pageSize));
    return Right(_page(<SupplierNote>[]));
  }
  @override
  Future<Either<Failure, SupplierNote>> saveNote(
    int supplierId, SupplierNoteDraft draft, {int? noteId}
  ) async {
    writes++;
    return Right(SupplierNote(
      id: 1, supplierId: supplierId, draft: draft,
      status: SupplierNoteStatus.open, createdAt: DateTime.utc(2026),
    ));
  }
  @override
  Future<Either<Failure, SupplierNote>> setNoteStatus(
    int supplierId, int noteId, SupplierNoteStatus status,
  ) async {
    writes++;
    return const Left(UnexpectedFailure());
  }
}

class _Settings extends Mock implements AppSettingsManager {}

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      Right(AccessSnapshot(
        userId: 'test', username: 'test', email: null, isSuperAdmin: false,
        roles: [], permissions: {Permissions.parties.view},
        branches: [], warehouses: [], posTerminals: [],
      ));
}

void main() {
  late _FakeRepository repository;
  late bool ready;
  late Set<Permission> grants;
  late PartyAccess access;
  setUp(() {
    repository = _FakeRepository();
    ready = true;
    grants = {Permissions.parties.view};
    access = PartyAccess(ready: () => ready, can: grants.contains);
  });
  test('fail closed before any list request', () async {
    ready = false;
    final cubit = PartyListCubit(repository, access, PartyKind.supplier, FlashMessages());
    await cubit.load();
    expect(repository.reads, 0);
    expect(cubit.state.failure, isA<PermissionFailure>());
    await cubit.close();
  });
  test('read-only cubit rejects writes; purchaser may convert only', () async {
    final cubit = PartyDetailCubit(repository, access, PartyKind.supplier);
    const draft = PartyRoleDraft(kind: PartyKind.supplier);
    await cubit.save(const PartySaveRequest(
      party: _identityDraft, role: draft,
    ));
    expect(repository.writes, 0);
    grants.add(Permissions.purchasing.create);
    await cubit.save(const PartySaveRequest(
      party: _identityDraft, role: draft,
    ));
    expect(repository.writes, 0);
    await cubit.save(const PartySaveRequest(partyId: 5, role: draft));
    expect(repository.writes, 1);
    await cubit.close();
  });
  test('new search prevents older results from replacing it', () async {
    final cubit = PartyListCubit(repository, access, PartyKind.customer, FlashMessages());
    final pending = Completer<Either<Failure, PaginatedResult<PartyRole>>>();
    repository.pending = pending;
    final older = cubit.load();
    cubit.searchChanged('new');
    pending.complete(Right(_page([_row(PartyKind.customer)])));
    await older;
    expect(cubit.state.result, isNull);
    expect(cubit.state.query.search, 'new');
    await cubit.load();
    expect(cubit.state.result?.items.length, 1);
    await cubit.close();
  });
  test('lookup uses server paging and refuses missing access', () async {
    final cubit = PartyLookupCubit(repository, access, const PartyLookupArgs());
    await cubit.load();
    expect(cubit.state.items.single.id, 5);
    ready = false;
    await cubit.load();
    expect(cubit.state.failure, isA<PermissionFailure>());
    expect(cubit.state.items, isEmpty);
    await cubit.close();
  });
  test('summary cards use independent exact counts and never page length', () async {
    final stats = PartyStatsCubit(repository, access, PartyKind.customer);
    const party = PartyReference(id: 5, label: 'Example');
    await stats.load(const PartyQuery(search: 'Example', partyFilter: party,
      active: false, page: 3, pageSize: 50));
    expect(stats.state.counts, {'all': 10, 'active': 8, 'inactive': 2});
    expect(repository.queries, hasLength(3));
    expect(repository.queries.every((query) => query.page == 1 &&
      query.pageSize == 1 && query.partyFilter == party &&
      query.search == 'Example'), isTrue);
    repository.exact = false;
    await stats.load(const PartyQuery());
    expect(stats.state.counts.values.every((value) => value == null), isTrue);
    await stats.close();
  });

  test('both role lists use shared status and bulk flows without deletion', () {
    for (final kind in PartyKind.values) {
      final config = partyListConfig(kind, () => throw UnimplementedError());
      expect(config.flows?.hasStatus, isTrue);
      expect(config.flows?.hasDelete, isFalse);
      expect(config.bulk?.activate, isNotNull);
      expect(config.bulk?.deactivate, isNotNull);
      expect(config.bulk?.delete, isNull);
      expect(config.capabilities.bulkSelection, isTrue);
      expect(config.capabilities.showRowActions, isTrue);
      expect(config.capabilities.showAddAction, isTrue);
      expect(config.onAdd, isNull);
    }
  });

  test('customer load more appends without dropping earlier addresses', () async {
    final repository = _FakeRepository()..pagedAddresses = true;
    final cubit = PartyDetailCubit(repository, access, PartyKind.customer, roleId: 7);
    await cubit.load();
    await cubit.loadMoreAddresses();
    expect(cubit.state.addresses!.items.map((a) => a.id), [1, 2]);
    expect(cubit.state.addresses!.hasNextPage, isFalse);
    await cubit.close();
  });

  test('child pagination retains scope and resets page when size changes', () async {
    final customer = PartyDetailCubit(repository, access, PartyKind.customer, roleId: 7);
    await customer.load();
    await customer.loadChildren(page: 2);
    await customer.loadChildren(pageSize: 50);
    expect(repository.addressQueries.last, (7, 1, 50));
    expect(customer.state.childPageSize, 50);
    await customer.close();
    final supplier = PartyDetailCubit(repository, access, PartyKind.supplier, roleId: 7);
    await supplier.load();
    await supplier.loadChildren(status: SupplierNoteStatus.open, changeStatus: true);
    await supplier.loadChildren(pageSize: 10);
    expect(repository.noteQueries, contains((7, SupplierNoteStatus.open, 1, 10)));
    expect(repository.noteQueries, contains((7, SupplierNoteStatus.resolved, 1, 1)));
    expect(supplier.state.noteStatus, SupplierNoteStatus.open);
    await supplier.close();
  });

  testWidgets('address editor uses shared validation and returns persisted row', (tester) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(900, 900));
    grants.add(Permissions.parties.manage);
    final cubit = PartyDetailCubit(repository, access, PartyKind.customer, roleId: 7);
    await cubit.load();
    CustomerAddress? result;
    await tester.pumpWidget(buildTestApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () async {
        result = await showAppFormDialog<CustomerAddress>(context,
          (_) => AddressEditor(cubit: cubit));
      }, child: const Text('Open address'))))));
    await tester.tap(find.text('Open address'));
    await tester.pumpAndSettle();
    expect(find.byType(EntityEditor), findsOneWidget);
    await tester.tap(find.text(CommonKeys.save.en));
    await tester.pumpAndSettle();
    expect(repository.writes, 0);
    final address = find.byWidgetPredicate((widget) =>
      widget is AppTextField && widget.labelKey == PartyKeys.address);
    await tester.enterText(find.descendant(of: address,
      matching: find.byType(EditableText)), 'Example street');
    await tester.tap(find.text(CommonKeys.save.en));
    await tester.pumpAndSettle();
    expect(repository.writes, 1);
    expect(result?.draft.address, 'Example street');
    await tester.pumpWidget(const SizedBox.shrink());
    await cubit.close();
  });

  testWidgets('filter button exposes owner picker and page-size resets page', (tester) async {
    setScreenSize(tester, const Size(1200, 900));
    useTranslations(const Locale('en'));
    final settings = _Settings();
    when(() => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')))
        .thenAnswer((_) async => null);
    sl.registerSingleton<AppSettingsManager>(settings);
    addTearDown(() => sl.unregister<AppSettingsManager>());
    final accessCubit = AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()));
    await accessCubit.load();
    final cubit = PartyListCubit(repository, access, PartyKind.customer, FlashMessages());
    await tester.pumpWidget(buildTestApp(home: BlocProvider.value(value: accessCubit,
      child: Scaffold(body: PartyListPage(kind: PartyKind.customer,
        createCubit: () => cubit)))));
    await tester.pumpAndSettle();
    expect(find.text(CatalogUiKeys.filters.en), findsOneWidget);
    await tester.tap(find.text(CatalogUiKeys.filters.en));
    await tester.pumpAndSettle();
    final picker = tester.widget<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>));
    expect(picker.options.single.value, 5);
    picker.onChanged([5]);
    await tester.pumpAndSettle();
    expect(cubit.state.query.partyFilter?.id, 5);
    await cubit.setQuery(cubit.state.query.copyWith(page: 2));
    await tester.pumpAndSettle();
    final pagination = tester.widget<AppPaginationBar>(find.byType(AppPaginationBar));
    pagination.onPageSizeChanged!(50);
    await tester.pumpAndSettle();
    expect(cubit.state.query.page, 1);
    expect(cubit.state.query.pageSize, 50);
    expect(cubit.state.query.partyFilter?.id, 5);
    await tester.pumpWidget(const SizedBox.shrink());
    await accessCubit.close();
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        for (final kind in PartyKind.values) {
          testWidgets('list $kind $width $direction $brightness',
              (tester) async {
            setScreenSize(tester, Size(width, 900));
            final locale = direction == TextDirection.rtl
                ? const Locale('ar') : const Locale('en');
            useTranslations(locale);
            final settings = _Settings();
            when(() => settings.getViewMode(any(),
              deviceClass: any(named: 'deviceClass'),
            )).thenAnswer((_) async => null);
            sl.registerSingleton<AppSettingsManager>(settings);
            addTearDown(() => sl.unregister<AppSettingsManager>());
            final accessCubit = AccessCubit(
              getMyAccess: GetMyAccessUseCase(_AccessRepository()),
            );
            await accessCubit.load();
            await tester.pumpWidget(buildTestApp(
              home: BlocProvider.value(value: accessCubit,
                child: Scaffold(body: PartyListPage(kind: kind,
                  createCubit: () => PartyListCubit(
                    repository, access, kind, FlashMessages(),
                  ),
                ))),

              locale: locale, direction: direction,
              theme: brightness == Brightness.dark
                  ? AppTheme.dark() : AppTheme.light(),
            ));
            await tester.pumpAndSettle();
            expect(find.text(_identityDraft.name), findsWidgets);
            final add = kind == PartyKind.supplier
                ? PartyKeys.newSupplier : PartyKeys.newCustomer;
            expect(find.text(direction == TextDirection.rtl ? add.ar : add.en),
                findsNothing);
            expect(find.byType(Scaffold), findsOneWidget);
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await accessCubit.close();
          });
          testWidgets('detail $kind $width $direction $brightness',
              (tester) async {
            setScreenSize(tester, Size(width, 900));
            final locale = direction == TextDirection.rtl
                ? const Locale('ar') : const Locale('en');
            useTranslations(locale);
            final cubit = PartyDetailCubit(repository, access, kind, roleId: 7);
            await cubit.load();
            await tester.pumpWidget(buildTestApp(
              home: BlocProvider.value(value: cubit,
                child: const Scaffold(body: PartyDetailPage())),
              locale: locale, direction: direction,
              theme: brightness == Brightness.dark
                  ? AppTheme.dark() : AppTheme.light(),
            ));
            await tester.pumpAndSettle();
            expect(find.text(_identityDraft.name), findsWidgets);
            final edit = direction == TextDirection.rtl
                ? PartyKeys.edit.ar : PartyKeys.edit.en;
            expect(find.text(edit), findsNothing);
            expect(find.byType(Scaffold), findsOneWidget);
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await cubit.close();
          });
        }
      }
    }
  }
}
