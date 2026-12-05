import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/sizes_group_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/sizes_selected_group_card.dart';
import '../../helpers/localized_app.dart';

// Temporary CI-only probes; remove after the root cause is isolated.
// PR trigger provides an isolated run when API pushes do not emit push events.
void probe(String stage) {
  // ignore: avoid_print
  print('[probe] $stage');
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('A: hub and snapshots close', (tester) async {
    probe('A start');
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    probe('A before snapshots.close');
    await snapshots.close();
    probe('A after snapshots.close');
    probe('A before hub.close');
    await hub.close();
    probe('A after hub.close');
  }, timeout: const Timeout(Duration(seconds: 20)));

  testWidgets(
    'B: cubit construct and close without load',
    (tester) async {
      probe('B start');
      final f = _Fixture();
      final cubit = f.cubit();
      probe('B before cubit.close');
      await cubit.close();
      probe('B after cubit.close');
      probe('B before snapshots.close');
      await f.snapshots.close();
      probe('B after snapshots.close');
      probe('B before hub.close');
      await f.hub.close();
      probe('B after hub.close');
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'C: cubit load only; teardown is unawaited',
    (tester) async {
      probe('C start');
      final f = _Fixture();
      final cubit = f.cubit();
      addTearDown(() {
        probe('C teardown cubit.close');
        unawaited(cubit.close());
        unawaited(f.snapshots.close());
        unawaited(f.hub.close());
      });
      probe('C before cubit.load');
      await cubit.load();
      probe('C after cubit.load');
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets('D: load then await close chain', (tester) async {
    probe('D start');
    final f = _Fixture();
    final cubit = f.cubit();
    probe('D before cubit.load');
    await cubit.load();
    probe('D after cubit.load');
    probe('D before cubit.close');
    await cubit.close();
    probe('D after cubit.close');
    probe('D before snapshots.close');
    await f.snapshots.close();
    probe('D after snapshots.close');
    probe('D before hub.close');
    await f.hub.close();
    probe('D after hub.close');
  }, timeout: const Timeout(Duration(seconds: 20)));

  testWidgets(
    'E: load and close chain inside runAsync',
    (tester) async {
      probe('E start');
      final f = _Fixture();
      final cubit = f.cubit();
      probe('E before tester.runAsync');
      await tester.runAsync(() async {
        probe('E before cubit.load');
        await cubit.load();
        probe('E after cubit.load');
        probe('E before cubit.close');
        await cubit.close();
        probe('E after cubit.close');
        probe('E before snapshots.close');
        await f.snapshots.close();
        probe('E after snapshots.close');
        probe('E before hub.close');
        await f.hub.close();
        probe('E after hub.close');
      });
      probe('E after tester.runAsync');
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  test(
    'F: non-widget reference load and close',
    () async {
      probe('F start');
      final f = _Fixture();
      final cubit = f.cubit();
      probe('F before cubit.load');
      await cubit.load();
      probe('F after cubit.load');
      probe('F before cubit.close');
      await cubit.close();
      probe('F after cubit.close');
      probe('F before snapshots.close');
      await f.snapshots.close();
      probe('F after snapshots.close');
      probe('F before hub.close');
      await f.hub.close();
      probe('F after hub.close');
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'G: buildTestApp with light theme',
    (tester) async {
      probe('G start');
      probe('G before pumpWidget light');
      await tester.pumpWidget(
        buildTestApp(theme: AppTheme.light(), home: const Text('x')),
      );
      probe('G after pumpWidget light');
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'H: light, dark and theme factories in one test',
    (tester) async {
      probe('H start');
      probe('H before pumpWidget dark');
      await tester.pumpWidget(
        buildTestApp(theme: AppTheme.dark(), home: const Text('x')),
      );
      probe('H after pumpWidget dark');
      probe('H before AppTheme.light');
      AppTheme.light();
      probe('H after AppTheme.light');
      probe('H before AppTheme.dark');
      AppTheme.dark();
      probe('H after AppTheme.dark');
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'I: SizesGroupPicker with 13 groups',
    (tester) async {
      probe('I start');
      final groups = [for (var id = 1; id <= 13; id++) _group(id)];
      probe('I before pumpWidget');
      await tester.pumpWidget(
        buildTestApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SizesGroupPicker(
              groups: groups,
              readOnly: false,
              onSelected: (_) {},
            ),
          ),
        ),
      );
      probe('I after pumpWidget');
      probe('I before pump');
      await tester.pump();
      probe('I after pump');
      probe('I before pump 500ms');
      await tester.pump(const Duration(milliseconds: 500));
      probe('I after pump 500ms');
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'J: SizesSelectedGroupCard with ready state',
    (tester) async {
      probe('J start');
      final f = _Fixture();
      final cubit = f.cubit();
      probe('J before cubit.load');
      await cubit.load();
      probe('J after cubit.load');
      probe('J before pumpWidget');
      await tester.pumpWidget(
        buildTestApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SizesSelectedGroupCard(
              group: _group(1),
              state: cubit.state,
              cubit: cubit,
              readOnly: false,
            ),
          ),
        ),
      );
      probe('J after pumpWidget');
      probe('J before pump');
      await tester.pump();
      probe('J after pump');
      addTearDown(() {
        probe('J teardown cubit.close');
        unawaited(cubit.close());
        unawaited(f.snapshots.close());
        unawaited(f.hub.close());
      });
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );
}

class _Fixture {
  final hub = ProductPreviewHub();
  late final snapshots = ProductPreviewSnapshotStore(hub);

  SizesSectionCubit cubit() => SizesSectionCubit(
    productId: 7,
    repository: _Repository(),
    scope: ProductDetailsScope(
      productId: 7,
      readOnly: false,
      canManage: true,
      registry: ProductDraftRegistry(),
      previewHub: hub,
    ),
    previewSnapshots: snapshots,
  );
}

class _Repository implements SizesRepository {
  @override
  Future<Either<Failure, SizesSectionData>> load(int productId) async => Right(
    SizesSectionData(
      groups: [_group(1), _group(2)],
      sizes: [_size(11, 1), _size(22, 2)],
      selectedGroupIds: const {1},
      selectedSizeIds: const {11},
      variantSizeIds: const {},
      productTypeId: 1,
      genderIds: const {},
      suggestionLinks: const [],
    ),
  );

  @override
  Future<Either<Failure, List<SizeGroupSuggestionLink>>> getSuggestionLinks(
    int productTypeId,
  ) async => const Right([]);
}

ProductSizeGroup _group(int id) => ProductSizeGroup(
  id: id,
  name: 'Group $id',
  code: 'G$id',
  genderId: null,
  isActive: true,
);

ProductSizeOption _size(int id, int groupId) => ProductSizeOption(
  id: id,
  groupId: groupId,
  name: 'Size $id',
  code: 'S$id',
  sortOrder: id,
  isActive: true,
);
