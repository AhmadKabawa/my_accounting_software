import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_save_bar.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';

import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';

class _Section implements ProductSection {
  _Section({this.dirty = true, this.issues = const []});

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.header;

  bool dirty;
  final List<SectionIssue> issues;

  @override
  bool get isDirty => dirty;

  @override
  int get dirtyChanges => dirty ? 2 : 0;

  @override
  List<SectionIssue> validate() => issues;

  @override
  Map<String, Object?> buildPayload() => {
    'header': {'name': 'Sample'},
  };

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    dirty = false;
  }

  @override
  void discard() => dirty = false;
}

class _Repository implements ProductDefinitionRepository {
  _Repository(this.handler);

  final Future<Either<Failure, ProductDefinitionSaveResult>> Function(
    ProductDefinitionSaveCommand command,
  )
  handler;

  @override
  Future<Either<Failure, String>> suggestModelCode(int? brandId) async =>
      throw UnimplementedError('Model-code suggestions are not used here');

  @override
  Future<Either<Failure, ProductDefinitionSaveResult>> save(
    ProductDefinitionSaveCommand command,
  ) => handler(command);
}

ProductDefinitionSaveResult _saved() => ProductDefinitionSaveResult(
  productId: 7,
  updatedAt: DateTime.utc(2026, 12, 3, 10),
  colorIdMap: const {},
  variantIdMap: const {},
  barcodeIdMap: const {},
  generatedBarcodeMap: const {},
  productImageIdMap: const {},
  colorImageIdMap: const {},
  appliedSections: const ['header'],
  storageCleanupPaths: const [],
);

