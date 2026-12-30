import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';

class _Section implements ProductSection {
  _Section({this.issues = const []});

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.header;

  @override
  bool isDirty = true;

  @override
  int get dirtyChanges => isDirty ? 2 : 0;

  final List<SectionIssue> issues;
  int savedCount = 0;
  String name = 'Sample';

  @override
  List<SectionIssue> validate() => issues;

  @override
  Map<String, Object?> buildPayload() => {
    'header': {'name': name},
  };

  Map<String, Object?>? lastSubmittedPayload;

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    savedCount++;
    lastSubmittedPayload = submittedPayload;
    final submittedHeader = submittedPayload['header'];
    if (submittedHeader is Map && submittedHeader['name'] == name) {
      isDirty = false;
    }
  }

  @override
  void discard() {
    isDirty = false;
  }
}

class _Repository implements ProductDefinitionRepository {
  _Repository(this.handler);

  final Future<Either<Failure, ProductDefinitionSaveResult>> Function(
    ProductDefinitionSaveCommand command,
  )
  handler;

  ProductDefinitionSaveCommand? lastCommand;

  @override
  Future<Either<Failure, String>> suggestModelCode(int? brandId) async =>
      const Left(UnexpectedFailure());

  @override
  Future<Either<Failure, ProductDefinitionSaveResult>> save(
    ProductDefinitionSaveCommand command,
  ) {
    lastCommand = command;
    return handler(command);
  }
}

ProductDefinitionSaveResult _saved({
  List<String> appliedSections = const ['header'],
  List<String> cleanupPaths = const [],
}) => ProductDefinitionSaveResult(
  productId: 7,
  updatedAt: DateTime.utc(2026, 12, 2, 20),
  colorIdMap: const {'local-color': 11},
  variantIdMap: const {'local-variant': 21},
  barcodeIdMap: const {'local-barcode': 31},
  generatedBarcodeMap: const {'local-barcode': '1234567890123'},
  productImageIdMap: const {'local-image': 41},
  colorImageIdMap: const {'local-color-image': 51},
  appliedSections: appliedSections,
  storageCleanupPaths: cleanupPaths,
);

ProductDraftCoordinatorCubit _coordinator({
  required _Repository repository,
  required ProductDraftRegistry registry,
  required ProductDetailsEvents events,
  Future<void> Function(List<String> paths)? cleanup,
}) => ProductDraftCoordinatorCubit(
  productId: 7,
  saveProductDefinition: SaveProductDefinitionUseCase(repository),
  registry: registry,
  events: events,
  cleanupStoragePaths: cleanup ?? (_) async {},
);

