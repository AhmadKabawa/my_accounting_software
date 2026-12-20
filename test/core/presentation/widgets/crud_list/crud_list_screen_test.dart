import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/bulk_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import '../../../../helpers/localized_app.dart';
import '../../../../helpers/memory_storage.dart';
import '../../../../helpers/test_key.dart';

const _title = TestKey('crud title');
const _search = TestKey('crud search');
const _add = TestKey('crud add');
const _failureKey = TestKey('crud load failure');
const _deletedKey = TestKey('crud deleted');

const _labels = CrudLabels(
  edit: _title,
  delete: _title,
  duplicate: _title,
  activate: _title,
  deactivate: _title,
  deleteConfirmationTitle: _title,
  deleteConfirmationMessage: _title,
  deactivateConfirmationTitle: _title,
  deactivateConfirmationMessage: _title,
);

enum _Effect { changed, ignored }

class _Query implements PagedQuery<_Query> {
  const _Query({this.search = '', this.page = 1, this.pageSize = 10});

  @override
  final String search;
  @override
  final int page;
  @override
  final int pageSize;

  @override
  bool get hasActiveFilters => search.isNotEmpty;

  @override
  _Query withSearch(String value) => _Query(search: value, pageSize: pageSize);

  @override
  _Query withPage(int value) =>
      _Query(search: search, page: value, pageSize: pageSize);

  @override
  _Query cleared() => _Query(pageSize: pageSize);
}

class _TestCubit extends PagedListCubit<String, _Query, _Effect> {
  _TestCubit()
    : super(initialQuery: const _Query(), flashMessages: FlashMessages());

  bool failNextFetch = false;
  Future<Either<Failure, PagedResult<String>>>? pendingFetch;
  int fetchCalls = 0;
  int deleteCalls = 0;
  List<String> rows = const ['alpha', 'beta'];

