import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_draft.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failures.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_type_links_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_types_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';

void main() {
  late _FakeTypesRepository types;
  late _FakeLinksRepository links;
  late ProductTypeDetailsCubit cubit;

  setUp(() {
    types = _FakeTypesRepository();
    links = _FakeLinksRepository();
    cubit = ProductTypeDetailsCubit(
      repository: links,
      productTypesRepository: types,
    );
  });

  tearDown(() async => cubit.close());

  test('loads product type and all four link sections concurrently', () async {
    links.sizeGroups = [_sizeGroup(id: 1, genderId: null, isDefault: true)];

    await cubit.load(9);

    expect(cubit.state, isA<ProductTypeDetailsLoaded>());
    final state = cubit.state as ProductTypeDetailsLoaded;
    expect(state.productType.name, 'Shoes');
    expect(state.sizeGroups, hasLength(1));
    expect(state.attributes, isEmpty);
    expect(state.optionSets, isEmpty);
    expect(state.careInstructions, isEmpty);
    expect(
      links.calls,
      containsAll([
        'get-size-groups',
        'get-attributes',
        'get-option-sets',
        'get-care-instructions',
      ]),
    );
    expect(links.calls, isNot(contains('published-count')));
    expect(links.calls, isNot(contains('get-care-options')));
  });

  test('lookup options load only on first tab visit and are cached', () async {
    await cubit.load(9);

    await cubit.loadOptions(ProductTypeDetailsSection.careInstructions);
    await cubit.loadOptions(ProductTypeDetailsSection.careInstructions);

    expect(
      links.calls.where((call) => call == 'get-care-options'),
      hasLength(1),
    );
  });

  test(
    'a successful link mutation reloads only its section without global loading',
    () async {
      await cubit.load(9);
      final emitted = <ProductTypeDetailsState>[];
      final subscription = cubit.stream.listen(emitted.add);

      await cubit.addSizeGroup(sizeGroupId: 22);
      await subscription.cancel();

      expect(emitted.whereType<ProductTypeDetailsLoading>(), isEmpty);
      expect(
        links.calls.where((call) => call == 'get-size-groups'),
        hasLength(2),
      );
      expect(
        links.calls.where((call) => call == 'get-attributes'),
        hasLength(1),
      );
      expect(
        links.calls.where((call) => call == 'get-option-sets'),
        hasLength(1),
      );
      expect(
        links.calls.where((call) => call == 'get-care-instructions'),
        hasLength(1),
      );
    },
  );

  test(
    'bulk size-group removal calls one repository operation and reloads section',
    () async {
      links.sizeGroups = [
        _sizeGroup(id: 1, genderId: null, isDefault: false),
        _sizeGroup(id: 2, genderId: null, isDefault: false),
      ];
      await cubit.load(9);

      await cubit.removeSizeGroups({1, 2});

      expect(links.calls, contains('delete-size-groups-bulk'));
      expect((cubit.state as ProductTypeDetailsLoaded).sizeGroups, isEmpty);
    },
  );

  test('forced lookup refresh bypasses the cached options', () async {
    await cubit.load(9);

    await cubit.loadOptions(ProductTypeDetailsSection.careInstructions);
    await cubit.loadOptions(
      ProductTypeDetailsSection.careInstructions,
      force: true,
    );

    expect(
      links.calls.where((call) => call == 'get-care-options'),
      hasLength(2),
    );
  });

  test('care instruction CRUD methods target only the care section', () async {
    await cubit.load(9);
    final emitted = <ProductTypeDetailsState>[];
    final subscription = cubit.stream.listen(emitted.add);

    await cubit.addCareInstruction(careInstructionId: 31, isRequired: true);
    await subscription.cancel();

    expect(links.calls, contains('create-care-instruction'));
    expect(links.calls, contains('published-count'));
    expect(
      links.calls.where((call) => call == 'get-care-instructions'),
      hasLength(2),
    );
    expect(
      links.calls.where((call) => call == 'get-size-groups'),
      hasLength(1),
    );
    expect(emitted.whereType<ProductTypeDetailsLoading>(), isEmpty);
  });

  test(
    'adds multiple attributes in one batch and skips existing ids',
    () async {
      links.attributeLinks = [
        const ProductTypeAttributeLink(
          attributeId: 1,
          name: 'Existing',
          code: 'EX',
          dataType: 'text',
          isRequired: false,
          sortOrder: 5,
        ),
      ];
      await cubit.load(9);

      await cubit.addAttributes([1, 2, 2, 3]);

      expect(
        links.calls.where((call) => call == 'create-attributes-bulk'),
        hasLength(1),
      );
      expect(links.batchBodies.map((body) => body['attribute_id']), [2, 3]);
      expect(links.batchBodies.map((body) => body['sort_order']), [6, 7]);
      final state = cubit.state as ProductTypeDetailsLoaded;
      expect(state.attributes.map((item) => item.attributeId), [1, 2, 3]);
      expect(state.optionSets, isEmpty);
      expect(state.careInstructions, isEmpty);
      expect(
        links.calls.where((call) => call == 'get-option-sets'),
        hasLength(1),
      );
      expect(
        links.calls.where((call) => call == 'get-care-instructions'),
        hasLength(1),
      );
    },
  );

  test(
    'batch attribute failure leaves the relationship list unchanged',
    () async {
      links.batchFailure = const ProductTypeDefaultSizeGroupConflictFailure();
      await cubit.load(9);

      await cubit.addAttributes([5, 6]);

      final state = cubit.state as ProductTypeDetailsLoaded;
      expect(state.attributes, isEmpty);
      expect(
        state.updateFailure,
        isA<ProductTypeDefaultSizeGroupConflictFailure>(),
      );
    },
  );

  test(
    'adds option sets and care instructions using one request each',
    () async {
      await cubit.load(9);

      await cubit.addOptionSets([11, 12]);
      await cubit.addCareInstructions([21, 22]);

      expect(links.calls, contains('create-option-sets-bulk'));
      expect(links.calls, contains('create-care-instructions-bulk'));
      expect(
        (cubit.state as ProductTypeDetailsLoaded).careInstructions,
        hasLength(2),
      );
      expect(
        links.batchBodies
            .where((body) => body.containsKey('option_set_id'))
            .map((body) => body['sort_order']),
        [1, 2],
      );
      expect(
        links.batchBodies
            .where((body) => body.containsKey('care_instruction_id'))
            .map((body) => body['sort_order']),
        [1, 2],
      );
    },
  );

  test('moveAttribute swaps adjacent sort orders', () async {
    links.attributeLinks = [
      const ProductTypeAttributeLink(
        attributeId: 1,
        name: 'A',
        code: 'A',
        dataType: 'text',
        isRequired: false,
        sortOrder: 1,
      ),
      const ProductTypeAttributeLink(
        attributeId: 2,
        name: 'B',
        code: 'B',
        dataType: 'text',
        isRequired: false,
        sortOrder: 2,
      ),
    ];
    await cubit.load(9);

    await cubit.moveAttribute(links.attributeLinks.last, moveUp: true);

    final orders = {
      for (final item in (cubit.state as ProductTypeDetailsLoaded).attributes)
        item.attributeId: item.sortOrder,
    };
    expect(orders, {1: 2, 2: 1});
  });

  test(
    'moveAttribute blocks a second concurrent move and sends two patches',
    () async {
      links.attributeLinks = [
        const ProductTypeAttributeLink(
          attributeId: 1,
          name: 'A',
          code: 'A',
          dataType: 'text',
          isRequired: false,
          sortOrder: 1,
        ),
        const ProductTypeAttributeLink(
          attributeId: 2,
          name: 'B',
          code: 'B',
          dataType: 'text',
          isRequired: false,
          sortOrder: 2,
        ),
      ];
      links.attributePatchGate = Completer<void>();
      await cubit.load(9);

      final firstMove = cubit.moveAttribute(
        links.attributeLinks.last,
        moveUp: true,
      );
      await Future<void>.delayed(Duration.zero);
      await cubit.moveAttribute(links.attributeLinks.first, moveUp: false);
      expect(links.attributePatchCalls, 1);

      links.attributePatchGate!.complete();
      await firstMove;
      expect(links.attributePatchCalls, 2);
    },
  );

  test(
    'moveAttribute reloads and restores order after a patch failure',
    () async {
      links.attributeLinks = [
        const ProductTypeAttributeLink(
          attributeId: 1,
          name: 'A',
          code: 'A',
          dataType: 'text',
          isRequired: false,
          sortOrder: 1,
        ),
        const ProductTypeAttributeLink(
          attributeId: 2,
          name: 'B',
          code: 'B',
          dataType: 'text',
          isRequired: false,
          sortOrder: 2,
        ),
      ];
      links.failAttributePatchCall = 1;
      await cubit.load(9);

      await cubit.moveAttribute(links.attributeLinks.last, moveUp: true);

      final state = cubit.state as ProductTypeDetailsLoaded;
      expect(links.attributeLinks.map((item) => item.sortOrder), [1, 2]);
      expect(state.updateFailure, isA<ValidationFailure>());
      expect(
        links.calls.where((call) => call == 'get-attributes').length,
        greaterThan(1),
      );
    },
  );

  test(
    'batch option-set failure leaves the relationship list unchanged',
    () async {
      links.batchFailure = const ValidationFailure();
      await cubit.load(9);

      await cubit.addOptionSets([11, 12]);

      final state = cubit.state as ProductTypeDetailsLoaded;
      expect(state.optionSets, isEmpty);
      expect(state.updateFailure, isA<ValidationFailure>());
    },
  );

  test(
    'batch care-instruction failure leaves the relationship list unchanged',
    () async {
      links.batchFailure = const ValidationFailure();
      await cubit.load(9);

      await cubit.addCareInstructions([21, 22]);

      final state = cubit.state as ProductTypeDetailsLoaded;
      expect(state.careInstructions, isEmpty);
      expect(state.updateFailure, isA<ValidationFailure>());
    },
  );

  test('bulk care-instruction removal sends one repository mutation', () async {
    links.careInstructionLinks.addAll([
      ProductTypeCareInstructionLink(
        careInstruction: _careInstruction(21),
        isRequired: false,
        sortOrder: 1,
      ),
      ProductTypeCareInstructionLink(
        careInstruction: _careInstruction(22),
        isRequired: false,
        sortOrder: 2,
      ),
    ]);
    await cubit.load(9);

    await cubit.removeCareInstructions({21, 22});

    expect(
      links.calls.where((call) => call == 'delete-care-instructions-bulk'),
      hasLength(1),
    );
    expect((cubit.state as ProductTypeDetailsLoaded).careInstructions, isEmpty);
  });

  test('moveOptionSet blocks concurrent moves and sends two patches', () async {
    links.optionSetLinks = [
      const ProductTypeOptionSetLink(
        optionSetId: 1,
        name: 'A',
        code: 'A',
        isRequired: false,
        sortOrder: 1,
      ),
      const ProductTypeOptionSetLink(
        optionSetId: 2,
        name: 'B',
        code: 'B',
        isRequired: false,
        sortOrder: 2,
      ),
    ];
    links.optionSetPatchGate = Completer<void>();
    await cubit.load(9);

    final firstMove = cubit.moveOptionSet(
      links.optionSetLinks.last,
      moveUp: true,
    );
    await Future<void>.delayed(Duration.zero);
    await cubit.moveOptionSet(links.optionSetLinks.first, moveUp: false);
    expect(links.optionSetPatchCalls, 1);

    links.optionSetPatchGate!.complete();
    await firstMove;
    expect(links.optionSetPatchCalls, 2);
  });

  test(
    'moveOptionSet reloads and restores order after a patch failure',
    () async {
      links.optionSetLinks = [
        const ProductTypeOptionSetLink(
          optionSetId: 1,
          name: 'A',
          code: 'A',
          isRequired: false,
          sortOrder: 1,
        ),
        const ProductTypeOptionSetLink(
          optionSetId: 2,
          name: 'B',
          code: 'B',
          isRequired: false,
          sortOrder: 2,
        ),
      ];
      links.failOptionSetPatchCall = 1;
      await cubit.load(9);

      await cubit.moveOptionSet(links.optionSetLinks.last, moveUp: true);

      final state = cubit.state as ProductTypeDetailsLoaded;
      expect(links.optionSetLinks.map((item) => item.sortOrder), [1, 2]);
      expect(state.updateFailure, isA<ValidationFailure>());
      expect(
        links.calls.where((call) => call == 'get-option-sets').length,
        greaterThan(1),
      );
    },
  );

  test('moveOptionSet swaps adjacent sort orders', () async {
    links.optionSetLinks = [
      const ProductTypeOptionSetLink(
        optionSetId: 1,
        name: 'A',
        code: 'A',
        isRequired: false,
        sortOrder: 1,
      ),
      const ProductTypeOptionSetLink(
        optionSetId: 2,
        name: 'B',
        code: 'B',
        isRequired: false,
        sortOrder: 2,
      ),
    ];
    await cubit.load(9);

    await cubit.moveOptionSet(links.optionSetLinks.last, moveUp: true);

    final orders = {
      for (final item in (cubit.state as ProductTypeDetailsLoaded).optionSets)
        item.optionSetId: item.sortOrder,
    };
    expect(orders, {1: 2, 2: 1});
  });

  test(
    'initial header and four link requests are started in parallel',
    () async {
      final gate = Completer<void>();
      types.gate = gate;
      links.gate = gate;

      final loading = cubit.load(9);
      await Future<void>.delayed(Duration.zero);

      expect(types.calls, ['get-type']);
      expect(
        links.calls,
        containsAll([
          'get-size-groups',
          'get-attributes',
          'get-option-sets',
          'get-care-instructions',
        ]),
      );
      gate.complete();
      await loading;
      expect(cubit.state, isA<ProductTypeDetailsLoaded>());
    },
  );

  test(
    'a failed relationship section does not fail the details page',
    () async {
      links.attributeFailure =
          const ProductTypeDefaultSizeGroupConflictFailure();

      await cubit.load(9);

      final state = cubit.state as ProductTypeDetailsLoaded;
      expect(
        state.section(ProductTypeDetailsSection.attributes).status,
        ProductTypeSectionStatus.failed,
      );
      expect(
        state.section(ProductTypeDetailsSection.attributes).failure,
        isA<ProductTypeDefaultSizeGroupConflictFailure>(),
      );
      expect(
        state.section(ProductTypeDetailsSection.sizeGroups).status,
        ProductTypeSectionStatus.loaded,
      );
    },
  );

  test('an older section response cannot replace a newer response', () async {
    await cubit.load(9);
    final oldRequest =
        Completer<Either<Failure, List<ProductTypeSizeGroupLink>>>();
    final newRequest =
        Completer<Either<Failure, List<ProductTypeSizeGroupLink>>>();
    links.sizeGroupRequests.add(oldRequest);
    links.sizeGroupRequests.add(newRequest);

    final older = cubit.reloadSection(ProductTypeDetailsSection.sizeGroups);
    final newer = cubit.reloadSection(ProductTypeDetailsSection.sizeGroups);
    newRequest.complete(
      Right([_sizeGroup(id: 22, genderId: null, isDefault: false)]),
    );
    await newer;
    oldRequest.complete(
      Right([_sizeGroup(id: 11, genderId: null, isDefault: false)]),
    );
    await older;

    final state = cubit.state as ProductTypeDetailsLoaded;
    expect(state.sizeGroups.single.id, 22);
  });

  test(
    'care instruction required flag and sort order update, then unlink',
    () async {
      final careLink = ProductTypeCareInstructionLink(
        careInstruction: _careInstruction(41),
        isRequired: false,
        sortOrder: 10,
      );
      links.careInstructionLinks.add(careLink);
      await cubit.load(9);

      await cubit.updateCareInstruction(
        careLink,
        isRequired: true,
        sortOrder: 30,
      );
      expect(links.careInstructionLinks.single.isRequired, isTrue);
      expect(links.careInstructionLinks.single.sortOrder, 30);

      await cubit.removeCareInstruction(careLink);
      expect(links.careInstructionLinks, isEmpty);
      expect(links.calls, contains('delete-care-instruction'));
    },
  );

  test(
    'care instruction move swaps adjacent positions in steps of ten',
    () async {
      final first = ProductTypeCareInstructionLink(
        careInstruction: _careInstruction(51),
        isRequired: false,
        sortOrder: 0,
      );
      final second = ProductTypeCareInstructionLink(
        careInstruction: _careInstruction(52),
        isRequired: false,
        sortOrder: 0,
      );
      links.careInstructionLinks.addAll([first, second]);
      await cubit.load(9);

      await cubit.moveCareInstruction(first, moveUp: false);

      final ordered = [...links.careInstructionLinks]
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      expect(ordered.map((item) => item.careInstruction.id), [52, 51]);
      expect(ordered.map((item) => item.sortOrder), [10, 20]);
    },
  );

  test(
    'care instruction reorder rolls back the first patch on partial failure',
    () async {
      final first = ProductTypeCareInstructionLink(
        careInstruction: _careInstruction(61),
        isRequired: false,
        sortOrder: 0,
      );
      final second = ProductTypeCareInstructionLink(
        careInstruction: _careInstruction(62),
        isRequired: false,
        sortOrder: 0,
      );
      links.careInstructionLinks.addAll([first, second]);
      await cubit.load(9);
      links.failCarePatchCall = 4;

      await cubit.moveCareInstruction(first, moveUp: false);

      final orders = {
        for (final item in links.careInstructionLinks)
          item.careInstruction.id: item.sortOrder,
      };
      expect(orders, {61: 10, 62: 20});
      expect(
        (cubit.state as ProductTypeDetailsLoaded).updateFailure,
        isNotNull,
      );
    },
  );

  test('rejects a second default size group for the null gender', () async {
    links.sizeGroups = [_sizeGroup(id: 1, genderId: null, isDefault: true)];
    await cubit.load(9);

    await cubit.addSizeGroup(sizeGroupId: 22, genderId: null, isDefault: true);

    final state = cubit.state as ProductTypeDetailsLoaded;
    expect(
      state.updateFailure,
      isA<ProductTypeDefaultSizeGroupConflictFailure>(),
    );
    expect(links.createSizeGroupCalls, 0);
  });

  test(
    'checks published products before making an attribute required',
    () async {
      await cubit.load(9);

      await cubit.addAttribute(attributeId: 44, isRequired: true);

      final countIndex = links.calls.indexOf('published-count');
      final createIndex = links.calls.indexOf('create-attribute');
      expect(countIndex, greaterThanOrEqualTo(0));
      expect(createIndex, greaterThan(countIndex));
      final state = cubit.state as ProductTypeDetailsLoaded;
      expect(state.publishedProductCount, 6);
    },
  );
}

