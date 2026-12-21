import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar_sort.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';

class _Query implements PagedQuery<_Query> {
  const _Query(this.kind);

  final String kind;

  @override
  String get search => '';

  @override
  int get page => 1;

  @override
  int get pageSize => 25;

  @override
  bool get hasActiveFilters => false;

  @override
  _Query withSearch(String value) => this;

  @override
  _Query withPage(int value) => this;

  @override
  _Query cleared() => this;
}

class _Cubit extends Mock implements PagedListCubit<int, _Query, void> {}

CrudListConfig<int, _Query, _Cubit, void> _config({
  AppKey Function(_Query query)? addLabel,
  AppKey Function(_Query query)? searchHint,
}) => CrudListConfig(
  screenId: 'test',
  titleKey: CommonKeys.save,
  manageAccess: Permission.all,
  searchHintKey: CommonKeys.retry,
  addLabelKey: CommonKeys.save,
  addLabelKeyForQuery: addLabel,
  searchHintKeyForQuery: searchHint,
  createCubit: _Cubit.new,
  rowId: (row) => row,
  itemLabel: (row) => row.toString(),
  sort: CrudSortConfig<_Query, _Cubit>(
    current: (_) => const [],
    tableKey: (_) => null,
    tableAscending: (_) => true,
    apply: (_, _) {},
    applyTable: (_, _) {},
  ),
  filterControls: (_) => const [],
  activeFilters: (_) => const [],
  breadcrumb: (_) => const SizedBox.shrink(),
  dataSection: (_) => const SizedBox.shrink(),
);

void main() {
  group('query-aware CRUD labels', () {
    test('null overrides preserve the original static labels', () {
      final config = _config();
      const query = _Query('categories');

      expect(config.addLabelFor(query), CommonKeys.save);
      expect(config.searchHintFor(query), CommonKeys.retry);
    });

    test('optional labels follow the active query', () {
      final config = _config(
        addLabel: (query) => query.kind == 'reasons'
            ? CommonKeys.cancel
            : CommonKeys.save,
        searchHint: (query) => query.kind == 'reasons'
            ? CommonKeys.cancel
            : CommonKeys.retry,
      );

      expect(config.addLabelFor(const _Query('reasons')), CommonKeys.cancel);
      expect(
        config.searchHintFor(const _Query('categories')),
        CommonKeys.retry,
      );
    });
  });

  group('CrudCapabilities', () {
    test('uses safe shared defaults', () {
      const capabilities = CrudCapabilities();

      expect(capabilities.showCount, isTrue);
      expect(capabilities.showSearch, isTrue);
      expect(capabilities.showRefresh, isTrue);
      expect(capabilities.showStats, isTrue);
      expect(capabilities.showAddAction, isTrue);
      expect(capabilities.showRowActions, isTrue);
      expect(capabilities.duplicate, isTrue);
      expect(capabilities.bulkSelection, isTrue);
    });

    test('allows features to opt out independently', () {
      const capabilities = CrudCapabilities(
        showCount: false,
        showSearch: false,
        showRefresh: false,
        showStats: false,
        showAddAction: false,
        showRowActions: false,
        duplicate: false,
        bulkSelection: false,
      );

      expect(capabilities.showCount, isFalse);
      expect(capabilities.showSearch, isFalse);
      expect(capabilities.showRefresh, isFalse);
      expect(capabilities.showStats, isFalse);
      expect(capabilities.showAddAction, isFalse);
      expect(capabilities.showRowActions, isFalse);
      expect(capabilities.duplicate, isFalse);
      expect(capabilities.bulkSelection, isFalse);
    });
  });

  group('CrudSortConfig', () {
    test('forwards table sort values to the feature adapter', () {
      DataTableSort? applied;
      final config = CrudSortConfig<int, String>(
        current: (_) => const [],
        tableKey: (_) => null,
        tableAscending: (_) => true,
        apply: (_, _) {},
        applyTable: (_, sort) => applied = sort,
      );

      config.applyTable('feature-cubit', const DataTableSort('name', false));

      expect(applied?.key, 'name');
      expect(applied?.ascending, isFalse);
    });

    test('exposes the feature query sort projection', () {
      final config = CrudSortConfig<int, String>(
        current: (query) => [FilterBarSort('field-$query', true)],
        tableKey: (query) => 'table-$query',
        tableAscending: (_) => false,
        apply: (_, _) {},
        applyTable: (_, _) {},
      );

      expect(config.current(3).single.key, 'field-3');
      expect(config.tableKey(3), 'table-3');
      expect(config.tableAscending(3), isFalse);
    });
  });
}
