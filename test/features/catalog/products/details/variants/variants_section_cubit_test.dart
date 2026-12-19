import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_unit_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_options_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_unit_policy.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

void main() {
  test(
    'bulk selling-unit assignment updates editable rows and skips protected identities',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 702,
            sku: 'PROTECTED-702',
            productColorId: 7,
            sizeId: 10,
            unitId: 3,
            isProtected: true,
          ),
        ],
      );
      final cubit = fixture.cubit;
      cubit.selectSizeForNew(20);
      expect(cubit.addSelectedVariant(), isTrue);
      final draft = cubit.state.rows.last;

      final result = cubit.setUnitRows({
        cubit.state.rows.first.key,
        draft.key,
      }, 4);

      expect(result.executedCount, 1);
      expect(result.skippedCount, 1);
      expect(cubit.state.rows.first.unitId, 3);
      expect(cubit.state.rows.last.unitId, 4);
      await fixture.close();
    },
  );

  test(
    'bulk identifier regeneration updates automatic fields and skips protected or fully manual rows',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 701,
            sku: 'PROTECTED-701',
            productColorId: 7,
            sizeId: 10,
            isProtected: true,
          ),
        ],
      );
      final cubit = fixture.cubit;
      cubit.selectColorForNew('temp:color-a');
      cubit.selectSizeForNew(10);
      expect(cubit.addSelectedVariant(), isTrue);
      final automatic = cubit.state.rows.last;
      cubit.selectColorForNew('temp:color-b');
      cubit.selectSizeForNew(20);
      expect(cubit.addSelectedVariant(), isTrue);
      final manual = cubit.state.rows.last;
      cubit.updateSku(manual.key, 'MANUAL-SKU');
      cubit.updateVariantName(manual.key, 'Manual name');

      final result = cubit.regenerateAutomaticIdentifiers({
        cubit.state.rows.first.key,
        automatic.key,
        manual.key,
      });

      expect(result.executedCount, 1);
      expect(result.skippedCount, 2);
      expect(cubit.state.rows.first.sku, 'PROTECTED-701');
      expect(cubit.state.rows.first.sizeId, 10);
      expect(cubit.state.rows.last.sku, 'MANUAL-SKU');
      expect(cubit.state.rows.last.variantName, 'Manual name');
      await fixture.close();
    },
  );

  test(
    'renaming a draft color refreshes generated names but preserves manual names',
    () async {
      final fixture = await _Fixture.create();
      fixture.scope.ensure(ProductSectionKey.colors, () => _FakeColorManager());
      final cubit = fixture.cubit;
      cubit.selectColorForNew('temp:color-a');
      cubit.selectSizeForNew(10);
      expect(cubit.addSelectedVariant(), isTrue);
      final automatic = cubit.state.rows.single;
      cubit.selectColorForNew('temp:color-a');
      cubit.selectSizeForNew(20);
      expect(cubit.addSelectedVariant(), isTrue);
      final manual = cubit.state.rows.last;
      cubit.updateVariantName(manual.key, 'Custom display');

      final result = cubit.renameColor('temp:color-a', 'Midnight');

      expect(result, isNull);
      expect(cubit.state.rows.first.variantName, 'Midnight / Small');
      expect(cubit.state.rows.last.variantName, 'Custom display');
      expect(cubit.state.rows.first.sku, automatic.sku);
      expect(cubit.state.rows.last.isVariantNameManual, isTrue);
      await fixture.close();
    },
  );

  test(
    'renaming a saved color preserves saved SKU and protected row identity',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 700,
            sku: 'FIXED-700',
            productColorId: 7,
            sizeId: 10,
            isProtected: true,
          ),
        ],
      );
      fixture.scope.ensure(ProductSectionKey.colors, () => _FakeColorManager());
      fixture.hub.publish(
        ColorsPreviewSlice([
          {'key': 'id:7', 'id': 7, 'name': 'Navy'},
        ]),
      );
      await pumpEventQueue();

      final result = fixture.cubit.renameColor('id:7', 'Midnight');
      final row = fixture.cubit.state.rows.single;

      expect(result, isNull);
      expect(row.id, 700);
      expect(row.isProtected, isTrue);
      expect(row.sku, 'FIXED-700');
      expect(row.variantName, 'Midnight / Small');
      await fixture.close();
    },
  );

  test(
    'editor snapshot restores only unapplied changes made while editing',
    () async {
      final fixture = await _Fixture.create();
      final cubit = fixture.cubit;
      cubit.selectSizeForNew(10);
      expect(cubit.addSelectedVariant(), isTrue);
      final key = cubit.state.rows.single.key;
      final snapshot = cubit.state.rows.toList(growable: false);

      cubit.updateSku(key, 'TEMP-EDITOR-CHANGE');
      expect(cubit.hasChangesSince(snapshot), isTrue);

      cubit.discardChangesSince(snapshot);
      expect(cubit.state.rows.single.sku, snapshot.single.sku);
      expect(cubit.hasChangesSince(snapshot), isFalse);
      await fixture.close();
    },
  );

  test(
    'generates variant names from selected axes and preserves manual overrides',
    () async {
      final fixture = await _Fixture.create();
      fixture.cubit.selectColorForNew('temp:color-a');
      fixture.cubit.selectSizeForNew(10);
      expect(fixture.cubit.addSelectedVariant(), isTrue);
      final row = fixture.cubit.state.rows.single;
      expect(row.variantName, 'Navy / Small');
      expect(row.isVariantNameManual, isFalse);

      fixture.cubit.updateVariantName(row.key, 'Custom display name');
      fixture.cubit.selectColorForNew('temp:color-b');
      fixture.cubit.selectSizeForNew(20);
      fixture.cubit.updateColor(row.key, 'temp:color-b');
      expect(
        fixture.cubit.state.rows.single.variantName,
        'Custom display name',
      );
      expect(fixture.cubit.state.rows.single.isVariantNameManual, isTrue);
      await fixture.close();
    },
  );

  test(
    'direct open loads persisted identity, colors and sizes before previews',
    () async {
      final fixture = await _Fixture.create(
        publishPreviews: false,
        repository: _VariantsRepository(
          [],
          options: VariantOptionsRecord(
            modelCode: 'DB-01',
            colors: [VariantColorRecord(id: 8, name: 'Navy', skuCode: 'NVY')],
            sizes: [
              VariantSizeRecord(id: 12, name: 'Large', code: 'L', sortOrder: 3),
            ],
          ),
        ),
      );
      expect(fixture.cubit.state.modelCode, 'DB-01');
      expect(fixture.cubit.state.colors.single.id, 8);
      expect(fixture.cubit.state.sizes.single.id, 12);
      await fixture.close();
    },
  );

  test('preserves size sort_order from the shared size preview', () async {
    final fixture = await _Fixture.create();
    fixture.hub.publish(
      SizesPreviewSlice([
        {'size_id': 10, 'name': 'Small', 'code': 'S', 'sort_order': 17},
      ]),
    );
    await pumpEventQueue();

    expect(fixture.cubit.state.sizes.single.sortOrder, 17);
    await fixture.close();
  });

  test('creates explicit color/size rows with per-row generated SKU', () async {
    final fixture = await _Fixture.create();
    final cubit = fixture.cubit;
    expect(cubit.state.status, VariantsLoadStatus.ready);
    cubit.selectColorForNew('temp:color-a');
    cubit.selectSizeForNew(10);
    expect(cubit.addSelectedVariant(), isTrue);
    cubit.selectColorForNew('temp:color-b');
    cubit.selectSizeForNew(20);
    expect(cubit.addSelectedVariant(), isTrue);
    expect(cubit.state.rows.map((row) => row.sku), ['TS01-C1-S', 'TS01-C2-M']);
    expect(cubit.state.rows.map((row) => row.productColorTempId), [
      'color-a',
      'color-b',
    ]);
    expect(cubit.state.rows.map((row) => row.sizeId), [10, 20]);
    expect(cubit.validate(), isEmpty);
    await fixture.close();
  });

  test(
    'inactive saved combinations are reactivated instead of duplicated',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 88,
            sku: 'INACTIVE-88',
            productColorId: 7,
            sizeId: 10,
            isActive: false,
          ),
        ],
      );
      fixture.hub.publish(
        ColorsPreviewSlice([
          {'key': 'id:7', 'id': 7, 'temp_id': 'color-a', 'name': 'Navy'},
        ]),
      );
      await pumpEventQueue();
      fixture.cubit.selectColorForNew('id:7');
      fixture.cubit.selectSizeForNew(10);
      expect(fixture.cubit.addSelectedVariant(), isTrue);
      expect(fixture.cubit.state.rows, hasLength(1));
      expect(fixture.cubit.state.rows.single.id, 88);
      expect(fixture.cubit.state.rows.single.isActive, isTrue);
      await fixture.close();
    },
  );

  test(
    'duplicate detection normalizes persisted color IDs with temp aliases',
    () async {
      final fixture = await _Fixture.create();
      fixture.hub.publish(
        ColorsPreviewSlice([
          {'key': 'id:7', 'id': 7, 'temp_id': 'color-a', 'name': 'Navy'},
        ]),
      );
      await pumpEventQueue();

      final cubit = fixture.cubit;
      cubit.selectColorForNew('id:7');
      cubit.selectSizeForNew(10);
      expect(cubit.addSelectedVariant(), isTrue);
      expect(cubit.addSelectedVariant(), isFalse);

      await fixture.close();
    },
  );

  test(
    'SKU uses simple color code and stable identity for composite or missing parts',
    () async {
      final fixture = await _Fixture.create();
      fixture.hub.publish(IdentityPreviewSlice({'model_code': ''}));
      fixture.hub.publish(
        ColorsPreviewSlice([
          {
            'key': 'id:81',
            'id': 81,
            'name': 'Navy',
            'is_composite': false,
            'parts': [
              {
                'components': [
                  {'code': 'NVY'},
                ],
              },
            ],
          },
          {
            'key': 'id:82',
            'id': 82,
            'name': 'Mixed',
            'is_composite': true,
            'parts': [
              {
                'components': [
                  {'code': 'RED'},
                  {'code': 'BLU'},
                ],
              },
            ],
          },
        ]),
      );
      await pumpEventQueue();

      fixture.cubit.selectColorForNew('id:81');
      fixture.cubit.selectSizeForNew(10);
      expect(fixture.cubit.addSelectedVariant(), isTrue);
      expect(fixture.cubit.state.rows.last.sku, 'P7-NVY-S');

      fixture.cubit.selectColorForNew('id:82');
      fixture.cubit.selectSizeForNew(null);
      expect(fixture.cubit.addSelectedVariant(), isTrue);
      expect(fixture.cubit.state.rows.last.sku, 'P7-RED*BLU-NS');
      await fixture.close();
    },
  );

  test('changing a size regenerates a non-manual row SKU', () async {
    final fixture = await _Fixture.create();
    final cubit = fixture.cubit;
    cubit.selectSizeForNew(10);
    cubit.addSelectedVariant();
    final row = cubit.state.rows.single;
    cubit.updateSize(row.key, 20);
    expect(cubit.state.rows.single.sku, 'TS01-NC-M');
    expect(cubit.state.rows.single.isSkuManual, isFalse);
    await fixture.close();
  });

  test('manual override survives color and size changes', () async {
    final fixture = await _Fixture.create();
    final cubit = fixture.cubit;
    cubit.selectSizeForNew(10);
    cubit.addSelectedVariant();
    final key = cubit.state.rows.single.key;
    cubit.updateSku(key, 'CUSTOM-001');
    cubit.updateColor(key, 'temp:color-b');
    cubit.updateSize(key, 20);
    expect(cubit.state.rows.single.sku, 'CUSTOM-001');
    expect(cubit.state.rows.single.isSkuManual, isTrue);
    cubit.updateSku(key, '');
    expect(cubit.state.rows.single.sku, 'TS01-C2-M');
    expect(cubit.state.rows.single.isSkuManual, isFalse);
    await fixture.close();
  });

  test(
    'clearing dimensions uses X and removing a new row is local only',
    () async {
      final fixture = await _Fixture.create();
      final cubit = fixture.cubit;
      cubit.selectColorForNew('temp:color-a');
      cubit.selectSizeForNew(10);
      cubit.addSelectedVariant();
      final row = cubit.state.rows.single;
      cubit.updateColor(row.key, null);
      cubit.updateSize(row.key, null);
      expect(cubit.state.rows.single.productColorId, isNull);
      expect(cubit.state.rows.single.productColorTempId, isNull);
      expect(cubit.state.rows.single.sizeId, isNull);
      expect(cubit.state.rows.single.sku, 'TS01-NC-NS');
      cubit.toggleActive(row.key);
      expect(cubit.state.rows, isEmpty);
      await fixture.close();
    },
  );

  test(
    'saved variants keep identity locked and allow safe empty fields',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 91,
            sku: 'SAVED-91',
            productColorId: 7,
            sizeId: 10,
          ),
        ],
      );
      final cubit = fixture.cubit;
      final row = cubit.state.rows.single;

      cubit.updateSku(row.key, 'UNCONFIRMED');
      cubit.updatePersistedSku(row.key, 'UNCONFIRMED', confirmed: false);
      cubit.updateSize(row.key, 20);
      cubit.updateColor(row.key, 'temp:color-b');
      expect(cubit.state.rows.single.sku, 'SAVED-91');
      expect(cubit.state.rows.single.sizeId, 10);
      expect(cubit.state.rows.single.productColorId, 7);

      cubit.updatePersistedSku(row.key, 'CONFIRMED-91', confirmed: true);
      cubit.updateVariantName(row.key, 'Saved variant name');
      cubit.updateUnit(row.key, 4);
      cubit.setDefault(row.key, true);
      cubit.toggleActive(row.key);

      final updated = cubit.state.rows.single;
      expect(updated.sku, 'CONFIRMED-91');
      expect(updated.variantName, 'Saved variant name');
      expect(updated.unitId, 4);
      expect(updated.isDefault, isTrue);
      expect(updated.isActive, isTrue);
      expect(updated.isProtected, isTrue);
      expect(cubit.isDirty, isTrue);

      final payload = cubit.buildPayload();
      cubit.onSaved(_saveResult(), submittedPayload: payload);
      expect(cubit.canEditVariantName(row.key), isFalse);
      expect(cubit.canFillVariantUnit(row.key), isFalse);
      await fixture.close();
    },
  );

  test('saved variants with verified zero usage can be deactivated', () async {
    final fixture = await _Fixture.create(
      records: const [
        ProductVariantRecord(id: 97, sku: 'SAFE-97', isProtected: false),
      ],
    );
    final row = fixture.cubit.state.rows.single;

    fixture.cubit.toggleActive(row.key);

    expect(fixture.cubit.state.rows.single.isActive, isFalse);
    expect(fixture.cubit.state.rows.single.isProtected, isFalse);
    await fixture.close();
  });

  test(
    'saved non-empty name and unit stay locked while status remains editable',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 96,
            sku: 'SAVED-96',
            variantName: 'Existing name',
            unitId: 3,
          ),
        ],
      );
      final cubit = fixture.cubit;
      final row = cubit.state.rows.single;

      cubit.updateVariantName(row.key, 'Changed name');
      cubit.updateUnit(row.key, 4);
      cubit.toggleActive(row.key);

      expect(cubit.state.rows.single.variantName, 'Existing name');
      expect(cubit.state.rows.single.unitId, 3);
      expect(cubit.state.rows.single.isActive, isTrue);
      await fixture.close();
    },
  );

  test(
    'changing the default updates saved and draft variants together',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(id: 92, sku: 'DEFAULT-92', isDefault: true),
        ],
      );
      final cubit = fixture.cubit;
      cubit.selectSizeForNew(10);
      cubit.addSelectedVariant();
      final newRow = cubit.state.rows.last;

      cubit.setDefault(newRow.key, true);

      expect(cubit.state.rows.first.isDefault, isFalse);
      expect(cubit.state.rows.last.isDefault, isTrue);
      final payload =
          cubit.buildPayload()['variants']! as List<Map<String, Object?>>;
      expect(payload, hasLength(2));
      expect(payload.map((item) => item['is_default']), [false, true]);
      await fixture.close();
    },
  );

  test('payload follows B-57 names and save maps temporary IDs', () async {
    final fixture = await _Fixture.create();
    final cubit = fixture.cubit;
    cubit.selectColorForNew('temp:color-a');
    cubit.selectSizeForNew(10);
    cubit.addSelectedVariant();
    final key = cubit.state.rows.single.key;
    cubit.updateVariantName(key, 'Navy / Small');
    cubit.updateSku(key, 'TS01-NAVY-S');
    final payload = cubit.buildPayload();
    final rows = payload['variants']! as List<Map<String, Object?>>;
    expect(rows, hasLength(1));
    expect(rows.single.keys.toSet(), {
      'temp_id',
      'product_color_temp_id',
      'size_id',
      'sku',
      'variant_name',
      'is_active',
      'is_default',
    });
    expect(rows.single, isNot(contains('variant_key')));
    expect(rows.single['product_color_temp_id'], 'color-a');
    expect(rows.single['size_id'], 10);
    expect(rows.single['sku'], 'TS01-NAVY-S');
    expect(rows.single['variant_name'], 'Navy / Small');
    final tempId = cubit.state.rows.single.tempId!;
    cubit.onSaved(
      _saveResult(variantIds: {tempId: 501}, colorIds: {'color-a': 77}),
      submittedPayload: payload,
    );
    final saved = cubit.state.rows.single;
    expect(saved.id, 501);
    expect(saved.tempId, isNull);
    expect(saved.productColorId, 77);
    expect(saved.productColorTempId, isNull);
    expect(saved.isProtected, isTrue);
    expect(cubit.isDirty, isFalse);
    await fixture.close();
  });

  test('preview and P7 step status publish after each row mutation', () async {
    final fixture = await _Fixture.create();
    final published = <ProductPreviewSlice>[];
    final subscription = fixture.hub.stream.listen(published.add);
    fixture.cubit.selectSizeForNew(10);
    fixture.cubit.addSelectedVariant();
    await pumpEventQueue();
    final variantSlice = published.whereType<VariantsPreviewSlice>().last;
    expect(variantSlice.values, hasLength(1));
    expect(variantSlice.values.single.keys.toSet(), {
      'key',
      'id',
      'temp_id',
      'sku',
      'variant_name',
      'product_color_id',
      'product_color_temp_id',
      'product_color_name',
      'size_id',
      'size_name',
      'unit_id',
      'unit_name',
      'is_active',
      'is_default',
    });
    final step = published.whereType<StepStatusSlice>().lastWhere(
      (item) => item.source == 'p7',
    );
    expect(step.step, 5);
    expect(step.isComplete, isTrue);
    fixture.cubit.discard();
    expect(fixture.cubit.state.rows, isEmpty);
    expect(fixture.cubit.isDirty, isFalse);
    await subscription.cancel();
    await fixture.close();
  });

  test('new rows take the unit chosen once and send unit_id to B-57', () async {
    final fixture = await _Fixture.create();
    final cubit = fixture.cubit;
    expect(cubit.state.units.map((unit) => unit.id), [3, 4]);
    cubit.selectUnitForNew(4);
    cubit.selectSizeForNew(10);
    cubit.addSelectedVariant();
    cubit.selectSizeForNew(20);
    cubit.addSelectedVariant();
    expect(cubit.state.rows.map((row) => row.unitId), [4, 4]);
    final rows =
        cubit.buildPayload()['variants']! as List<Map<String, Object?>>;
    expect(rows.map((row) => row['unit_id']), [4, 4]);
    await fixture.close();
  });

  test(
    'a row without a unit omits unit_id and a new row unit can change',
    () async {
      final fixture = await _Fixture.create();
      final cubit = fixture.cubit;
      cubit.selectSizeForNew(10);
      cubit.addSelectedVariant();
      final key = cubit.state.rows.single.key;
      expect(cubit.state.rows.single.unitId, isNull);
      expect(
        (cubit.buildPayload()['variants']! as List).single,
        isNot(contains('unit_id')),
      );
      cubit.updateUnit(key, 3);
      expect(cubit.state.rows.single.unitId, 3);
      cubit.updateUnit(key, null);
      expect(cubit.state.rows.single.unitId, isNull);
      await fixture.close();
    },
  );

  test('persisted rows keep their unit', () async {
    final fixture = await _Fixture.create(
      records: const [ProductVariantRecord(id: 93, sku: 'SAVED-93', unitId: 3)],
    );
    final key = fixture.cubit.state.rows.single.key;
    fixture.cubit.updateUnit(key, 4);
    expect(fixture.cubit.state.rows.single.unitId, 3);
    await fixture.close();
  });

  test(
    'matrix selection creates one draft per enabled cell with generated SKUs',
    () async {
      final fixture = await _Fixture.create();
      final cubit = fixture.cubit;

      cubit.syncMatrixSelection([
        (colorKey: 'temp:color-a', sizeId: 10, sku: 'TS01-C1-S'),
        (colorKey: 'temp:color-a', sizeId: 20, sku: 'TS01-C1-M'),
        (colorKey: 'temp:color-b', sizeId: 10, sku: 'CUSTOM-B-S'),
      ]);

      expect(cubit.state.rows, hasLength(3));
      expect(cubit.state.rows.map((row) => row.sku), [
        'TS01-C1-S',
        'TS01-C1-M',
        'CUSTOM-B-S',
      ]);
      expect(cubit.state.rows.map((row) => row.productColorTempId), [
        'color-a',
        'color-a',
        'color-b',
      ]);
      expect(cubit.state.rows.map((row) => row.sizeId), [10, 20, 10]);
      expect(cubit.state.rows.last.isSkuManual, isTrue);
      expect(cubit.validate(), isEmpty);
      await fixture.close();
    },
  );

  test(
    'matrix no-color and no-size axes create a single unconfigured variant',
    () async {
      final fixture = await _Fixture.create();
      fixture.hub.publish(ColorsPreviewSlice(const []));
      fixture.hub.publish(SizesPreviewSlice(const []));
      await pumpEventQueue();

      fixture.cubit.syncMatrixSelection([
        (colorKey: null, sizeId: null, sku: 'TS01-NC-NS'),
      ]);

      final row = fixture.cubit.state.rows.single;
      expect(row.productColorId, isNull);
      expect(row.productColorTempId, isNull);
      expect(row.sizeId, isNull);
      expect(row.sku, 'TS01-NC-NS');
      await fixture.close();
    },
  );

  test('matrix selection never duplicates a persisted combination', () async {
    final fixture = await _Fixture.create(
      records: const [
        ProductVariantRecord(
          id: 94,
          sku: 'SAVED-94',
          productColorId: 7,
          sizeId: 10,
        ),
      ],
    );
    fixture.hub.publish(
      ColorsPreviewSlice([
        {'key': 'id:7', 'id': 7, 'temp_id': 'color-a', 'name': 'Navy'},
        {'key': 'temp:color-b', 'temp_id': 'color-b', 'name': 'Olive'},
      ]),
    );
    await pumpEventQueue();

    fixture.cubit.syncMatrixSelection([
      (colorKey: 'id:7', sizeId: 10, sku: 'TRY-REPLACE'),
      (colorKey: 'temp:color-b', sizeId: 20, sku: 'TS01-C2-M'),
    ]);

    expect(fixture.cubit.state.rows, hasLength(2));
    expect(fixture.cubit.state.rows.first.sku, 'SAVED-94');
    expect(fixture.cubit.state.rows.first.isProtected, isTrue);
    expect(fixture.cubit.state.rows.last.productColorTempId, 'color-b');
    await fixture.close();
  });

  test(
    'removed preview colors and sizes preserve drafts and report stale references',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 95,
            sku: 'SAVED-95',
            productColorId: 7,
            sizeId: 10,
          ),
        ],
      );
      fixture.cubit.syncMatrixSelection([
        (colorKey: 'temp:color-a', sizeId: 10, sku: 'TS01-C1-S'),
        (colorKey: 'temp:color-b', sizeId: 20, sku: 'TS01-C2-M'),
      ]);

      fixture.hub.publish(
        ColorsPreviewSlice([
          {'key': 'temp:color-a', 'temp_id': 'color-a', 'name': 'Navy'},
        ]),
      );
      fixture.hub.publish(
        SizesPreviewSlice([
          {'size_id': 10, 'name': 'Small', 'code': 'S'},
        ]),
      );
      await pumpEventQueue();

      expect(fixture.cubit.state.rows.map((row) => row.sku), [
        'SAVED-95',
        'TS01-C1-S',
        'TS01-C2-M',
      ]);
      expect(
        fixture.cubit.validate().map((issue) => issue.messageKey),
        containsAll([
          ProductVariantsKeys.staleColorReference,
          ProductVariantsKeys.staleSizeReference,
        ]),
      );
      await fixture.close();
    },
  );

  test('remembers the last selected unit through StorageService', () async {
    final storage = _MemoryStorage({
      StorageKeys.cat02VariantNewUnit.toStringKey(): 4,
    });
    final fixture = await _Fixture.create(
      publishPreviews: false,
      storage: storage,
    );
    expect(fixture.cubit.state.selectedUnitId, 4);
    fixture.cubit.selectUnitForNew(3);
    await pumpEventQueue();
    expect(await storage.read<int>(StorageKeys.cat02VariantNewUnit), 3);
    await fixture.close();
  });

  test('unit remains optional while V16 policy is unresolved', () async {
    final fixture = await _Fixture.create(
      publishPreviews: false,
      repository: _VariantsRepository(
        [],
        options: VariantOptionsRecord(
          modelCode: 'TS01',
          productTypeId: 5,
          colors: const [],
          sizes: const [],
        ),
      ),
    );
    expect(fixture.cubit.addSelectedVariant(), isTrue);
    expect(fixture.cubit.validate(), isEmpty);
    await fixture.close();
  });

  test('a required unit policy validates active rows', () async {
    final fixture = await _Fixture.create(
      publishPreviews: false,
      repository: _VariantsRepository(
        [],
        options: VariantOptionsRecord(
          modelCode: 'TS01',
          productTypeId: 5,
          colors: const [],
          sizes: const [],
        ),
      ),
      unitPolicy: const _RequiredUnitPolicy(),
    );
    expect(fixture.cubit.addSelectedVariant(), isTrue);
    expect(
      fixture.cubit.validate().map((issue) => issue.messageKey),
      contains(ProductVariantsKeys.unitRequired),
    );
    await fixture.close();
  });

  test('a failing units lookup does not block the variants editor', () async {
    final fixture = await _Fixture.create(
      repository: _VariantsRepository([], unitsFailure: ServerFailure()),
    );
    expect(fixture.cubit.state.status, VariantsLoadStatus.ready);
    expect(fixture.cubit.state.units, isEmpty);
    await fixture.close();
  });

  test(
    'required variant option sets block incomplete variant generation',
    () async {
      final fixture = await _Fixture.create(
        repository: _VariantsRepository(
          [],
          options: VariantOptionsRecord(
            modelCode: 'TS01',
            productTypeId: 5,
            requiresVariantOptionValues: true,
            colors: const [],
            sizes: const [],
          ),
        ),
      );
      expect(fixture.cubit.state.requiresVariantOptionValues, isTrue);
      expect(fixture.cubit.addSelectedVariant(), isFalse);
      expect(
        await fixture.cubit.preflightAndSyncMatrixSelection([
          (colorKey: 'temp:color-a', sizeId: 10, sku: ''),
        ]),
        isFalse,
      );
      expect(fixture.cubit.state.rows, isEmpty);
      await fixture.close();
    },
  );

  test('atomic SKU reservation adds a suffix for an existing SKU', () async {
    final fixture = await _Fixture.create(
      repository: _VariantsRepository([], existingSkus: const ['TS01-C1-S']),
    );
    final accepted = await fixture.cubit.preflightAndSyncMatrixSelection([
      (colorKey: 'temp:color-a', sizeId: 10, sku: ''),
    ]);
    expect(accepted, isTrue);
    expect(fixture.cubit.state.rows.single.sku, 'TS01-C1-S-2');
    await fixture.close();
  });

  test('atomic SKU reservation fails closed when the RPC fails', () async {
    final fixture = await _Fixture.create(
      repository: _VariantsRepository([], skuFailure: ServerFailure()),
    );
    final accepted = await fixture.cubit.preflightAndSyncMatrixSelection([
      (colorKey: 'temp:color-a', sizeId: 10, sku: ''),
    ]);
    expect(accepted, isFalse);
    expect(fixture.cubit.state.rows, isEmpty);
    await fixture.close();
  });

  test('duplicate active SKUs are rejected before B-57', () async {
    final fixture = await _Fixture.create();
    final cubit = fixture.cubit;
    cubit.selectColorForNew('temp:color-a');
    cubit.selectSizeForNew(10);
    cubit.addSelectedVariant();
    cubit.selectColorForNew('temp:color-b');
    cubit.selectSizeForNew(10);
    cubit.addSelectedVariant();
    final duplicateSku = cubit.state.rows.first.sku;
    cubit.updateSku(cubit.state.rows.last.key, duplicateSku);
    expect(cubit.validate(), hasLength(1));
    expect(
      cubit.validate().single.messageKey,
      ProductVariantsKeys.duplicateSku,
    );
    await fixture.close();
  });
  test(
    'bulk activation considers draft and saved rows and reports protected skips',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 501,
            sku: 'PROTECTED-501',
            sizeId: 10,
            isActive: true,
            isProtected: true,
          ),
        ],
      );
      final cubit = fixture.cubit;
      cubit.selectColorForNew('temp:color-a');
      cubit.selectSizeForNew(20);
      expect(cubit.addSelectedVariant(), isTrue);
      final draft = cubit.state.rows.singleWhere((row) => !row.isPersisted);
      final saved = cubit.state.rows.singleWhere((row) => row.isPersisted);

      final result = cubit.setActiveRows({draft.key, saved.key}, false);

      expect(result.executedCount, 1);
      expect(result.skippedCount, 1);
      expect(
        cubit.state.rows.singleWhere((row) => row.key == draft.key).isActive,
        isFalse,
      );
      expect(
        cubit.state.rows.singleWhere((row) => row.key == saved.key).isActive,
        isTrue,
      );
    },
  );

  test(
    'bulk color and size updates change drafts and skip protected saved rows',
    () async {
      final fixture = await _Fixture.create(
        records: const [
          ProductVariantRecord(
            id: 777,
            sku: 'LOCKED-777',
            productColorId: 7,
            sizeId: 10,
            isProtected: true,
          ),
        ],
      );
      final cubit = fixture.cubit;
      cubit.selectColorForNew('temp:color-a');
      cubit.selectSizeForNew(10);
      expect(cubit.addSelectedVariant(), isTrue);
      final draft = cubit.state.rows.singleWhere((row) => !row.isPersisted);
      final saved = cubit.state.rows.singleWhere((row) => row.isPersisted);

      final colorResult = cubit.setColorRows({
        draft.key,
        saved.key,
      }, 'temp:color-b');
      final sizeResult = cubit.setSizeRows({draft.key, saved.key}, 20);

      final updatedDraft = cubit.state.rows.singleWhere(
        (row) => row.key == draft.key,
      );
      final unchangedSaved = cubit.state.rows.singleWhere(
        (row) => row.key == saved.key,
      );
      expect(colorResult.executedCount, 1);
      expect(colorResult.skippedCount, 1);
      expect(sizeResult.executedCount, 1);
      expect(sizeResult.skippedCount, 1);
      expect(updatedDraft.productColorTempId, 'color-b');
      expect(updatedDraft.sizeId, 20);
      expect(unchangedSaved.productColorId, 7);
      expect(unchangedSaved.sizeId, 10);
      await fixture.close();
    },
  );
}