CareInstruction _careInstruction(int id) => CareInstruction(
  id: id,
  name: 'Care $id',
  code: 'CARE-$id',
  careType: CareType.washing,
  isActive: true,
);

ProductType _type() => const ProductType(
  id: 9,
  name: 'Shoes',
  code: 'SHOE',
  sortOrder: 0,
  isActive: true,
  productCount: 0,
  sizeGroupCount: 0,
  attributeCount: 0,
  optionSetCount: 0,
  careInstructionCount: 0,
);

ProductTypeSizeGroupLink _sizeGroup({
  required int id,
  required int? genderId,
  required bool isDefault,
}) => ProductTypeSizeGroupLink(
  id: id,
  sizeGroupId: id + 10,
  sizeGroupName: 'Group',
  sizeGroupCode: 'GRP',
  genderId: genderId,
  genderName: null,
  isDefault: isDefault,
  sortOrder: 0,
);

class _FakeTypesRepository implements ProductTypesRepository {
  Completer<void>? gate;
  final List<String> calls = [];

  @override
  bool get usageCountsAvailable => true;

  @override
  Future<Either<Failure, ProductType>> getById(int id) async {
    calls.add('get-type');
    await gate?.future;
    return Right(_type());
  }

  @override
  Future<Either<Failure, PaginatedResult<ProductType>>> getPage(
    ProductTypeListQuery query,
  ) async => const Right(
    PaginatedResult(items: [], totalCount: 0, currentPage: 1, totalPages: 0),
  );

