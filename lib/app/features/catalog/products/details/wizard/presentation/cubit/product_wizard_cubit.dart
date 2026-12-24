import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/suggest_product_model_code_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/get_product_brand_slug_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_conflict_failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';

class ProductWizardCubit extends Cubit<ProductWizardState> {
  ProductWizardCubit({
    required CreateProductDraftUseCase createDraft,
    required GetProductBrandSlugUseCase getBrandSlug,
    required ProductSlugGenerator slugGenerator,
    required SuggestProductModelCodeUseCase suggestModelCode,
  }) : _suggestModelCode = suggestModelCode,
       _createDraft = createDraft,
       _getBrandSlug = getBrandSlug,
       _slugGenerator = slugGenerator,
       super(const ProductWizardState());

  final CreateProductDraftUseCase _createDraft;
  final GetProductBrandSlugUseCase _getBrandSlug;
  final ProductSlugGenerator _slugGenerator;
  final SuggestProductModelCodeUseCase _suggestModelCode;

  void updateName(String value) => emit(
    state.copyWith(
      name: value,
      status: ProductWizardStatus.initial,
      clearFailure: true,
    ),
  );
  void updateModelCode(String value) {
    if (state.isBusy || isClosed) return;
    emit(
      state.copyWith(
        modelCode: value,
        modelCodeGenerated: false,
        status: ProductWizardStatus.initial,
        clearFailure: true,
      ),
    );
  }

