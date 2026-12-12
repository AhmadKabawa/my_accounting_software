import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_draft.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_type_links_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_types_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_form/product_type_form_cubit.dart';

class _TypesRepository implements ProductTypesRepository {
  @override
  bool get usageCountsAvailable => true;

  int deleteCalls = 0;

  @override
  Future<Either<Failure, ProductType>> create(ProductTypeDraft draft) async =>
      Right(_type(10));

  @override
  Future<Either<Failure, Unit>> delete(int id) async {
    deleteCalls++;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, ProductType>> getById(int id) async =>
      Right(_type(id));

  @override
  Future<Either<Failure, PaginatedResult<ProductType>>> getPage(
    ProductTypeListQuery query,
  ) async => const Right(
    PaginatedResult(items: [], totalCount: 0, currentPage: 1, totalPages: 0),
  );

  @override
  Future<Either<Failure, Unit>> setActive({
    required int id,
    required bool isActive,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, ProductType>> update({
    required int id,
    required ProductTypeDraft draft,
  }) async => Right(_type(id));
}

ProductType _type(int id) => ProductType(
  id: id,
  name: 'Shoes copy',
  code: 'SHOE_COPY',
  sortOrder: 4,
  isActive: true,
  productCount: 0,
  sizeGroupCount: 0,
  attributeCount: 0,
  optionSetCount: 0,
  careInstructionCount: 0,
);

class _LinksRepository implements ProductTypeLinksRepository {
  final List<Map<String, dynamic>> sizeGroupWrites = [];
  final List<Map<String, dynamic>> attributeWrites = [];
  final List<Map<String, dynamic>> optionSetWrites = [];
  final List<Map<String, dynamic>> careWrites = [];
  bool failOptionSetWrite = false;
  int cleanupCalls = 0;

  @override
  Future<Either<Failure, List<ProductTypeSizeGroupLink>>> getSizeGroupLinks(
    int id,
  ) async => const Right([
    ProductTypeSizeGroupLink(
      id: 1,
      sizeGroupId: 20,
      sizeGroupName: 'Alpha',
      sizeGroupCode: 'ALPHA',
      genderId: 4,
      genderName: 'Men',
      isDefault: true,
      sortOrder: 3,
    ),
  ]);

  @override
  Future<Either<Failure, List<ProductTypeAttributeLink>>> getAttributeLinks(
    int id,
  ) async => const Right([
    ProductTypeAttributeLink(
      attributeId: 30,
      name: 'Fabric',
      code: 'FAB',
      dataType: 'text',
      isRequired: true,
      sortOrder: 2,
    ),
  ]);

  @override
  Future<Either<Failure, List<ProductTypeOptionSetLink>>> getOptionSetLinks(
    int id,
  ) async => const Right([
    ProductTypeOptionSetLink(
      optionSetId: 40,
      name: 'Fit',
      code: 'FIT',
      isRequired: false,
      sortOrder: 5,
    ),
  ]);

  @override
  Future<Either<Failure, List<ProductTypeCareInstructionLink>>>
  getCareInstructionLinks(int id) async => const Right([
    ProductTypeCareInstructionLink(
      careInstruction: CareInstruction(
        id: 50,
        name: 'Wash cold',
        code: 'WASH_COLD',
        careType: CareType.washing,
        isActive: true,
        sortOrder: 8,
      ),
      isRequired: true,
      sortOrder: 6,
    ),
  ]);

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
  getCareInstructionOptions() async => const Right([]);

  @override
  Future<Either<Failure, List<ProductTypeLinkOption>>>
  getGenderOptions() async => const Right([]);

  @override
  Future<Either<Failure, Unit>> createSizeGroupLink(
    Map<String, dynamic> body,
  ) async {
    sizeGroupWrites.add(body);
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
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createAttributeLink(
    Map<String, dynamic> body,
  ) async {
    attributeWrites.add(body);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> createAttributeLinks(
    List<Map<String, dynamic>> bodies,
  ) async {
    attributeWrites.addAll(bodies);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> patchAttributeLink(
    int productTypeId,
    int attributeId,
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteAttributeLink(
    int productTypeId,
    int attributeId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteAttributeLinks(
    int productTypeId,
    List<int> attributeIds,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createOptionSetLink(
    Map<String, dynamic> body,
  ) async {
    optionSetWrites.add(body);
    return failOptionSetWrite
        ? const Left(ValidationFailure(messageKey: ErrorKeys.conflict))
        : const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> createOptionSetLinks(
    List<Map<String, dynamic>> bodies,
  ) async {
    optionSetWrites.addAll(bodies);
    return failOptionSetWrite
        ? const Left(ValidationFailure())
        : const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> patchOptionSetLink(
    int productTypeId,
    int optionSetId,
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteOptionSetLink(
    int productTypeId,
    int optionSetId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteOptionSetLinks(
    int productTypeId,
    List<int> optionSetIds,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createCareInstructionLink(
    Map<String, dynamic> body,
  ) async {
    careWrites.add(body);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> createCareInstructionLinks(
    List<Map<String, dynamic>> bodies,
  ) async {
    careWrites.addAll(bodies);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> patchCareInstructionLink(
    int productTypeId,
    int careInstructionId,
    Map<String, dynamic> body,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteCareInstructionLink(
    int productTypeId,
    int careInstructionId,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteCareInstructionLinks(
    int productTypeId,
    List<int> careInstructionIds,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteAllProductTypeLinks(
    int productTypeId,
  ) async {
    cleanupCalls++;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, int>> getPublishedProductCount(
    int productTypeId,
  ) async => const Right(0);
}

void main() {
  test(
    'duplicates every product type relationship and preserves flags/order',
    () async {
      final types = _TypesRepository();
      final links = _LinksRepository();
      final cubit = ProductTypeFormCubit(
        repository: types,
        linksRepository: links,
        flashMessages: FlashMessages(),
      );

      await cubit.save(
        copyFromProductTypeId: 9,
        draft: const ProductTypeDraft(
          name: 'Shoes copy',
          code: 'SHOE_COPY',
          sortOrder: 4,
          isActive: true,
        ),
      );

      expect(links.sizeGroupWrites.single, {
        'product_type_id': 10,
        'size_group_id': 20,
        'gender_id': 4,
        'is_default': true,
        'sort_order': 3,
      });
      expect(links.attributeWrites.single['is_required'], isTrue);
      expect(links.attributeWrites.single['sort_order'], 2);
      expect(links.optionSetWrites.single['is_required'], isFalse);
      expect(links.optionSetWrites.single['sort_order'], 5);
      expect(links.careWrites.single['care_instruction_id'], 50);
      expect(links.careWrites.single['is_required'], isTrue);
      expect(links.careWrites.single['sort_order'], 6);
      expect(types.deleteCalls, 0);
      await cubit.close();
    },
  );

  test(
    'rolls back the new type and all links when one relationship fails',
    () async {
      final types = _TypesRepository();
      final links = _LinksRepository()..failOptionSetWrite = true;
      final cubit = ProductTypeFormCubit(
        repository: types,
        linksRepository: links,
        flashMessages: FlashMessages(),
      );

      await cubit.save(
        copyFromProductTypeId: 9,
        draft: const ProductTypeDraft(
          name: 'Shoes copy',
          code: 'SHOE_COPY',
          sortOrder: 4,
          isActive: true,
        ),
      );

      expect(links.cleanupCalls, 1);
      expect(types.deleteCalls, 1);
      await cubit.close();
    },
  );
}