  @override
  Future<Either<Failure, PagedResult<String>>> fetch(_Query query) async {
    fetchCalls++;
    final pending = pendingFetch;
    if (pending != null) return pending;
    if (failNextFetch) {
      failNextFetch = false;
      return const Left(ServerFailure(messageKey: _failureKey));
    }
    return Right(
      PaginatedResult<String>(
        items: rows,
        totalCount: rows.length,
        currentPage: query.page,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(String item) async {
    deleteCalls++;
    return const Right(unit);
  }

  @override
  TestKey get deletedMessageKey => _deletedKey;

  @override
  _Effect buildMutationEffect(PagedMutationKind kind) => _Effect.changed;

  Future<void> mutate() => reloadAfterMutation(PagedMutationKind.updated);

  void sendIgnoredEffect() => emitEffect(_Effect.ignored);
}

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'crud-test',
      username: 'crud-test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: {Permissions.masterData.manage},
      branches: const [],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

CrudListConfig<String, _Query, _TestCubit, _Effect> _config({
  required _TestCubit Function() createCubit,
  void Function(BuildContext context)? onAdd,
  void Function(BuildContext context)? onMutated,
  bool Function(_Effect effect)? isMutationEffect,
  CrudFlowsConfig<String, _TestCubit>? flows,
  CrudBulkConfig<String, _TestCubit>? bulk,
  CrudCapabilities capabilities = const CrudCapabilities(),
  List<Widget> Function(CrudSlotContext<String, _Query, _TestCubit> slot)?
  extraToolbarActions,
  bool useCrudDataSection = false,
  List<Widget> Function(CrudSlotContext<String, _Query, _TestCubit> slot)?
  extraFilterControls,
  List<Widget> Function(CrudSlotContext<String, _Query, _TestCubit> slot)?
  headerExtras,
  Widget Function(CrudSlotContext<String, _Query, _TestCubit> slot)?
  statsBuilder,
  List<BulkAction> Function(
    CrudSlotContext<String, _Query, _TestCubit> slot,
    List<String> selected,
  )?
  extraBulkActions,
  void Function(CrudDataContext<String, _Query, _TestCubit> data)? onData,
}) => CrudListConfig<String, _Query, _TestCubit, _Effect>(
  screenId: 'crud.screen.test',
  titleKey: _title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: _search,
  addLabelKey: _add,
  onAdd: onAdd,
  createCubit: createCubit,
  rowId: (row) => row,
  itemLabel: (row) => row,
  sort: CrudSortConfig<_Query, _TestCubit>(
    current: (_) => const [],
    tableKey: (_) => null,
    tableAscending: (_) => true,
    apply: (_, _) {},
    applyTable: (_, _) {},
  ),
  filterControls: (_) => const [],
  activeFilters: (_) => const [],
  breadcrumb: (_) => const SizedBox.shrink(),
  capabilities: capabilities,
  onMutated: onMutated,
  isMutationEffect: isMutationEffect,
  flows: flows,
  bulk: bulk,
  extraToolbarActions: extraToolbarActions,
  extraFilterControls: extraFilterControls,
  headerExtras: headerExtras,
  statsBuilder: statsBuilder,
  extraBulkActions: extraBulkActions,
  dataSection: (data) {
    onData?.call(data);
    if (useCrudDataSection) {
      return CrudDataSection<String, _Query, _TestCubit>(
        data: data,
        columns: [
          DataTableColumn<String>(
            labelKey: _title,
            cellBuilder: (_, row) => Text(row),
          ),
        ],
        labels: _labels,
        statusColumn: CrudStatusColumnConfig<String>(
          labelKey: _title,
          isActive: (_) => true,
          badgeBuilder: (_, _) => const Text('active'),
        ),
        cardBuilder: (_, row) => Text('card $row'),
        gridBuilder: (_, row) => Text('grid $row'),
        icon: AppIcons.add,
        emptyTitleKey: _title,
        emptyDescriptionKey: _title,
        noResultsTitleKey: _title,
        noResultsDescriptionKey: _title,
      );
    }
    return AppDataView<String>(
      columns: [
        DataTableColumn<String>(
          labelKey: _title,
          cellBuilder: (_, row) => Text(row),
        ),
      ],
      rows: data.rows,
      rowId: data.rowId,
      mode: data.mode,
      loading: data.loading,
      refreshing: data.refreshing,
      errorKey: data.failure?.messageKey,
      onRetry: data.onRetry,
      selectedIds: data.selectedIds,
      onSelectionChanged: data.onSelectionChanged,
      cardBuilder: (_, row) => Text(row),
      gridItemBuilder: (_, row) => Text(row),
      page: data.query.page,
      pageSize: data.query.pageSize,
      totalCount: data.total,
      hasMore: data.query.page * data.query.pageSize < data.total,
      onPageChanged: data.onPageChanged,
    );
  },
);

Future<_TestCubit> _pump(
  WidgetTester tester, {
  required CrudListConfig<String, _Query, _TestCubit, _Effect> config,
  Size size = const Size(900, 760),
  TextDirection direction = TextDirection.rtl,
  double textScale = 1,
}) async {
  setScreenSize(tester, size);
  if (sl.isRegistered<AppSettingsManager>()) {
    await sl.unregister<AppSettingsManager>();
  }
  sl.registerSingleton<AppSettingsManager>(
    AppSettingsManager(storage: MemoryStorage()),
  );
  await tester.pumpWidget(
    buildTestApp(
      direction: direction,
      textScale: textScale,
      home: BlocProvider<AccessCubit>(
        create: (_) =>
            AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()))
              ..load(),
        child: CrudListScreen<String, _Query, _TestCubit, _Effect>(
          config: config,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return BlocProvider.of<_TestCubit>(
    tester.element(find.byType(ListPageTemplate)),
  );
}

Future<_TestCubit> _pumpFlowHost(
  WidgetTester tester,
  Widget Function(BuildContext context) child,
) async {
  final cubit = _TestCubit();
  await tester.pumpWidget(
    buildTestApp(
      home: BlocProvider<_TestCubit>.value(
        value: cubit,
        child: Builder(builder: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return cubit;
}

CrudFlowsConfig<String, _TestCubit> _flows({
  required Future<bool?> Function(
    BuildContext context, {
    String? item,
    bool duplicate,
  })
  showEditor,
  required Future<void> Function(_TestCubit cubit, {required bool isNew})
  onSaved,
  required Future<Either<Failure, Unit>> Function(_TestCubit cubit, String item)
  delete,
  required Future<Either<Failure, Unit>> Function(_TestCubit cubit, String item)
  activate,
  required Future<Either<Failure, Unit>> Function(_TestCubit cubit, String item)
  deactivate,
  bool Function(String item)? isActive,
}) => CrudFlowsConfig<String, _TestCubit>(
  showEditor: showEditor,
  onSaved: onSaved,
  itemLabel: (item) => item,
  delete: delete,
  activate: activate,
  deactivate: deactivate,
  labels: _labels,
  isActive: isActive ?? (_) => false,
);

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  tearDown(() async => sl.reset());

  testWidgets('shows loading until the first page is received', (tester) async {
    final page = Completer<Either<Failure, PagedResult<String>>>();
    setScreenSize(tester, const Size(900, 760));
    sl.registerSingleton<AppSettingsManager>(
      AppSettingsManager(storage: MemoryStorage()),
    );
    await tester.pumpWidget(
      buildTestApp(
        home: BlocProvider<AccessCubit>(
          create: (_) =>
              AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()))
                ..load(),
          child: CrudListScreen<String, _Query, _TestCubit, _Effect>(
            config: _config(
              createCubit: () => _TestCubit()..pendingFetch = page.future,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.widget<ListPageTemplate>(find.byType(ListPageTemplate)).state,
      AppPageState.loading,
    );
    page.complete(
      Right(
        PaginatedResult<String>(
          items: const ['alpha', 'beta'],
          totalCount: 2,
          currentPage: 1,
          totalPages: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListPageTemplate>(find.byType(ListPageTemplate)).state,
      AppPageState.content,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('loads content and preserves rows after a refresh failure', (
    tester,
  ) async {
    late _TestCubit cubit;
    cubit = await _pump(
      tester,
      config: _config(createCubit: () => _TestCubit()),
    );
    expect(find.text('alpha'), findsOneWidget);
    cubit
      ..failNextFetch = true
      ..refresh();
    await tester.pumpAndSettle();
    expect(find.text('alpha'), findsOneWidget);
    expect(find.text(_failureKey.en), findsOneWidget);
  });

  testWidgets('initial error can be retried into content', (tester) async {
    late _TestCubit cubit;
    cubit = await _pump(
      tester,
      config: _config(createCubit: () => _TestCubit()..failNextFetch = true),
    );
    expect(find.text(_failureKey.en), findsOneWidget);
    await tester.tap(find.text(CommonKeys.retry.en));
    await tester.pumpAndSettle();
    expect(find.text('alpha'), findsOneWidget);
    expect(cubit.fetchCalls, 2);
  });

  testWidgets('mutation callback runs only for matching effects', (
    tester,
  ) async {
    var mutationCount = 0;
    final cubit = await _pump(
      tester,
      config: _config(
        createCubit: _TestCubit.new,
        onMutated: (_) => mutationCount++,
        isMutationEffect: (effect) => effect == _Effect.changed,
      ),
    );
    await cubit.mutate();
    await tester.pumpAndSettle();
    expect(mutationCount, 1);
    cubit.sendIgnoredEffect();
    await tester.pumpAndSettle();
    expect(mutationCount, 1);
  });

  testWidgets('optional slots are empty by default and render independently', (
    tester,
  ) async {
    await _pump(tester, config: _config(createCubit: _TestCubit.new));
    expect(find.byKey(const ValueKey('toolbar-extra')), findsNothing);
    expect(find.byKey(const ValueKey('header-extra')), findsNothing);
    expect(find.byKey(const ValueKey('stats-extra')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    var filterSlotCalls = 0;
    await _pump(
      tester,
      config: _config(
        createCubit: _TestCubit.new,
        extraToolbarActions: (_) => [
          const Text('toolbar', key: ValueKey('toolbar-extra')),
        ],
        extraFilterControls: (_) {
          filterSlotCalls++;
          return const [SizedBox.shrink()];
        },
        headerExtras: (_) => [
          const Text('header', key: ValueKey('header-extra')),
        ],
        statsBuilder: (_) => const Text('stats', key: ValueKey('stats-extra')),
      ),
    );
    expect(find.byKey(const ValueKey('toolbar-extra')), findsOneWidget);
    expect(find.byKey(const ValueKey('header-extra')), findsOneWidget);
    expect(find.byKey(const ValueKey('stats-extra')), findsOneWidget);
    expect(filterSlotCalls, greaterThan(0));
  });

  for (final size in const [Size(360, 800), Size(800, 900), Size(1440, 900)]) {
    for (final direction in TextDirection.values) {
      testWidgets('hidden optional toolbar controls at ${size.width} $direction', (
        tester,
      ) async {
        var statsCalls = 0;
        await _pump(
          tester,
          size: size,
          direction: direction,
          config: _config(
            createCubit: _TestCubit.new,
            capabilities: const CrudCapabilities(
              showSearch: false,
              showRefresh: false,
              showStats: false,
            ),
            statsBuilder: (_) {
              statsCalls++;
              return const Text('Hidden stats');
            },
            headerExtras: (_) => const [Text('Header remains')],
            extraToolbarActions: (_) => const [Text('Action remains')],
          ),
        );
        final template = tester.widget<ListPageTemplate>(
          find.byType(ListPageTemplate),
        );
        expect(template.toolbar!.showSearch, isFalse);
        expect(template.toolbar!.onRefresh, isNull);
        expect(template.onRetry, isNotNull);
        expect(find.descendant(of: find.byType(FilterBar), matching: find.byType(TextField)), findsNothing);
        expect(statsCalls, 0);
        expect(find.text('Header remains'), findsOneWidget);
        expect(find.text('Action remains'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('add flow receives the provider context and saved callback', (
    tester,
  ) async {
    late _TestCubit cubit;
    var contextCanReadCubit = false;
    var savedCount = 0;
    final flows = CrudFlowsConfig<String, _TestCubit>(
      showEditor: (context, {item, duplicate = false}) async {
        contextCanReadCubit = identical(context.read<_TestCubit>(), cubit);
        return true;
      },
      onSaved: (current, {required isNew}) async {
        expect(identical(current, cubit), isTrue);
        savedCount++;
      },
      itemLabel: (item) => item,
      delete: (current, item) => current.delete(item),
      activate: (_, _) async => const Right(unit),
      deactivate: (_, _) async => const Right(unit),
      labels: _labels,
      isActive: (_) => false,
    );
    cubit = await _pump(
      tester,
      config: _config(createCubit: _TestCubit.new, flows: flows),
    );
    await tester.tap(find.text(_add.en));
    await tester.pumpAndSettle();
    expect(contextCanReadCubit, isTrue);
    expect(savedCount, 1);
  });

  testWidgets('duplicate capability and count are configurable', (
    tester,
  ) async {
    late CrudDataContext<String, _Query, _TestCubit> data;
    await _pump(
      tester,
      config: _config(
        createCubit: _TestCubit.new,
        capabilities: const CrudCapabilities(duplicate: false, showCount: true),
        onData: (value) => data = value,
      ),
    );
    expect(data.canDuplicate, isFalse);
    expect(
      tester.widget<ListPageTemplate>(find.byType(ListPageTemplate)).count,
      2,
    );
  });

  testWidgets('bulk config builds standard actions and dispatches to Cubit', (
    tester,
  ) async {
    var activated = 0;
    var deactivated = 0;
    var deleted = 0;
    final bulk = CrudBulkConfig<String, _TestCubit>(
      activateLabelKey: _add,
      deactivateLabelKey: _title,
      deleteLabelKey: _deletedKey,
      deactivateTitleKey: _title,
      deactivateMessageKey: _title,
      deleteTitleKey: _title,
      deleteMessageKey: _title,
      activate: (_, selected) async {
        activated += selected.length;
        return BulkResult<String>(
          successCount: selected.length,
          failures: const [],
        );
      },
      deactivate: (_, selected) async {
        deactivated += selected.length;
        return BulkResult<String>(
          successCount: selected.length,
          failures: const [],
        );
      },
      delete: (_, selected) async {
        deleted += selected.length;
        return BulkResult<String>(
          successCount: selected.length,
          failures: const [],
        );
      },
    );
    final cubit = await _pump(
      tester,
      config: _config(createCubit: _TestCubit.new, bulk: bulk),
    );
    cubit.selection.replace({'alpha'});
    cubit.setSelectionMode(true);
    await tester.pumpAndSettle();
    final actions = tester
        .widget<BulkActionBar>(find.byType(BulkActionBar))
        .actions;
    expect(actions, hasLength(3));
    await actions.first.onRun();
    expect(activated, 1);
    expect(deactivated, 0);
    expect(deleted, 0);
  });

  testWidgets('bulk config without status offers only delete', (tester) async {
    var deleted = 0;
    final bulk = CrudBulkConfig<String, _TestCubit>(
      deleteLabelKey: _deletedKey,
      deleteTitleKey: _title,
      deleteMessageKey: _title,
      delete: (_, selected) async {
        deleted += selected.length;
        return BulkResult<String>(
          successCount: selected.length,
          failures: const [],
        );
      },
    );
    final cubit = await _pump(
      tester,
      config: _config(createCubit: _TestCubit.new, bulk: bulk),
    );
    cubit.selection.replace({'alpha'});
    cubit.setSelectionMode(true);
    await tester.pumpAndSettle();
    final actions = tester
        .widget<BulkActionBar>(find.byType(BulkActionBar))
        .actions;
    expect(actions.map((action) => action.labelKey), [_deletedKey]);
    expect(actions.single.destructive, isTrue);
    expect(deleted, 0);
  });

  testWidgets('small feature config works with CrudDataSection and engine', (
    tester,
  ) async {
    final cubit = await _pump(
      tester,
      config: _config(createCubit: _TestCubit.new, useCrudDataSection: true),
    );
    await BlocProvider.of<ViewModeCubit>(
      tester.element(find.byType(ListPageTemplate)),
    ).select(AppViewMode.table);
    await tester.pumpAndSettle();
    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('beta'), findsOneWidget);
    expect(cubit.state.result?.items, ['alpha', 'beta']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('extra bulk actions are appended and executable', (tester) async {
    var runs = 0;
    final cubit = await _pump(
      tester,
      config: _config(
        createCubit: _TestCubit.new,
        extraBulkActions: (_, selected) => [
          BulkAction(
            labelKey: _deletedKey,
            icon: AppIcons.add,
            permission: Permissions.masterData.manage,
            onRun: () async {
              runs += selected.length;
            },
          ),
        ],
      ),
    );
    cubit.selection.replace({'alpha'});
    cubit.setSelectionMode(true);
    await tester.pumpAndSettle();
    final actions = tester
        .widget<BulkActionBar>(find.byType(BulkActionBar))
        .actions;
    expect(actions.map((action) => action.labelKey), contains(_deletedKey));
    await actions.single.onRun();
    expect(runs, 1);
  });

  testWidgets('count capability can explicitly hide the record count', (
    tester,
  ) async {
    await _pump(
      tester,
      config: _config(
        createCubit: _TestCubit.new,
        capabilities: const CrudCapabilities(showCount: false),
      ),
    );
    expect(
      tester.widget<ListPageTemplate>(find.byType(ListPageTemplate)).count,
      isNull,
    );
  });

  testWidgets('edit and duplicate call onSaved only after a saved editor', (
    tester,
  ) async {
    var editorResult = true;
    var savedCount = 0;
    final flows = _flows(
      showEditor: (_, {item, duplicate = false}) async => editorResult,
      onSaved: (_, {required isNew}) async {
        savedCount++;
      },
      delete: (cubit, item) => cubit.delete(item),
      activate: (_, _) async => const Right(unit),
      deactivate: (_, _) async => const Right(unit),
    );
    await _pumpFlowHost(tester, (context) {
      return Scaffold(
        body: Column(
          children: [
            TextButton(
              key: const ValueKey('edit'),
              onPressed: () => flows.edit(context, item: 'alpha'),
              child: const Text('edit'),
            ),
            TextButton(
              key: const ValueKey('duplicate'),
              onPressed: () =>
                  flows.edit(context, item: 'alpha', duplicate: true),
              child: const Text('duplicate'),
            ),
          ],
        ),
      );
    });
    await tester.tap(find.byKey(const ValueKey('edit')));
    await tester.pumpAndSettle();
    expect(savedCount, 1);
    editorResult = false;
    await tester.tap(find.byKey(const ValueKey('duplicate')));
    await tester.pumpAndSettle();
    expect(savedCount, 1);
  });

  testWidgets('delete confirmation and status activation are preserved', (
    tester,
  ) async {
    var activated = 0;
    var deactivated = 0;
    final flows = _flows(
      showEditor: (_, {item, duplicate = false}) async => false,
      onSaved: (_, {required isNew}) async {},
      delete: (cubit, item) => cubit.delete(item),
      activate: (_, _) async {
        activated++;
        return const Right(unit);
      },
      deactivate: (_, _) async {
        deactivated++;
        return const Right(unit);
      },
      isActive: (item) => item == 'active',
    );
    late _TestCubit cubit;
    cubit = await _pumpFlowHost(tester, (context) {
      return Scaffold(
        body: Column(
          children: [
            TextButton(
              key: const ValueKey('delete'),
              onPressed: () => flows.deleteItem(context, 'alpha'),
              child: const Text('delete'),
            ),
            TextButton(
              key: const ValueKey('inactive'),
              onPressed: () => flows.toggleStatus(context, 'inactive'),
              child: const Text('inactive'),
            ),
            TextButton(
              key: const ValueKey('active'),
              onPressed: () => flows.toggleStatus(context, 'active'),
              child: const Text('active'),
            ),
          ],
        ),
      );
    });
    await tester.tap(find.byKey(const ValueKey('delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CommonKeys.cancel.en));
    await tester.pumpAndSettle();
    expect(cubit.deleteCalls, 0);

    await tester.tap(find.byKey(const ValueKey('delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CommonKeys.confirm.en));
    await tester.pumpAndSettle();
    expect(cubit.deleteCalls, 1);

    await tester.tap(find.byKey(const ValueKey('inactive')));
    await tester.pumpAndSettle();
    expect(activated, 1);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('active')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CommonKeys.cancel.en));
    await tester.pumpAndSettle();
    expect(deactivated, 0);
    await tester.tap(find.byKey(const ValueKey('active')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(CommonKeys.confirm.en));
    await tester.pumpAndSettle();
    expect(deactivated, 1);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
  });

  testWidgets('flows without delete or status ignore those operations', (
    tester,
  ) async {
    final flows = CrudFlowsConfig<String, _TestCubit>(
      showEditor: (_, {item, duplicate = false}) async => false,
      onSaved: (_, {required isNew}) async {},
      itemLabel: (item) => item,
      labels: const CrudLabels(edit: _title),
    );
    expect(flows.hasDelete, isFalse);
    expect(flows.hasStatus, isFalse);
    final cubit = await _pumpFlowHost(
      tester,
      (context) => Scaffold(
        body: Column(
          children: [
            TextButton(
              key: const ValueKey('delete'),
              onPressed: () => flows.deleteItem(context, 'alpha'),
              child: const Text('delete'),
            ),
            TextButton(
              key: const ValueKey('status'),
              onPressed: () => flows.toggleStatus(context, 'alpha'),
              child: const Text('status'),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('status')));
    await tester.pumpAndSettle();
    expect(find.text(CommonKeys.confirm.en), findsNothing);
    expect(cubit.deleteCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor completion does not use a disposed BuildContext', (
    tester,
  ) async {
    final completion = Completer<bool?>();
    var savedCount = 0;
    final flows = _flows(
      showEditor: (_, {item, duplicate = false}) => completion.future,
      onSaved: (_, {required isNew}) async {
        savedCount++;
      },
      delete: (cubit, item) => cubit.delete(item),
      activate: (_, _) async => const Right(unit),
      deactivate: (_, _) async => const Right(unit),
    );
    late Future<void> editFuture;
    final cubit = await _pumpFlowHost(
      tester,
      (context) => Scaffold(
        body: TextButton(
          onPressed: () => editFuture = flows.edit(context, item: 'alpha'),
          child: const Text('begin edit'),
        ),
      ),
    );
    await tester.tap(find.text('begin edit'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    completion.complete(true);
    await editFuture;
    expect(savedCount, 0);
    await cubit.close();
  });

  testWidgets('view changes clear selection in narrow RTL at larger text', (
    tester,
  ) async {
    final cubit = await _pump(
      tester,
      size: const Size(280, 760),
      direction: TextDirection.rtl,
      textScale: 1.5,
      config: _config(
        createCubit: _TestCubit.new,
        extraBulkActions: (_, selected) => [
          BulkAction(
            labelKey: _title,
            icon: AppIcons.add,
            permission: Permissions.masterData.manage,
            onRun: () async {},
          ),
        ],
      ),
    );
    cubit.selection.replace({'alpha'});
    cubit.setSelectionMode(true);
    await tester.pumpAndSettle();
    expect(cubit.selection.state, {'alpha'});
    expect(find.byType(BulkActionBar), findsOneWidget);
    expect(
      tester.widget<BulkActionBar>(find.byType(BulkActionBar)).actions,
      hasLength(1),
    );
    final switcher = find.byType(ViewModeSwitcher);
    expect(switcher, findsOneWidget);
    await tester.tap(
      find.descendant(of: switcher, matching: find.byType(InkWell)).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MenuItemButton).first);
    await tester.pumpAndSettle();
    expect(cubit.selection.state, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
