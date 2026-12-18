import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failures.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_type_links_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_types_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';

class ProductTypeDetailsCubit extends BaseCubit<ProductTypeDetailsState, void> {
  ProductTypeDetailsCubit({
    required ProductTypeLinksRepository repository,
    required ProductTypesRepository productTypesRepository,
  }) : _repository = repository,
       _productTypesRepository = productTypesRepository,
       super(const ProductTypeDetailsInitial());

  final ProductTypeLinksRepository _repository;
  final ProductTypesRepository _productTypesRepository;
  int _requestVersion = 0;
  int? _currentProductTypeId;

  final Map<ProductTypeDetailsSection, int> _sectionVersions = {};
  final Map<ProductTypeDetailsSection, int> _optionVersions = {};

  Future<void> load(int productTypeId) async {
    if (_currentProductTypeId != productTypeId) {
      _currentProductTypeId = productTypeId;
    }
    final version = ++_requestVersion;
    for (final section in ProductTypeDetailsSection.values) {
      _sectionVersions[section] = (_sectionVersions[section] ?? 0) + 1;
      _optionVersions[section] = (_optionVersions[section] ?? 0) + 1;
    }
    emit(const ProductTypeDetailsLoading());

    // Header and all four relationship sections start together. Lookup lists
    // are deliberately deferred until the user opens their tab.
    final results = await Future.wait<Object>([
      _productTypesRepository.getById(productTypeId),
      _repository.getSizeGroupLinks(productTypeId),
      _repository.getAttributeLinks(productTypeId),
      _repository.getOptionSetLinks(productTypeId),
      _repository.getCareInstructionLinks(productTypeId),
    ]);
    if (isClosed || version != _requestVersion) return;

    final productType = results[0] as Either<Failure, ProductType>;
    final typeFailure = _failureFrom(productType);
    if (typeFailure != null) {
      emit(ProductTypeDetailsFailed(typeFailure));
      return;
    }
    final sizeGroups =
        results[1] as Either<Failure, List<ProductTypeSizeGroupLink>>;
    final attributes =
        results[2] as Either<Failure, List<ProductTypeAttributeLink>>;
    final optionSets =
        results[3] as Either<Failure, List<ProductTypeOptionSetLink>>;
    final careInstructions =
        results[4] as Either<Failure, List<ProductTypeCareInstructionLink>>;
    emit(
      ProductTypeDetailsLoaded(
        productType: productType.getOrElse(
          () => throw StateError('Unreachable'),
        ),
        productTypeId: productTypeId,
        sizeGroups: sizeGroups.getOrElse(() => const []),
        attributes: attributes.getOrElse(() => const []),
        optionSets: optionSets.getOrElse(() => const []),
        careInstructions: careInstructions.getOrElse(() => const []),
        sizeGroupOptions: const [],
        attributeOptions: const [],
        optionSetOptions: const [],
        genderOptions: const [],
        careInstructionOptions: const [],
        sections: {
          ProductTypeDetailsSection.sizeGroups: _snapshot(sizeGroups),
          ProductTypeDetailsSection.attributes: _snapshot(attributes),
          ProductTypeDetailsSection.optionSets: _snapshot(optionSets),
          ProductTypeDetailsSection.careInstructions: _snapshot(
            careInstructions,
          ),
        },
      ),
    );
  }

  ProductTypeSectionSnapshot _snapshot<T>(Either<Failure, T> result) =>
      result.fold(
        (failure) => ProductTypeSectionSnapshot(
          status: ProductTypeSectionStatus.failed,
          failure: failure,
        ),
        (_) => const ProductTypeSectionSnapshot(
          status: ProductTypeSectionStatus.loaded,
        ),
      );