Future<void> _pumpSaveBar(
  WidgetTester tester, {
  required ProductDraftCoordinatorCubit coordinator,
  bool readOnly = false,
  Future<AppKey?> Function()? onReloadConflict,
}) async {
  await tester.pumpWidget(
    buildTestApp(
      locale: const Locale('en'),
      home: Scaffold(
        bottomNavigationBar: ProductDetailsSaveBar(
          coordinator: coordinator,
          readOnly: readOnly,
          onSave: coordinator.save,
          onDiscard: coordinator.discard,
          onReloadConflict: onReloadConflict ?? (() async => null),
          onNavigateToIssue: (_) {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('save bar stays hidden without dirty changes', (tester) async {
    final section = _Section(dirty: false);
    final registry = ProductDraftRegistry()..register(section);
    final events = ProductDetailsEvents();
    final coordinator = ProductDraftCoordinatorCubit(
      productId: 7,
      saveProductDefinition: SaveProductDefinitionUseCase(
        _Repository((_) async => Right(_saved())),
      ),
      registry: registry,
      events: events,
      cleanupStoragePaths: (_) async {},
    );
    coordinator.setBaseline(DateTime.utc(2026, 12, 1));
    await _pumpSaveBar(tester, coordinator: coordinator);

    expect(find.text('Save'), findsNothing);
    expect(find.text('Discard changes'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await coordinator.close();
    await events.close();
  });

  testWidgets('dirty sections expose save and successful save state', (
    tester,
  ) async {
    final section = _Section();
    final registry = ProductDraftRegistry()..register(section);
    final events = ProductDetailsEvents();
    final coordinator = ProductDraftCoordinatorCubit(
      productId: 7,
      saveProductDefinition: SaveProductDefinitionUseCase(
        _Repository((_) async => Right(_saved())),
      ),
      registry: registry,
      events: events,
      cleanupStoragePaths: (_) async {},
    );
    coordinator.setBaseline(DateTime.utc(2026, 12, 1));
    await _pumpSaveBar(tester, coordinator: coordinator);

    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Discard changes'), findsOneWidget);
    expect(find.textContaining('Changes: 2'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(section.isDirty, isFalse);
    expect(coordinator.state.status, SaveStatus.saved);
    expect(find.text('Save'), findsNothing);
    expect(find.text('Discard changes'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await coordinator.close();
    await events.close();
  });

  testWidgets('read-only mode never exposes save controls', (tester) async {
    final section = _Section();
    final registry = ProductDraftRegistry()..register(section);
    final events = ProductDetailsEvents();
    final coordinator = ProductDraftCoordinatorCubit(
      productId: 7,
      saveProductDefinition: SaveProductDefinitionUseCase(
        _Repository((_) async => Right(_saved())),
      ),
      registry: registry,
      events: events,
      cleanupStoragePaths: (_) async {},
    );
    coordinator.setBaseline(DateTime.utc(2026, 12, 1));
    await _pumpSaveBar(tester, coordinator: coordinator, readOnly: true);

    expect(find.text('Save'), findsNothing);
    expect(find.text('Discard changes'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await coordinator.close();
    await events.close();
  });

  testWidgets(
    'validation issues are shown inline and linked to their section',
    (tester) async {
      final section = _Section(
        issues: const [
          SectionIssue(
            sectionKey: ProductSectionKey.header,
            fieldKey: 'name',
            messageKey: ErrorKeys.validation,
          ),
        ],
      );
      final registry = ProductDraftRegistry()..register(section);
      final events = ProductDetailsEvents();
      final coordinator = ProductDraftCoordinatorCubit(
        productId: 7,
        saveProductDefinition: SaveProductDefinitionUseCase(
          _Repository((_) async => Right(_saved())),
        ),
        registry: registry,
        events: events,
        cleanupStoragePaths: (_) async {},
      );
      coordinator.setBaseline(DateTime.utc(2026, 12, 1));
      await coordinator.save();
      await _pumpSaveBar(tester, coordinator: coordinator);

      expect(find.text('Go to section'), findsOneWidget);
      expect(find.text(ErrorKeys.validation.en), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await coordinator.close();
      await events.close();
    },
  );

  testWidgets('discard asks for confirmation and cancel keeps dirty edits', (
    tester,
  ) async {
    final section = _Section();
    final registry = ProductDraftRegistry()..register(section);
    final events = ProductDetailsEvents();
    final coordinator = ProductDraftCoordinatorCubit(
      productId: 7,
      saveProductDefinition: SaveProductDefinitionUseCase(
        _Repository((_) async => Right(_saved())),
      ),
      registry: registry,
      events: events,
      cleanupStoragePaths: (_) async {},
    );
    coordinator.setBaseline(DateTime.utc(2026, 12, 1));
    await _pumpSaveBar(tester, coordinator: coordinator);

    await tester.tap(find.text('Discard changes'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(section.isDirty, isTrue);

    await tester.tap(find.text('Discard changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard changes').last);
    await tester.pumpAndSettle();
    expect(section.isDirty, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await coordinator.close();
    await events.close();
  });

  testWidgets('ERP30 conflict reload confirmation resets the old section', (
    tester,
  ) async {
    final section = _Section();
    final registry = ProductDraftRegistry()..register(section);
    final events = ProductDetailsEvents();
    final coordinator = ProductDraftCoordinatorCubit(
      productId: 7,
      saveProductDefinition: SaveProductDefinitionUseCase(
        _Repository(
          (_) async => Left(
            ServerFailure(messageKey: ErpErrorKeys.productVersionConflict),
          ),
        ),
      ),
      registry: registry,
      events: events,
      cleanupStoragePaths: (_) async {},
    );
    coordinator.setBaseline(DateTime.utc(2026, 12, 1));
    var reloads = 0;
    await coordinator.save();
    await _pumpSaveBar(
      tester,
      coordinator: coordinator,
      onReloadConflict: () async {
        reloads++;
        section.discard();
        return null;
      },
    );

    expect(coordinator.state.status, SaveStatus.conflict);
    expect(section.isDirty, isTrue);
    await tester.tap(find.text('Reload and discard my changes'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(section.isDirty, isTrue);

    await tester.tap(find.text('Reload and discard my changes').last);
    await tester.pumpAndSettle();
    expect(reloads, 1);
    expect(section.isDirty, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await coordinator.close();
    await events.close();
  });

  testWidgets('save bar supports locale, direction, theme and screen matrix', (
    tester,
  ) async {
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        for (final dark in [false, true]) {
          for (final width in [360.0, 900.0, 1200.0]) {
            useTranslations(locale);
            final section = _Section();
            final registry = ProductDraftRegistry()..register(section);
            final events = ProductDetailsEvents();
            final coordinator = ProductDraftCoordinatorCubit(
              productId: 7,
              saveProductDefinition: SaveProductDefinitionUseCase(
                _Repository((_) async => Right(_saved())),
              ),
              registry: registry,
              events: events,
              cleanupStoragePaths: (_) async {},
            );
            coordinator.setBaseline(DateTime.utc(2026, 12, 1));

            await pumpScreenMatrix(
              tester,
              width: width,
              direction: direction,
              dark: dark,
              home: Scaffold(
                bottomNavigationBar: ProductDetailsSaveBar(
                  coordinator: coordinator,
                  readOnly: false,
                  onSave: coordinator.save,
                  onDiscard: coordinator.discard,
                  onReloadConflict: () async => null,
                  onNavigateToIssue: (_) {},
                ),
              ),
            );

            expect(
              find.text(locale.languageCode == 'ar' ? 'حفظ' : 'Save'),
              findsOneWidget,
            );
            expect(
              find.text(
                locale.languageCode == 'ar'
                    ? 'تجاهل التعديلات'
                    : 'Discard changes',
              ),
              findsOneWidget,
            );

            await tester.pumpWidget(const SizedBox.shrink());
            await coordinator.close();
            await events.close();
          }
        }
      }
    }
  });

  testWidgets('ERP30 reload failure keeps edits and confirmation open', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final section = _Section();
    final registry = ProductDraftRegistry()..register(section);
    final events = ProductDetailsEvents();
    final coordinator = ProductDraftCoordinatorCubit(
      productId: 7,
      saveProductDefinition: SaveProductDefinitionUseCase(
        _Repository(
          (_) async => Left(
            ServerFailure(messageKey: ErpErrorKeys.productVersionConflict),
          ),
        ),
      ),
      registry: registry,
      events: events,
      cleanupStoragePaths: (_) async {},
    );
    coordinator.setBaseline(DateTime.utc(2026, 12, 1));
    await coordinator.save();
    await _pumpSaveBar(
      tester,
      coordinator: coordinator,
      onReloadConflict: () async => ErrorKeys.network,
    );

    await tester.tap(find.text('Reload and discard my changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reload and discard my changes').last);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text(ErrorKeys.network.en), findsOneWidget);
    expect(section.isDirty, isTrue);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(section.isDirty, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await coordinator.close();
    await events.close();
  });
}