void main() {
  test(
    'type lock keeps edits and coalesces double submit before successful retry',
    () async {
      final section = _Section();
      final events = ProductDetailsEvents();
      var calls = 0;
      final cubit = _coordinator(
        repository: _Repository((_) async {
          calls++;
          if (calls == 1)
            return const Left(
              ValidationFailure(messageKey: ErrorKeys.productTypeLocked),
            );
          return Right(_saved());
        }),
        registry: ProductDraftRegistry()..register(section),
        events: events,
      );
      cubit.setBaseline(DateTime.utc(2026, 12, 1));
      await Future.wait([cubit.save(), cubit.save()]);
      expect(calls, 1);
      expect(cubit.state.failure?.messageKey, ErrorKeys.productTypeLocked);
      expect(section.isDirty, isTrue);
      await cubit.save();
      expect(section.savedCount, 1);
      await cubit.close();
      await events.close();
    },
  );
  test('validation blocks the RPC and retains dirty state', () async {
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
    final repository = _Repository((_) async => Right(_saved()));
    final events = ProductDetailsEvents();
    final cubit = _coordinator(
      repository: repository,
      registry: registry,
      events: events,
    );
    cubit.setBaseline(DateTime.utc(2026, 12, 1));

    await cubit.save();

    expect(repository.lastCommand, isNull);
    expect(cubit.state.issues, hasLength(1));
    expect(section.isDirty, isTrue);
    expect(cubit.state.status, SaveStatus.idle);

    await cubit.close();
    await events.close();
  });

  test(
    'successful save sends the exact baseline and only dirty payload',
    () async {
      final section = _Section();
      final registry = ProductDraftRegistry()..register(section);
      final repository = _Repository(
        (_) async =>
            Right(_saved(cleanupPaths: const ['products/old-image.webp'])),
      );
      final events = ProductDetailsEvents();
      final baseline = DateTime.parse('2026-12-01T10:11:12.123+02:00');
      var cleanupCalled = false;
      late ProductDraftCoordinatorCubit cubit;
      cubit = _coordinator(
        repository: repository,
        registry: registry,
        events: events,
        cleanup: (paths) async {
          cleanupCalled = true;
          expect(paths, ['products/old-image.webp']);
          expect(section.savedCount, 1);
          expect(cubit.state.status, SaveStatus.saved);
        },
      );
      cubit.setBaseline(baseline);
      final completion = events.stream.first;

      await cubit.save();

      expect(repository.lastCommand?.expectedUpdatedAt, baseline);
      expect(repository.lastCommand?.payload, {
        'header': {'name': 'Sample'},
      });
      expect(section.savedCount, 1);
      expect(section.isDirty, isFalse);
      expect(cubit.state.status, SaveStatus.saved);
      expect(cubit.state.updatedAt, _saved().updatedAt);
      expect(cleanupCalled, isTrue);
      expect(await completion, isA<SaveCompleted>());

      await cubit.close();
      await events.close();
    },
  );

  test('edits made while the RPC is in flight remain dirty', () async {
    final section = _Section();
    final registry = ProductDraftRegistry()..register(section);
    final repository = _Repository((_) async {
      section.name = 'Edited during save';
      return Right(_saved());
    });
    final events = ProductDetailsEvents();
    final cubit = _coordinator(
      repository: repository,
      registry: registry,
      events: events,
    );
    cubit.setBaseline(DateTime.utc(2026, 12, 1));

    await cubit.save();

    expect(cubit.state.status, SaveStatus.saved);
    expect(section.lastSubmittedPayload, {
      'header': {'name': 'Sample'},
    });
    expect(section.name, 'Edited during save');
    expect(section.isDirty, isTrue);

    await cubit.close();
    await events.close();
  });

  test('ERP30 produces conflict and retains all dirty edits', () async {
    final section = _Section();
    final registry = ProductDraftRegistry()..register(section);
    final repository = _Repository(
      (_) async => Left(
        const ServerFailure(messageKey: ErpErrorKeys.productVersionConflict),
      ),
    );
    final events = ProductDetailsEvents();
    final cubit = _coordinator(
      repository: repository,
      registry: registry,
      events: events,
    );
    cubit.setBaseline(DateTime.utc(2026, 12, 1));

    await cubit.save();

    expect(cubit.state.status, SaveStatus.conflict);
    expect(
      cubit.state.failure?.messageKey,
      ErpErrorKeys.productVersionConflict,
    );
    expect(section.isDirty, isTrue);
    expect(section.savedCount, 0);

    await cubit.close();
    await events.close();
  });

  test(
    'a non-conflict failure is an error and does not clear dirty edits',
    () async {
      final section = _Section();
      final registry = ProductDraftRegistry()..register(section);
      final repository = _Repository((_) async => Left(const NetworkFailure()));
      final events = ProductDetailsEvents();
      final cubit = _coordinator(
        repository: repository,
        registry: registry,
        events: events,
      );
      cubit.setBaseline(DateTime.utc(2026, 12, 1));

      await cubit.save();

      expect(cubit.state.status, SaveStatus.error);
      expect(section.isDirty, isTrue);
      expect(section.savedCount, 0);

      await cubit.close();
      await events.close();
    },
  );

  test('no dirty sections skips the RPC', () async {
    final section = _Section()..isDirty = false;
    final registry = ProductDraftRegistry()..register(section);
    final repository = _Repository((_) async => Right(_saved()));
    final events = ProductDetailsEvents();
    final cubit = _coordinator(
      repository: repository,
      registry: registry,
      events: events,
    );
    cubit.setBaseline(DateTime.utc(2026, 12, 1));

    await cubit.save();

    expect(repository.lastCommand, isNull);
    expect(cubit.state.status, SaveStatus.idle);
    await cubit.close();
    await events.close();
  });

  test(
    'cleanup failure is reported separately after a successful save',
    () async {
      final section = _Section();
      final registry = ProductDraftRegistry()..register(section);
      final repository = _Repository(
        (_) async =>
            Right(_saved(cleanupPaths: const ['products/old-image.webp'])),
      );
      final events = ProductDetailsEvents();
      final received = <ProductDetailsEvent>[];
      final subscription = events.stream.listen(received.add);
      final cubit = _coordinator(
        repository: repository,
        registry: registry,
        events: events,
        cleanup: (_) async => throw StateError('storage cleanup failed'),
      );
      cubit.setBaseline(DateTime.utc(2026, 12, 1));

      await cubit.save();
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, SaveStatus.saved);
      expect(received.whereType<SaveCompleted>(), hasLength(1));
      expect(received.whereType<StorageCleanupFailed>(), hasLength(1));
      expect(section.isDirty, isFalse);

      await subscription.cancel();
      await cubit.close();
      await events.close();
    },
  );

  test('missing baseline prevents an unsafe save', () async {
    final section = _Section();
    final registry = ProductDraftRegistry()..register(section);
    final repository = _Repository((_) async => Right(_saved()));
    final events = ProductDetailsEvents();
    final cubit = _coordinator(
      repository: repository,
      registry: registry,
      events: events,
    );

    await cubit.save();

    expect(repository.lastCommand, isNull);
    expect(cubit.state.status, SaveStatus.error);
    expect(section.isDirty, isTrue);

    await cubit.close();
    await events.close();
  });
}