  Future<void> loadOptions(
    ProductTypeDetailsSection section, {
    bool force = false,
    bool showLoading = true,
  }) async {
    final current = _loaded;
    if (current == null) return;
    final previous = current.optionState(section);
    if (!force &&
        (previous.status == ProductTypeSectionStatus.loaded ||
            previous.status == ProductTypeSectionStatus.loading)) {
      return;
    }
    final version = (_optionVersions[section] ?? 0) + 1;
    _optionVersions[section] = version;
    if (showLoading) {
      final states = {...current.optionStates};
      states[section] = previous.copyWith(
        status: ProductTypeSectionStatus.loading,
        clearFailure: true,
      );
      emit(current.copyWith(optionStates: states));
    }

    if (section == ProductTypeDetailsSection.sizeGroups) {
      final results = await Future.wait<Object>([
        _repository.getSizeGroupOptions(),
        _repository.getGenderOptions(),
      ]);
      final latest = _loaded;
      if (latest == null || isClosed || _optionVersions[section] != version)
        return;
      final sizes = results[0] as Either<Failure, List<ProductTypeLinkOption>>;
      final genders =
          results[1] as Either<Failure, List<ProductTypeLinkOption>>;
      final failure = _failureFrom(sizes) ?? _failureFrom(genders);
      final next = {...latest.optionStates};
      next[section] = ProductTypeSectionSnapshot(
        status: failure == null
            ? ProductTypeSectionStatus.loaded
            : ProductTypeSectionStatus.failed,
        failure: failure,
      );
      emit(
        latest.copyWith(
          sizeGroupOptions: sizes.getOrElse(() => latest.sizeGroupOptions),
          genderOptions: genders.getOrElse(() => latest.genderOptions),
          optionStates: next,
        ),
      );
      return;
    }

    final result = switch (section) {
      ProductTypeDetailsSection.attributes =>
        await _repository.getAttributeOptions(),
      ProductTypeDetailsSection.optionSets =>
        await _repository.getOptionSetOptions(),
      ProductTypeDetailsSection.careInstructions =>
        await _repository.getCareInstructionOptions(),
      ProductTypeDetailsSection.sizeGroups => throw StateError('Handled above'),
    };
    final latest = _loaded;
    if (latest == null || isClosed || _optionVersions[section] != version)
      return;
    final failure = _failureFrom(result);
    final next = {...latest.optionStates};
    next[section] = ProductTypeSectionSnapshot(
      status: failure == null
          ? ProductTypeSectionStatus.loaded
          : ProductTypeSectionStatus.failed,
      failure: failure,
    );
    emit(
      latest.copyWith(
        attributeOptions: section == ProductTypeDetailsSection.attributes
            ? result.getOrElse(() => latest.attributeOptions)
            : latest.attributeOptions,
        optionSetOptions: section == ProductTypeDetailsSection.optionSets
            ? result.getOrElse(() => latest.optionSetOptions)
            : latest.optionSetOptions,
        careInstructionOptions:
            section == ProductTypeDetailsSection.careInstructions
            ? result.getOrElse(() => latest.careInstructionOptions)
            : latest.careInstructionOptions,
        optionStates: next,
      ),
    );
  }

  Future<void> reloadSection(ProductTypeDetailsSection section) async {
    final current = _loaded;
    if (current == null) return;
    final version = (_sectionVersions[section] ?? 0) + 1;
    _sectionVersions[section] = version;
    final states = {...current.sections};
    states[section] = current
        .section(section)
        .copyWith(status: ProductTypeSectionStatus.loading, clearFailure: true);
    emit(current.copyWith(sections: states));

    switch (section) {
      case ProductTypeDetailsSection.sizeGroups:
        await _reloadSectionData<ProductTypeSizeGroupLink>(
          section,
          _repository.getSizeGroupLinks,
          (state, data) => state.copyWith(sizeGroups: data),
          version,
        );
        break;
      case ProductTypeDetailsSection.attributes:
        await _reloadSectionData<ProductTypeAttributeLink>(
          section,
          _repository.getAttributeLinks,
          (state, data) => state.copyWith(attributes: data),
          version,
        );
        break;
      case ProductTypeDetailsSection.optionSets:
        await _reloadSectionData<ProductTypeOptionSetLink>(
          section,
          _repository.getOptionSetLinks,
          (state, data) => state.copyWith(optionSets: data),
          version,
        );
        break;
      case ProductTypeDetailsSection.careInstructions:
        await _reloadSectionData<ProductTypeCareInstructionLink>(
          section,
          _repository.getCareInstructionLinks,
          (state, data) => state.copyWith(careInstructions: data),
          version,
        );
        break;
    }
  }

  Future<void> _reloadSectionData<T>(
    ProductTypeDetailsSection section,
    Future<Either<Failure, List<T>>> Function(int) loader,
    ProductTypeDetailsLoaded Function(ProductTypeDetailsLoaded, List<T>) apply,
    int version,
  ) async {
    final current = _loaded;
    if (current == null) return;
    final result = await loader(current.productTypeId);
    final latest = _loaded;
    if (latest == null || isClosed || _sectionVersions[section] != version)
      return;
    final failure = _failureFrom(result);
    final states = {...latest.sections};
    states[section] = ProductTypeSectionSnapshot(
      status: failure == null
          ? ProductTypeSectionStatus.loaded
          : ProductTypeSectionStatus.failed,
      failure: failure,
      processingKeys: latest.section(section).processingKeys,
    );
    final next = result.fold((_) => latest, (data) => apply(latest, data));
    emit(next.copyWith(sections: states));
  }