class _FakeColorManager implements ProductSection, ProductDetailsColorManager {
  String? lastName;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.colors;
  @override
  bool get isDirty => false;
  @override
  int get dirtyChanges => 0;
  @override
  List<SectionIssue> validate() => const [];
  @override
  Map<String, Object?> buildPayload() => const {};
  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {}
  @override
  void discard() {}
  @override
  AppKey? renameColor(String colorKey, String newName, {String? newSwatch}) {
    lastName = newName;
    return null;
  }
}

class _Fixture {
  _Fixture(this.hub, this.snapshots, this.cubit, this.scope);
  final ProductPreviewHub hub;
  final ProductPreviewSnapshotStore snapshots;
  final VariantsSectionCubit cubit;
  final ProductDetailsScope scope;

  static Future<_Fixture> create({
    List<ProductVariantRecord> records = const [],
    VariantsRepository? repository,
    bool publishPreviews = true,
    StorageService? storage,
    VariantUnitPolicy? unitPolicy,
  }) async {
    final hub = ProductPreviewHub();
    final snapshots = ProductPreviewSnapshotStore(hub);
    if (publishPreviews) {
      hub.publish(IdentityPreviewSlice({'model_code': 'TS01'}));
      hub.publish(
        ColorsPreviewSlice([
          {'key': 'temp:color-a', 'temp_id': 'color-a', 'name': 'Navy'},
          {'key': 'temp:color-b', 'temp_id': 'color-b', 'name': 'Olive'},
        ]),
      );
      hub.publish(
        SizesPreviewSlice([
          {'size_id': 10, 'name': 'Small', 'code': 'S'},
          {'size_id': 20, 'name': 'Medium', 'code': 'M'},
        ]),
      );
    }
    await pumpEventQueue();
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: false,
      canManage: true,
      registry: ProductDraftRegistry(),
      previewHub: hub,
    );
    final cubit = VariantsSectionCubit(
      productId: 7,
      repository: repository ?? _VariantsRepository(records),
      scope: scope,
      previewSnapshots: snapshots,
      storage: storage,
      unitPolicy: unitPolicy,
    );
    await cubit.load();
    return _Fixture(hub, snapshots, cubit, scope);
  }

  Future<void> close() async {
    await cubit.close();
    await snapshots.close();
    await hub.close();
  }
}

