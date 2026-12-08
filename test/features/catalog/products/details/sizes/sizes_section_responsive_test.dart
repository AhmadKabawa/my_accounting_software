import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/sizes_group_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/sizes_selected_group_card.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  const widths = [390.0, 768.0, 1366.0];
  const directions = [TextDirection.ltr, TextDirection.rtl];
  final themes = [AppTheme.light(), AppTheme.dark()];

  for (final width in widths) {
    for (final direction in directions) {
      for (final theme in themes) {
        testWidgets(
          'sizes group picker and long size labels render at $width, $direction, ${theme.brightness}',
          (tester) async {
            final groups = [
              for (var id = 1; id <= 14; id++)
                ProductSizeGroup(
                  id: id,
                  name: 'Central size group with a long name $id',
                  code: 'GROUP-CODE-EXTENDED-$id',
                  genderId: null,
                  isActive: true,
                ),
            ];
            final sizes = [
              for (var id = 1; id <= 14; id++)
                ProductSizeOption(
                  id: id,
                  groupId: 1,
                  name: 'Extended product size label $id',
                  code: 'SIZE-CODE-EXTREMELY-LONG-REFERENCE-$id',
                  sortOrder: id,
                  isActive: true,
                ),
            ];
            final hub = ProductPreviewHub();
            final snapshots = ProductPreviewSnapshotStore(hub);
            final cubit = SizesSectionCubit(
              productId: 7,
              repository: _SizesRepository(groups, sizes),
              scope: ProductDetailsScope(
                productId: 7,
                readOnly: false,
                canManage: true,
                registry: ProductDraftRegistry(),
                previewHub: hub,
              ),
              previewSnapshots: snapshots,
            );
            try {
              await cubit.load();

              setScreenSize(tester, Size(width, 900));
              await tester.pumpWidget(
                buildTestApp(
                  theme: theme,
                  direction: direction,
                  locale: const Locale('en'),
                  home: Scaffold(
                    body: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizesGroupPicker(
                              groups: groups.skip(1).toList(),
                              readOnly: false,
                              onSelected: (group) =>
                                  cubit.toggleGroup(group.id, true),
                            ),
                            SizesSelectedGroupCard(
                              group: groups.first,
                              state: cubit.state,
                              cubit: cubit,
                              readOnly: false,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 500));

              await tester.tap(find.byType(AppEntityPicker<int>).first);
              await tester.pumpAndSettle();
              expect(
                find.text('Central size group with a long name 2'),
                findsOneWidget,
              );
              await tester.tap(
                find.text('Central size group with a long name 2'),
              );
              await tester.pumpAndSettle();
              expect(cubit.state.selectedGroupIds, contains(2));
              final sizePickers = find.byType(AppEntityPicker<int>);
              expect(sizePickers, findsNWidgets(2));
              await tester.tap(sizePickers.last);
              await tester.pumpAndSettle();
              expect(
                find.textContaining('SIZE-CODE-EXTREMELY-LONG-REFERENCE'),
                findsWidgets,
              );
              await tester.tap(find.text('Extended product size label 1'));
              await tester.pumpAndSettle();
              await tester.tap(find.text('Done'));
              await tester.pumpAndSettle();
              expect(cubit.state.selectedSizeIds, contains(1));
              expect(tester.takeException(), isNull);
            } finally {
              // Stream cancellation must complete outside the widget test's FakeAsync zone.
              await tester.runAsync(() async {
                await cubit.close();
                await snapshots.close();
                await hub.close();
              });
            }
          },
          timeout: const Timeout(Duration(seconds: 60)),
        );
      }
    }
  }
}

class _SizesRepository implements SizesRepository {
  _SizesRepository(this.groups, this.sizes);

  final List<ProductSizeGroup> groups;
  final List<ProductSizeOption> sizes;

  @override
  Future<Either<Failure, SizesSectionData>> load(int productId) async => Right(
    SizesSectionData(
      groups: groups,
      sizes: sizes,
      selectedGroupIds: const {1},
      selectedSizeIds: const {},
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