  Failure? _failureFrom<T>(Either<Failure, T> result) =>
      result.fold((failure) => failure, (_) => null);

  Future<void> addSizeGroup({
    required int sizeGroupId,
    int? genderId,
    bool isDefault = false,
    int sortOrder = 0,
  }) async {
    final current = _loaded;
    if (current == null) return;
    if (isDefault &&
        current.sizeGroups.any(
          (item) => item.isDefault && item.genderId == genderId,
        )) {
      emit(
        current.copyWith(
          updateFailure: const ProductTypeDefaultSizeGroupConflictFailure(),
        ),
      );
      return;
    }
    await _mutate(
      'size-group-add',
      section: ProductTypeDetailsSection.sizeGroups,
      request: () => _repository.createSizeGroupLink({
        'product_type_id': current.productTypeId,
        'size_group_id': sizeGroupId,
        'gender_id': genderId,
        'is_default': isDefault,
        'sort_order': sortOrder,
      }),
    );
  }

  Future<void> updateSizeGroup({
    required ProductTypeSizeGroupLink link,
    bool? isDefault,
    int? sortOrder,
  }) async {
    final current = _loaded;
    if (current == null) return;
    if (isDefault == true &&
        current.sizeGroups.any(
          (item) =>
              item.id != link.id &&
              item.isDefault &&
              item.genderId == link.genderId,
        )) {
      emit(
        current.copyWith(
          updateFailure: const ProductTypeDefaultSizeGroupConflictFailure(),
        ),
      );
      return;
    }
    await _mutate(
      'size-group-${link.id}',
      section: ProductTypeDetailsSection.sizeGroups,
      request: () => _repository.patchSizeGroupLink(link.id, {
        if (isDefault != null) 'is_default': isDefault,
        if (sortOrder != null) 'sort_order': sortOrder,
      }),
    );
  }

  Future<void> removeSizeGroup(ProductTypeSizeGroupLink link) async {
    await _mutate(
      'size-group-${link.id}',
      section: ProductTypeDetailsSection.sizeGroups,
      request: () => _repository.deleteSizeGroupLink(link.id),
    );
  }

  Future<void> removeSizeGroups(Set<int> linkIds) async {
    final current = _loaded;
    if (current == null || linkIds.isEmpty) return;
    await _mutate(
      'size-group-bulk-delete',
      section: ProductTypeDetailsSection.sizeGroups,
      request: () => _repository.deleteSizeGroupLinks(
        current.productTypeId,
        linkIds.toList(growable: false),
      ),
    );
  }

  Future<void> addAttribute({
    required int attributeId,
    bool isRequired = false,
    int sortOrder = 0,
  }) async {
    final current = _loaded;
    if (current == null) return;
    await _mutate(
      'attribute-add',
      section: ProductTypeDetailsSection.attributes,
      request: () => _repository.createAttributeLink({
        'product_type_id': current.productTypeId,
        'attribute_id': attributeId,
        'is_required': isRequired,
        'sort_order': sortOrder,
      }),
      checkPublishedProducts: isRequired,
    );
  }

  Future<void> addAttributes(List<int> ids) async {
    final current = _loaded;
    if (current == null ||
        ids.isEmpty ||
        current.section(ProductTypeDetailsSection.attributes).status !=
            ProductTypeSectionStatus.loaded ||
        current
            .section(ProductTypeDetailsSection.attributes)
            .processingKeys
            .isNotEmpty) {
      return;
    }
    final linked = current.attributes.map((item) => item.attributeId).toSet();
    final additions = ids.toSet().where((id) => !linked.contains(id)).toList();
    if (additions.isEmpty) return;
    final nextOrder =
        current.attributes.fold<int>(
          0,
          (value, item) => item.sortOrder > value ? item.sortOrder : value,
        ) +
        1;
    await _mutate(
      'attribute-add',
      section: ProductTypeDetailsSection.attributes,
      request: () => _repository.createAttributeLinks([
        for (var index = 0; index < additions.length; index++)
          {
            'product_type_id': current.productTypeId,
            'attribute_id': additions[index],
            'is_required': false,
            'sort_order': nextOrder + index,
          },
      ]),
    );
  }