const _units = [
  VariantUnitRecord(id: 3, name: 'Piece', symbol: 'pc'),
  VariantUnitRecord(id: 4, name: 'Dozen', symbol: 'dz'),
];

class _VariantsRepository implements VariantsRepository {
  _VariantsRepository(
    this.records, {
    this.unitsFailure,
    this.skuFailure,
    this.existingSkus = const [],
    VariantOptionsRecord? options,
  }) : options =
           options ??
           VariantOptionsRecord(
             modelCode: 'TS01',
             colors: const [],
             sizes: const [],
           );
  final List<ProductVariantRecord> records;
  final Failure? unitsFailure;
  final Failure? skuFailure;
  final List<String> existingSkus;
  final _reservedSkus = <String>{};
  final VariantOptionsRecord options;
  @override
  Future<Either<Failure, List<ProductVariantRecord>>> load(
    int productId,
  ) async => Right(records);
  @override
  Future<Either<Failure, VariantOptionsRecord>> loadOptions(
    int productId,
  ) async => Right(options);
  @override
  Future<Either<Failure, List<String>>> reserveVariantSkus(
    List<String> baseSkus,
  ) async {
    final failure = skuFailure;
    if (failure != null) return Left(failure);
    final used = {...existingSkus, ..._reservedSkus};
    final reserved = <String>[];
    for (final base in baseSkus) {
      var candidate = base;
      var suffix = 2;
      while (used.contains(candidate)) {
        candidate = '$base-$suffix';
        suffix++;
      }
      used.add(candidate);
      _reservedSkus.add(candidate);
      reserved.add(candidate);
    }
    return Right(reserved);
  }

