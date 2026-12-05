import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/sizes_suggestion_comparison_panel.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets(
    'suggested additions remain pending until the user confirms them',
    (tester) async {
      final hub = ProductPreviewHub();
      final snapshots = ProductPreviewSnapshotStore(hub);
      final cubit = SizesSectionCubit(
        productId: 7,
        repository: _SizesRepository(),
        scope: ProductDetailsScope(
          productId: 7,
          readOnly: false,
          canManage: true,
          registry: ProductDraftRegistry(),
          previewHub: hub,
        ),
        previewSnapshots: snapshots,
      );
      await cubit.load();
      final comparisonVisible = cubit.stream.firstWhere(
        (state) => state.showSuggestionComparison,
      );
      hub.publish(
        IdentityPreviewSlice({
          'product_type_id': 2,
          'gender_ids': [5],
        }),
      );
      await comparisonVisible;

      await tester.pumpWidget(
        buildTestApp(
          theme: AppTheme.light(),
          direction: TextDirection.ltr,
          locale: const Locale('en'),
          home: BlocProvider.value(
            value: cubit,
            child: BlocBuilder<SizesSectionCubit, SizesSectionState>(
              builder: (context, state) => Scaffold(
                body: SizesSuggestionComparisonPanel(
                  state: state,
                  cubit: cubit,
                  readOnly: false,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Size suggestions changed'), findsOneWidget);
      expect(find.text('Group 2'), findsWidgets);
      expect(find.text('Size 22 · S22'), findsOneWidget);

      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pump();
      await tester.tap(find.byType(CheckboxListTile).last);
      await tester.pump();

      expect(cubit.state.selectedGroupIds, {1});
      expect(cubit.state.selectedSizeIds, {11});
      expect(cubit.state.pendingGroupIds, {2});
      expect(cubit.state.pendingSizeIds, {22});

      await tester.tap(find.text('Add selected'));
      await tester.pump();

      expect(cubit.state.selectedGroupIds, {1, 2});
      expect(cubit.state.selectedSizeIds, {11, 22});
      expect(cubit.state.showSuggestionComparison, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await cubit.close();
      await snapshots.close();
      await hub.close();
    },
  );
}

class _SizesRepository implements SizesRepository {
  @override
  Future<Either<Failure, SizesSectionData>> load(int productId) async =>
      Right(
        SizesSectionData(
          groups: [
            _group(1),
            _group(2),
          ],
          sizes: [
            _size(11, 1),
            _size(22, 2),
          ],
          selectedGroupIds: const {1},
          selectedSizeIds: const {11},
          variantSizeIds: const {},
          productTypeId: 1,
          genderIds: const {},
          suggestionLinks: const [
            SizeGroupSuggestionLink(
              sizeGroupId: 1,
              genderId: null,
              sortOrder: 1,
            ),
            SizeGroupSuggestionLink(
              sizeGroupId: 2,
              genderId: 5,
              sortOrder: 2,
            ),
          ],
        ),
      );

  @override
  Future<Either<Failure, List<SizeGroupSuggestionLink>>> getSuggestionLinks(
    int productTypeId,
  ) async => const Right([
    SizeGroupSuggestionLink(sizeGroupId: 1, genderId: null, sortOrder: 1),
    SizeGroupSuggestionLink(sizeGroupId: 2, genderId: 5, sortOrder: 2),
  ]);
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