  Future<void> updateAttribute(
    ProductTypeAttributeLink link, {
    bool? isRequired,
    int? sortOrder,
  }) async {
    final current = _loaded;
    if (current == null) return;
    await _mutate(
      'attribute-${link.attributeId}',
      section: ProductTypeDetailsSection.attributes,
      request: () => _repository
          .patchAttributeLink(current.productTypeId, link.attributeId, {
            if (isRequired != null) 'is_required': isRequired,
            if (sortOrder != null) 'sort_order': sortOrder,
          }),
      checkPublishedProducts: isRequired == true,
    );
  }

  Future<void> removeAttribute(ProductTypeAttributeLink link) async {
    final current = _loaded;
    if (current == null) return;
    await _mutate(
      'attribute-${link.attributeId}',
      section: ProductTypeDetailsSection.attributes,
      request: () => _repository.deleteAttributeLink(
        current.productTypeId,
        link.attributeId,
      ),
    );
  }

  Future<void> removeAttributes(Set<int> attributeIds) async {
    final current = _loaded;
    if (current == null || attributeIds.isEmpty) return;
    await _mutate(
      'attribute-bulk-delete',
      section: ProductTypeDetailsSection.attributes,
      request: () => _repository.deleteAttributeLinks(
        current.productTypeId,
        attributeIds.toList(growable: false),
      ),
    );
  }

  Future<void> addOptionSet({
    required int optionSetId,
    bool isRequired = false,
    int sortOrder = 0,
  }) async {
    final current = _loaded;
    if (current == null) return;
    await _mutate(
      'option-set-add',
      section: ProductTypeDetailsSection.optionSets,
      request: () => _repository.createOptionSetLink({
        'product_type_id': current.productTypeId,
        'option_set_id': optionSetId,
        'is_required': isRequired,
        'sort_order': sortOrder,
      }),
      checkPublishedProducts: isRequired,
    );
  }

  Future<void> addOptionSets(List<int> ids) async {
    final current = _loaded;
    if (current == null ||
        ids.isEmpty ||
        current.section(ProductTypeDetailsSection.optionSets).status !=
            ProductTypeSectionStatus.loaded ||
        current
            .section(ProductTypeDetailsSection.optionSets)
            .processingKeys
            .isNotEmpty) {
      return;
    }
    final linked = current.optionSets.map((item) => item.optionSetId).toSet();
    final additions = ids.toSet().where((id) => !linked.contains(id)).toList();
    if (additions.isEmpty) return;
    final nextOrder =
        current.optionSets.fold<int>(
          0,
          (value, item) => item.sortOrder > value ? item.sortOrder : value,
        ) +
        1;
    await _mutate(
      'option-set-add',
      section: ProductTypeDetailsSection.optionSets,
      request: () => _repository.createOptionSetLinks([
        for (var index = 0; index < additions.length; index++)
          {
            'product_type_id': current.productTypeId,
            'option_set_id': additions[index],
            'is_required': false,
            'sort_order': nextOrder + index,
          },
      ]),
    );
  }

  Future<void> updateOptionSet(
    ProductTypeOptionSetLink link, {
    bool? isRequired,
    int? sortOrder,
  }) async {
    final current = _loaded;
    if (current == null) return;
    await _mutate(
      'option-set-${link.optionSetId}',
      section: ProductTypeDetailsSection.optionSets,
      request: () => _repository
          .patchOptionSetLink(current.productTypeId, link.optionSetId, {
            if (isRequired != null) 'is_required': isRequired,
            if (sortOrder != null) 'sort_order': sortOrder,
          }),
      checkPublishedProducts: isRequired == true,
    );
  }

  Future<void> removeOptionSet(ProductTypeOptionSetLink link) async {
    final current = _loaded;
    if (current == null) return;
    await _mutate(
      'option-set-${link.optionSetId}',
      section: ProductTypeDetailsSection.optionSets,
      request: () => _repository.deleteOptionSetLink(
        current.productTypeId,
        link.optionSetId,
      ),
    );
  }