  @override
  Future<Either<Failure, List<VariantUnitRecord>>> loadUnits() async {
    final failure = unitsFailure;
    if (failure != null) return Left(failure);
    return const Right(_units);
  }
}

ProductDefinitionSaveResult _saveResult({
  Map<String, int> variantIds = const {},
  Map<String, int> colorIds = const {},
}) => ProductDefinitionSaveResult(
  productId: 7,
  updatedAt: DateTime.utc(2026, 12, 8),
  colorIdMap: colorIds,
  variantIdMap: variantIds,
  barcodeIdMap: const {},
  generatedBarcodeMap: const {},
  productImageIdMap: const {},
  colorImageIdMap: const {},
  appliedSections: const ['variants'],
  storageCleanupPaths: const [],
);

class _MemoryStorage implements StorageService {
  _MemoryStorage([Map<String, Object?> initial = const {}])
    : values = Map.of(initial);
  final Map<String, Object?> values;

  @override
  Future<void> clearAll() async => values.clear();
  @override
  Future<bool> containsKey(StorageKey key) async =>
      values.containsKey(key.toStringKey());
  @override
  Future<void> delete(StorageKey key) async => values.remove(key.toStringKey());
  @override
  Future<T?> read<T>(StorageKey key) async => values[key.toStringKey()] as T?;
  @override
  Future<void> write<T>(StorageKey key, T value) async =>
      values[key.toStringKey()] = value;
}

class _RequiredUnitPolicy implements VariantUnitPolicy {
  const _RequiredUnitPolicy();
  @override
  bool isRequired({int? productTypeId}) => productTypeId == 5;
}