  @override
  Future<Either<Failure, ProductType>> create(ProductTypeDraft draft) async =>
      Right(_type());

  @override
  Future<Either<Failure, ProductType>> update({
    required int id,
    required ProductTypeDraft draft,
  }) async => Right(_type());

  @override
  Future<Either<Failure, Unit>> setActive({
    required int id,
    required bool isActive,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> delete(int id) async => const Right(unit);
}

class _FakeLinksRepository implements ProductTypeLinksRepository {
  List<ProductTypeSizeGroupLink> sizeGroups = [];
  List<ProductTypeAttributeLink> attributeLinks = [];
  List<ProductTypeOptionSetLink> optionSetLinks = [];
  final List<Map<String, dynamic>> batchBodies = [];
  Failure? batchFailure;
  final List<String> calls = [];
  final List<ProductTypeCareInstructionLink> careInstructionLinks = [];
  final List<Map<String, dynamic>> carePatchBodies = [];
  int carePatchCallCount = 0;
  int? failCarePatchCall;
  Completer<void>? gate;
  Failure? attributeFailure;
  final List<Completer<Either<Failure, List<ProductTypeSizeGroupLink>>>>
  sizeGroupRequests = [];
  int createSizeGroupCalls = 0;
  Completer<void>? attributePatchGate;
  int attributePatchCalls = 0;
  int? failAttributePatchCall;
  int optionSetPatchCalls = 0;
  int? failOptionSetPatchCall;
  Completer<void>? optionSetPatchGate;

  @override
  Future<Either<Failure, List<ProductTypeSizeGroupLink>>> getSizeGroupLinks(
    int id,
  ) async {
    calls.add('get-size-groups');
    await gate?.future;
    if (sizeGroupRequests.isNotEmpty)
      return sizeGroupRequests.removeAt(0).future;
    return Right(sizeGroups);
  }

  @override
  Future<Either<Failure, List<ProductTypeAttributeLink>>> getAttributeLinks(
    int id,
  ) async {
    calls.add('get-attributes');
    await gate?.future;
    final failure = attributeFailure;
    return failure == null ? Right(attributeLinks) : Left(failure);
  }

  @override
  Future<Either<Failure, List<ProductTypeOptionSetLink>>> getOptionSetLinks(
    int id,
  ) async {
    calls.add('get-option-sets');
    await gate?.future;
    return Right(optionSetLinks);
  }

  @override
  Future<Either<Failure, List<ProductTypeCareInstructionLink>>>
  getCareInstructionLinks(int id) async {
    calls.add('get-care-instructions');
    await gate?.future;
    return Right(careInstructionLinks);
  }

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getSizeGroupOptions() async => const Right([]);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getAttributeOptions() async => const Right([]);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getOptionSetOptions() async => const Right([]);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getCareInstructionOptions() async {
    calls.add('get-care-options');
    return const Right([]);
  }

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getGenderOptions() async => const Right([]);

  @override
  Future<Either<Failure, Unit>> createSizeGroupLink(
    Map<String, dynamic> body,
  ) async {
    createSizeGroupCalls++;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> patchSizeGroupLink(
    int id,
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteSizeGroupLink(int id) async =>
      const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteSizeGroupLinks(
    int productTypeId,
    List<int> linkIds,
  ) async {
    calls.add('delete-size-groups-bulk');
    sizeGroups.removeWhere((item) => linkIds.contains(item.id));
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> createAttributeLink(
    Map<String, dynamic> body,
  ) async {
    calls.add('create-attribute');
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> createAttributeLinks(
    List<Map<String, dynamic>> bodies,
  ) async {
    calls.add('create-attributes-bulk');
    batchBodies.addAll(bodies);
    final failure = batchFailure;
    if (failure != null) return Left(failure);
    for (final body in bodies) {
      final id = body['attribute_id'] as int;
      attributeLinks.add(
        ProductTypeAttributeLink(
          attributeId: id,
          name: 'Attribute $id',
          code: 'ATTR$id',
          dataType: 'text',
          isRequired: body['is_required'] as bool,
          sortOrder: body['sort_order'] as int,
        ),
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> patchAttributeLink(
    int productTypeId,
    int attributeId,
    Map<String, dynamic> body,
  ) async {
    attributePatchCalls++;
    await attributePatchGate?.future;
    if (attributePatchCalls == failAttributePatchCall) {
      return const Left(ValidationFailure());
    }
    final index = attributeLinks.indexWhere(
      (item) => item.attributeId == attributeId,
    );
    if (index >= 0) {
      final item = attributeLinks[index];
      attributeLinks[index] = ProductTypeAttributeLink(
        attributeId: item.attributeId,
        name: item.name,
        code: item.code,
        dataType: item.dataType,
        isRequired: body['is_required'] as bool? ?? item.isRequired,
        sortOrder: body['sort_order'] as int? ?? item.sortOrder,
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> deleteAttributeLink(
    int productTypeId,
    int attributeId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteAttributeLinks(
    int productTypeId,
    List<int> attributeIds,
  ) async {
    calls.add('delete-attributes-bulk');
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> createCareInstructionLinks(
    List<Map<String, dynamic>> bodies,
  ) async {
    calls.add('create-care-instructions-bulk');
    batchBodies.addAll(bodies);
    final failure = batchFailure;
    if (failure != null) return Left(failure);
    for (final body in bodies) {
      careInstructionLinks.add(
        ProductTypeCareInstructionLink(
          careInstruction: _careInstruction(body['care_instruction_id'] as int),
          isRequired: body['is_required'] as bool,
          sortOrder: body['sort_order'] as int,
        ),
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> createCareInstructionLink(
    Map<String, dynamic> body,
  ) async {
    calls.add('create-care-instruction');
    careInstructionLinks.add(
      ProductTypeCareInstructionLink(
        careInstruction: _careInstruction(body['care_instruction_id'] as int),
        isRequired: body['is_required'] as bool,
        sortOrder: body['sort_order'] as int,
      ),
    );
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> patchCareInstructionLink(
    int productTypeId,
    int careInstructionId,
    Map<String, dynamic> body,
  ) async {
    calls.add('patch-care-instruction');
    carePatchCallCount++;
    carePatchBodies.add(body);
    if (carePatchCallCount == failCarePatchCall) {
      return const Left(ProductTypeDefaultSizeGroupConflictFailure());
    }
    final index = careInstructionLinks.indexWhere(
      (item) => item.careInstruction.id == careInstructionId,
    );
    if (index >= 0) {
      final current = careInstructionLinks[index];
      careInstructionLinks[index] = ProductTypeCareInstructionLink(
        careInstruction: current.careInstruction,
        isRequired: body['is_required'] as bool? ?? current.isRequired,
        sortOrder: body['sort_order'] as int? ?? current.sortOrder,
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> deleteCareInstructionLink(
    int productTypeId,
    int careInstructionId,
  ) async {
    calls.add('delete-care-instruction');
    careInstructionLinks.removeWhere(
      (item) => item.careInstruction.id == careInstructionId,
    );
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> deleteCareInstructionLinks(
    int productTypeId,
    List<int> careInstructionIds,
  ) async {
    calls.add('delete-care-instructions-bulk');
    careInstructionLinks.removeWhere(
      (item) => careInstructionIds.contains(item.careInstruction.id),
    );
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> deleteAllProductTypeLinks(
    int productTypeId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createOptionSetLink(
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createOptionSetLinks(
    List<Map<String, dynamic>> bodies,
  ) async {
    calls.add('create-option-sets-bulk');
    batchBodies.addAll(bodies);
    final failure = batchFailure;
    if (failure != null) return Left(failure);
    for (final body in bodies) {
      final id = body['option_set_id'] as int;
      optionSetLinks.add(
        ProductTypeOptionSetLink(
          optionSetId: id,
          name: 'Option set $id',
          code: 'OPT$id',
          isRequired: body['is_required'] as bool,
          sortOrder: body['sort_order'] as int,
        ),
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> patchOptionSetLink(
    int productTypeId,
    int optionSetId,
    Map<String, dynamic> body,
  ) async {
    optionSetPatchCalls++;
    await optionSetPatchGate?.future;
    if (optionSetPatchCalls == failOptionSetPatchCall) {
      return const Left(ValidationFailure());
    }
    final index = optionSetLinks.indexWhere(
      (item) => item.optionSetId == optionSetId,
    );
    if (index >= 0) {
      final item = optionSetLinks[index];
      optionSetLinks[index] = ProductTypeOptionSetLink(
        optionSetId: item.optionSetId,
        name: item.name,
        code: item.code,
        isRequired: body['is_required'] as bool? ?? item.isRequired,
        sortOrder: body['sort_order'] as int? ?? item.sortOrder,
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> deleteOptionSetLink(
    int productTypeId,
    int optionSetId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteOptionSetLinks(
    int productTypeId,
    List<int> optionSetIds,
  ) async {
    calls.add('delete-option-sets-bulk');
    return const Right(unit);
  }

  @override
  Future<Either<Failure, int>> getPublishedProductCount(
    int productTypeId,
  ) async {
    calls.add('published-count');
    return const Right(6);
  }
}