  Future<void> removeOptionSets(Set<int> optionSetIds) async {
    final current = _loaded;
    if (current == null || optionSetIds.isEmpty) return;
    await _mutate(
      'option-set-bulk-delete',
      section: ProductTypeDetailsSection.optionSets,
      request: () => _repository.deleteOptionSetLinks(
        current.productTypeId,
        optionSetIds.toList(growable: false),
      ),
    );
  }

  ProductTypeDetailsLoaded? get _loaded => state is ProductTypeDetailsLoaded
      ? state as ProductTypeDetailsLoaded
      : null;

  Future<void> _mutate(
    String key, {
    required ProductTypeDetailsSection section,
    required Future<Either<Failure, Unit>> Function() request,
    bool checkPublishedProducts = false,
  }) async {
    final current = _loaded;
    if (current == null || current.processing.contains(key)) return;
    final sectionStates = {...current.sections};
    final sectionState = current.section(section);
    sectionStates[section] = sectionState.copyWith(
      processingKeys: {...sectionState.processingKeys, key},
      clearFailure: true,
    );
    emit(
      current.copyWith(
        processing: {...current.processing, key},
        sections: sectionStates,
        clearUpdateFailure: true,
      ),
    );

    if (checkPublishedProducts) {
      final count = await _repository.getPublishedProductCount(
        current.productTypeId,
      );
      final latest = _loaded;
      if (latest == null || isClosed) return;
      count.fold((_) {}, (value) {
        emit(latest.copyWith(publishedProductCount: value));
      });
    }

    final result = await request();
    final latest = _loaded;
    if (latest == null || isClosed) return;
    final nextProcessing = {...latest.processing}..remove(key);
    final nextSections = {...latest.sections};
    final latestSection = latest.section(section);
    final sectionKeys = {...latestSection.processingKeys}..remove(key);
    nextSections[section] = latestSection.copyWith(processingKeys: sectionKeys);
    if (result.isLeft()) {
      result.fold(
        (failure) => emit(
          latest.copyWith(
            processing: nextProcessing,
            sections: nextSections,
            updateFailure: failure,
          ),
        ),
        (_) {},
      );
      await reloadSection(section);
      return;
    }
    emit(latest.copyWith(processing: nextProcessing, sections: nextSections));
    await reloadSection(section);
  }

  Future<void> addCareInstruction({
    required int careInstructionId,
    bool isRequired = false,
    int? sortOrder,
  }) async {
    final current = _loaded;
    if (current == null) return;
    final nextOrder =
        sortOrder ??
        ((current.careInstructions
                .map((item) => item.sortOrder)
                .fold<int>(0, (value, item) => item > value ? item : value)) +
            10);
    await _mutate(
      'care-instruction-$careInstructionId',
      section: ProductTypeDetailsSection.careInstructions,
      request: () => _repository.createCareInstructionLink({
        'product_type_id': current.productTypeId,
        'care_instruction_id': careInstructionId,
        'is_required': isRequired,
        'sort_order': nextOrder,
      }),
      checkPublishedProducts: isRequired,
    );
  }

  Future<void> addCareInstructions(List<int> ids) async {
    final current = _loaded;
    if (current == null ||
        ids.isEmpty ||
        current.section(ProductTypeDetailsSection.careInstructions).status !=
            ProductTypeSectionStatus.loaded ||
        current
            .section(ProductTypeDetailsSection.careInstructions)
            .processingKeys
            .isNotEmpty) {
      return;
    }
    final linked = current.careInstructions
        .map((item) => item.careInstruction.id)
        .toSet();
    final additions = ids.toSet().where((id) => !linked.contains(id)).toList();
    if (additions.isEmpty) return;
    final nextOrder =
        current.careInstructions.fold<int>(
          0,
          (value, item) => item.sortOrder > value ? item.sortOrder : value,
        ) +
        1;
    await _mutate(
      'care-instruction-add',
      section: ProductTypeDetailsSection.careInstructions,
      request: () => _repository.createCareInstructionLinks([
        for (var index = 0; index < additions.length; index++)
          {
            'product_type_id': current.productTypeId,
            'care_instruction_id': additions[index],
            'is_required': false,
            'sort_order': nextOrder + index,
          },
      ]),
    );
  }

  Future<void> updateCareInstruction(
    ProductTypeCareInstructionLink link, {
    bool? isRequired,
    int? sortOrder,
  }) async {
    final current = _loaded;
    if (current == null) return;
    await _mutate(
      'care-instruction-${link.careInstruction.id}',
      section: ProductTypeDetailsSection.careInstructions,
      request: () => _repository.patchCareInstructionLink(
        current.productTypeId,
        link.careInstruction.id,
        {
          if (isRequired != null) 'is_required': isRequired,
          if (sortOrder != null) 'sort_order': sortOrder,
        },
      ),
      checkPublishedProducts: isRequired == true,
    );
  }