  Future<void> generateModelCode() async {
    if (state.generatingModelCode || state.isBusy || isClosed) return;
    emit(state.copyWith(generatingModelCode: true, clearFailure: true));
    final result = await _suggestModelCode(state.brandId);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          generatingModelCode: false,
          status: ProductWizardStatus.failure,
          failure: failure,
        ),
      ),
      (code) => emit(
        state.copyWith(
          modelCode: code,
          modelCodeGenerated: true,
          generatingModelCode: false,
          status: ProductWizardStatus.initial,
          clearFailure: true,
        ),
      ),
    );
  }

  void updateDescription(String value) => emit(
    state.copyWith(
      description: value,
      status: ProductWizardStatus.initial,
      clearFailure: true,
    ),
  );
  void updateAuthenticityStatus(String value) => emit(
    state.copyWith(
      authenticityStatus: value,
      status: ProductWizardStatus.initial,
      clearFailure: true,
    ),
  );

  void selectProductType(int? id, String? name) => emit(
    state.copyWith(
      productTypeId: id,
      productTypeName: name,
      clearProductType: id == null,
      status: ProductWizardStatus.initial,
      clearFailure: true,
    ),
  );

  void selectBrand(int? id, String? name) {
    if (state.isBusy || isClosed) return;
    emit(
      state.copyWith(
        brandId: id,
        brandName: name,
        modelCode: state.modelCodeGenerated ? '' : state.modelCode,
        modelCodeGenerated: false,
        clearBrand: id == null,
        status: ProductWizardStatus.initial,
        clearFailure: true,
      ),
    );
  }

  void selectOriginCountry(int? id, String? name) => emit(
    state.copyWith(
      originCountryId: id,
      originCountryName: name,
      clearOriginCountry: id == null,
      status: ProductWizardStatus.initial,
      clearFailure: true,
    ),
  );

  void setCategories(Set<int> ids, Map<int, String> names, int? primaryId) {
    int? resolvedPrimary;
    if (primaryId != null && ids.contains(primaryId)) {
      resolvedPrimary = primaryId;
    } else if (ids.length == 1) {
      resolvedPrimary = ids.first;
    }
    emit(
      state.copyWith(
        categoryIds: ids,
        categoryNames: names,
        primaryCategoryId: resolvedPrimary,
        clearPrimaryCategory: resolvedPrimary == null,
        status: ProductWizardStatus.initial,
        clearFailure: true,
      ),
    );
  }

  void setPrimaryCategory(int? id) {
    if (id != null && !state.categoryIds.contains(id)) return;
    final resolved = id;
    emit(
      state.copyWith(
        primaryCategoryId: resolved,
        clearPrimaryCategory: resolved == null,
        status: ProductWizardStatus.initial,
        clearFailure: true,
      ),
    );
  }

  void setGenders(Set<int> ids) => emit(
    state.copyWith(
      genderIds: ids,
      status: ProductWizardStatus.initial,
      clearFailure: true,
    ),
  );

  bool validateBasics() {
    if (state.isBusy) {
      return false;
    }
    if (!_hasValidBasics) {
      emit(state.copyWith(status: ProductWizardStatus.validationError));
      return false;
    }
    return true;
  }

  bool get _hasValidBasics =>
      state.name.trim().isNotEmpty &&
      state.name.trim().length <= 250 &&
      state.productTypeId != null;

  bool continueToCategories() {
    if (!validateBasics()) return false;
    emit(
      state.copyWith(
        step: 1,
        status: ProductWizardStatus.initial,
        clearFailure: true,
      ),
    );
    return true;
  }

  void backToBasics() {
    if (!state.isBusy) {
      emit(
        state.copyWith(
          step: 0,
          status: ProductWizardStatus.initial,
          clearFailure: true,
        ),
      );
    }
  }

  Future<void> create() async {
    if (state.isBusy || !_hasValidBasics || state.step != 1) {
      return;
    }

    if (state.categoryIds.isNotEmpty && state.primaryCategoryId == null) {
      emit(state.copyWith(status: ProductWizardStatus.validationError));
      return;
    }

    emit(
      state.copyWith(status: ProductWizardStatus.creating, clearFailure: true),
    );
    String? brandSlug;
    final brandId = state.brandId;
    if (brandId != null) {
      final slugResult = await _getBrandSlug(brandId);
      if (isClosed) return;
      final slugFailure = slugResult.fold((failure) => failure, (_) => null);
      if (slugFailure != null) {
        emit(
          state.copyWith(
            status: ProductWizardStatus.failure,
            failure: slugFailure,
          ),
        );
        return;
      }
      brandSlug = slugResult.fold((_) => null, (value) => value);
    }

    final baseHeader = <String, Object?>{
      'name': state.name.trim(),
      'product_type_id': state.productTypeId!,
      if (state.modelCodeGenerated)
        'generate_model_code': true
      else
        'model_code': state.modelCode.trim().isEmpty
            ? null
            : state.modelCode.trim(),
      if (state.brandId != null) 'brand_id': state.brandId,
      if (state.originCountryId != null)
        'origin_country_id': state.originCountryId,
      'authenticity_status': state.authenticityStatus,
      if (state.description.trim().isNotEmpty)
        'description': state.description.trim(),
    };

    for (var attempt = 0; attempt < 3; attempt++) {
      final slug = _slugGenerator.generate(
        brandSlug: brandSlug,
        modelCode: state.modelCodeGenerated ? '' : state.modelCode,
      );
      final header = <String, Object?>{...baseHeader, 'slug': slug};
      final categories = [
        for (final id in state.categoryIds)
          {'category_id': id, 'is_primary': id == state.primaryCategoryId},
      ];
      final result = await _createDraft(
        CreateProductDraftCommand(
          header: header,
          categories: categories,
          genderIds: state.genderIds.toList(growable: false),
        ),
      );
      if (isClosed) return;
      final failure = result.fold((value) => value, (_) => null);
      if (failure == null) {
        final created = result.fold((_) => null, (value) => value);
        if (created == null) return;
        emit(
          state.copyWith(
            status: ProductWizardStatus.success,
            productId: created.productId,
            slug: created.slug,
          ),
        );
        return;
      }
      if (failure is! ProductSlugConflictFailure || attempt == 2) {
        emit(
          state.copyWith(status: ProductWizardStatus.failure, failure: failure),
        );
        return;
      }
    }
  }
}