  Future<void> removeCareInstruction(
    ProductTypeCareInstructionLink link,
  ) async {
    final current = _loaded;
    if (current == null) return;
    await _mutate(
      'care-instruction-${link.careInstruction.id}',
      section: ProductTypeDetailsSection.careInstructions,
      request: () => _repository.deleteCareInstructionLink(
        current.productTypeId,
        link.careInstruction.id,
      ),
    );
  }

  Future<void> moveAttribute(
    ProductTypeAttributeLink link, {
    required bool moveUp,
  }) async {
    final current = _loaded;
    if (current == null ||
        current.section(ProductTypeDetailsSection.attributes).status !=
            ProductTypeSectionStatus.loaded ||
        current
            .section(ProductTypeDetailsSection.attributes)
            .processingKeys
            .isNotEmpty) {
      return;
    }
    final ordered = [...current.attributes]
      ..sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0 ? order : a.name.compareTo(b.name);
      });
    final index = ordered.indexWhere(
      (item) => item.attributeId == link.attributeId,
    );
    final adjacent = index + (moveUp ? -1 : 1);
    if (index < 0 || adjacent < 0 || adjacent >= ordered.length) return;
    final first = ordered[index];
    final second = ordered[adjacent];
    await _mutate(
      'attribute-order-${first.attributeId}-${second.attributeId}',
      section: ProductTypeDetailsSection.attributes,
      request: () async {
        final normalized = <int>[];
        final originals = {
          for (final item in ordered) item.attributeId: item.sortOrder,
        };
        for (var position = 0; position < ordered.length; position++) {
          final item = ordered[position];
          final target = position + 1;
          if (item.sortOrder == target) continue;
          final result = await _repository.patchAttributeLink(
            current.productTypeId,
            item.attributeId,
            {'sort_order': target},
          );
          if (result.isLeft()) {
            for (final id in normalized.reversed) {
              await _repository.patchAttributeLink(current.productTypeId, id, {
                'sort_order': originals[id],
              });
            }
            return result;
          }
          normalized.add(item.attributeId);
        }
        final firstResult = await _repository.patchAttributeLink(
          current.productTypeId,
          first.attributeId,
          {'sort_order': adjacent + 1},
        );
        if (firstResult.isLeft()) {
          for (final item in ordered.reversed) {
            await _repository.patchAttributeLink(
              current.productTypeId,
              item.attributeId,
              {'sort_order': originals[item.attributeId]},
            );
          }
          return firstResult;
        }
        final secondResult = await _repository.patchAttributeLink(
          current.productTypeId,
          second.attributeId,
          {'sort_order': index + 1},
        );
        if (secondResult.isLeft()) {
          for (final item in ordered.reversed) {
            await _repository.patchAttributeLink(
              current.productTypeId,
              item.attributeId,
              {'sort_order': originals[item.attributeId]},
            );
          }
          return secondResult;
        }
        return const Right(unit);
      },
    );
  }

  Future<void> moveOptionSet(
    ProductTypeOptionSetLink link, {
    required bool moveUp,
  }) async {
    final current = _loaded;
    if (current == null ||
        current.section(ProductTypeDetailsSection.optionSets).status !=
            ProductTypeSectionStatus.loaded ||
        current
            .section(ProductTypeDetailsSection.optionSets)
            .processingKeys
            .isNotEmpty) {
      return;
    }
    final ordered = [...current.optionSets]
      ..sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0 ? order : a.name.compareTo(b.name);
      });
    final index = ordered.indexWhere(
      (item) => item.optionSetId == link.optionSetId,
    );
    final adjacent = index + (moveUp ? -1 : 1);
    if (index < 0 || adjacent < 0 || adjacent >= ordered.length) return;
    final first = ordered[index];
    final second = ordered[adjacent];
    await _mutate(
      'option-set-order-${first.optionSetId}-${second.optionSetId}',
      section: ProductTypeDetailsSection.optionSets,
      request: () async {
        final normalized = <int>[];
        final originals = {
          for (final item in ordered) item.optionSetId: item.sortOrder,
        };
        for (var position = 0; position < ordered.length; position++) {
          final item = ordered[position];
          final target = position + 1;
          if (item.sortOrder == target) continue;
          final result = await _repository.patchOptionSetLink(
            current.productTypeId,
            item.optionSetId,
            {'sort_order': target},
          );
          if (result.isLeft()) {
            for (final id in normalized.reversed) {
              await _repository.patchOptionSetLink(current.productTypeId, id, {
                'sort_order': originals[id],
              });
            }
            return result;
          }
          normalized.add(item.optionSetId);
        }
        final firstResult = await _repository.patchOptionSetLink(
          current.productTypeId,
          first.optionSetId,
          {'sort_order': adjacent + 1},
        );
        if (firstResult.isLeft()) {
          for (final item in ordered.reversed) {
            await _repository.patchOptionSetLink(
              current.productTypeId,
              item.optionSetId,
              {'sort_order': originals[item.optionSetId]},
            );
          }
          return firstResult;
        }
        final secondResult = await _repository.patchOptionSetLink(
          current.productTypeId,
          second.optionSetId,
          {'sort_order': index + 1},
        );
        if (secondResult.isLeft()) {
          for (final item in ordered.reversed) {
            await _repository.patchOptionSetLink(
              current.productTypeId,
              item.optionSetId,
              {'sort_order': originals[item.optionSetId]},
            );
          }
          return secondResult;
        }
        return const Right(unit);
      },
    );
  }

  Future<void> removeCareInstructions(Set<int> careInstructionIds) async {
    final current = _loaded;
    if (current == null ||
        careInstructionIds.isEmpty ||
        current
            .section(ProductTypeDetailsSection.careInstructions)
            .processingKeys
            .isNotEmpty) {
      return;
    }
    await _mutate(
      'care-instruction-bulk-delete',
      section: ProductTypeDetailsSection.careInstructions,
      request: () => _repository.deleteCareInstructionLinks(
        current.productTypeId,
        careInstructionIds.toList(growable: false),
      ),
    );
  }

  Future<void> moveCareInstruction(
    ProductTypeCareInstructionLink link, {
    required bool moveUp,
  }) async {
    final current = _loaded;
    if (current == null) return;
    final ordered = [...current.careInstructions]
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0
            ? byOrder
            : a.careInstruction.id.compareTo(b.careInstruction.id);
      });
    final index = ordered.indexWhere(
      (item) => item.careInstruction.id == link.careInstruction.id,
    );
    final adjacent = index + (moveUp ? -1 : 1);
    if (index < 0 || adjacent < 0 || adjacent >= ordered.length) return;
    final first = ordered[index];
    final second = ordered[adjacent];
    await _mutate(
      'care-order-${first.careInstruction.id}-${second.careInstruction.id}',
      section: ProductTypeDetailsSection.careInstructions,
      request: () async {
        final needsNormalization = ordered.asMap().entries.any(
          (entry) => entry.value.sortOrder != (entry.key + 1) * 10,
        );
        final originalOrders = {
          for (final item in ordered) item.careInstruction.id: item.sortOrder,
        };
        if (needsNormalization) {
          final normalizedIds = <int>[];
          for (var position = 0; position < ordered.length; position++) {
            final item = ordered[position];
            final result = await _repository.patchCareInstructionLink(
              current.productTypeId,
              item.careInstruction.id,
              {'sort_order': (position + 1) * 10},
            );
            if (result.isLeft()) {
              for (final id in normalizedIds.reversed) {
                await _repository.patchCareInstructionLink(
                  current.productTypeId,
                  id,
                  {'sort_order': originalOrders[id]},
                );
              }
              return result;
            }
            normalizedIds.add(item.careInstruction.id);
          }
        }
        final firstOrder = (index + 1) * 10;
        final secondOrder = (adjacent + 1) * 10;
        final firstResult = await _repository.patchCareInstructionLink(
          current.productTypeId,
          first.careInstruction.id,
          {'sort_order': secondOrder},
        );
        if (firstResult.isLeft()) return firstResult;
        final secondResult = await _repository.patchCareInstructionLink(
          current.productTypeId,
          second.careInstruction.id,
          {'sort_order': firstOrder},
        );
        if (secondResult.isLeft()) {
          await _repository.patchCareInstructionLink(
            current.productTypeId,
            first.careInstruction.id,
            {'sort_order': firstOrder},
          );
          return secondResult;
        }
        return const Right(unit);
      },
    );
  }
}
