import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class ProductHeaderState {
  const ProductHeaderState({
    this.loading = true,
    this.failure,
    this.name = '',
    this.slug = '',
    this.modelCode = '',
    this.description = '',
    this.authenticityStatus = 'unknown',
    this.productTypeId = 0,
    this.productTypeName,
    this.brandId,
    this.brandName,
    this.brandSlug,
    this.originCountryId,
    this.originCountryName,
    this.variantCount = 0,
    this.attributeValueCount = 0,
    this.optionValueCount = 0,
  });

  final bool loading;
  final Failure? failure;
  final String name;
  final String slug;
  final String modelCode;
  final String description;
  final String authenticityStatus;
  final int productTypeId;
  final String? productTypeName;
  final int? brandId;
  final String? brandName;
  final String? brandSlug;
  final int? originCountryId;
  final String? originCountryName;
  final int variantCount;
  final int attributeValueCount;
  final int optionValueCount;

  bool get typeLocked =>
      variantCount > 0 || attributeValueCount > 0 || optionValueCount > 0;

  ProductHeaderState copyWith({
    bool? loading,
    Failure? failure,
    bool clearFailure = false,
    String? name,
    String? slug,
    String? modelCode,
    String? description,
    String? authenticityStatus,
    int? productTypeId,
    String? productTypeName,
    bool clearProductTypeName = false,
    int? brandId,
    bool clearBrand = false,
    String? brandName,
    bool clearBrandName = false,
    String? brandSlug,
    bool clearBrandSlug = false,
    int? originCountryId,
    bool clearOriginCountry = false,
    String? originCountryName,
    bool clearOriginCountryName = false,
    int? variantCount,
    int? attributeValueCount,
    int? optionValueCount,
  }) => ProductHeaderState(
    loading: loading ?? this.loading,
    failure: clearFailure ? null : failure ?? this.failure,
    name: name ?? this.name,
    slug: slug ?? this.slug,
    modelCode: modelCode ?? this.modelCode,
    description: description ?? this.description,
    authenticityStatus: authenticityStatus ?? this.authenticityStatus,
    productTypeId: productTypeId ?? this.productTypeId,
    productTypeName: clearProductTypeName ? null : productTypeName ?? this.productTypeName,
    brandId: clearBrand ? null : brandId ?? this.brandId,
    brandName: clearBrandName ? null : brandName ?? this.brandName,
    brandSlug: clearBrandSlug ? null : brandSlug ?? this.brandSlug,
    originCountryId: clearOriginCountry ? null : originCountryId ?? this.originCountryId,
    originCountryName: clearOriginCountryName ? null : originCountryName ?? this.originCountryName,
    variantCount: variantCount ?? this.variantCount,
    attributeValueCount: attributeValueCount ?? this.attributeValueCount,
    optionValueCount: optionValueCount ?? this.optionValueCount,
  );
}

class ProductHeaderSection extends Cubit<ProductHeaderState>
    implements ProductSection {
  ProductHeaderSection({
    required this.loader,
    required ProductDetailsScope scope,
  }) : super(const ProductHeaderState()) {
    final events = scope.events;
    if (events != null) {
      _eventsSubscription = events.stream.listen((event) {
        if (event is SaveCompleted) unawaited(refreshTypeLock());
      });
    }
    unawaited(_load());
  }

  final BasicSectionsLoader loader;
  StreamSubscription<ProductDetailsEvent>? _eventsSubscription;
  Map<String, Object?>? _baseline;
  VoidCallback? onChanged;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.header;

  @override
  bool get isDirty {
    final baseline = _baseline;
    if (baseline == null) return false;
    final current = _payload();
    return current.entries.any((entry) => baseline[entry.key] != entry.value);
  }

  @override
  int get dirtyChanges {
    final baseline = _baseline;
    if (baseline == null) return 0;
    return _payload().entries
        .where((entry) => baseline[entry.key] != entry.value)
        .length;
  }

  Future<void> _load() async {
    final result = await loader.load();
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(loading: false, failure: failure)),
      (data) {
        _baseline = _payloadFromData(data);
        emit(_stateFromData(data));
        onChanged?.call();
      },
    );
  }

  Future<void> refreshTypeLock() async {
    final result = await loader.reload();
    if (isClosed) return;
    result.fold(
      (_) {},
      (data) {
        emit(
          state.copyWith(
            variantCount: data.variantCount,
            attributeValueCount: data.attributeValueCount,
            optionValueCount: data.optionValueCount,
          ),
        );
        onChanged?.call();
      },
    );
  }

  ProductHeaderState _stateFromData(BasicSectionsData data) =>
      ProductHeaderState(
        loading: false,
        name: data.name,
        slug: data.slug,
        modelCode: data.modelCode,
        description: data.description,
        authenticityStatus: data.authenticityStatus,
        productTypeId: data.productTypeId,
        productTypeName: data.productTypeName,
        brandId: data.brandId,
        brandName: data.brandName,
        brandSlug: data.brandSlug,
        originCountryId: data.originCountryId,
        originCountryName: data.originCountryName,
        variantCount: data.variantCount,
        attributeValueCount: data.attributeValueCount,
        optionValueCount: data.optionValueCount,
      );

  Map<String, Object?> _payloadFromData(BasicSectionsData data) => {
    'name': data.name,
    'slug': data.slug,
    'product_type_id': data.productTypeId,
    'brand_id': data.brandId,
    'origin_country_id': data.originCountryId,
    'authenticity_status': data.authenticityStatus,
    'description': data.description,
    'model_code': data.modelCode,
  };

  Map<String, Object?> _payload() => {
    'name': state.name,
    'slug': state.slug,
    'product_type_id': state.productTypeId,
    'brand_id': state.brandId,
    'origin_country_id': state.originCountryId,
    'authenticity_status': state.authenticityStatus,
    'description': state.description,
    'model_code': state.modelCode,
  };

  void _changed(ProductHeaderState next) {
    emit(next.copyWith(loading: false, clearFailure: true));
    onChanged?.call();
  }

  void updateName(String value) => _changed(state.copyWith(name: value));
  void updateSlug(String value) => _changed(state.copyWith(slug: value));
  void updateModelCode(String value) => _changed(state.copyWith(modelCode: value));
  void updateDescription(String value) => _changed(state.copyWith(description: value));
  void updateAuthenticityStatus(String value) =>
      _changed(state.copyWith(authenticityStatus: value));

  void updateProductType(int id, String? name) {
    if (state.typeLocked) return;
    _changed(
      state.copyWith(
        productTypeId: id,
        productTypeName: name,
        clearProductTypeName: name == null,
      ),
    );
  }

  void updateBrand(int? id, String? name, String? slug) =>
      _changed(
        state.copyWith(
          brandId: id,
          clearBrand: id == null,
          brandName: name,
          clearBrandName: name == null,
          brandSlug: slug,
          clearBrandSlug: slug == null,
        ),
      );

  void updateOriginCountry(int? id, String? name) =>
      _changed(
        state.copyWith(
          originCountryId: id,
          clearOriginCountry: id == null,
          originCountryName: name,
          clearOriginCountryName: name == null,
        ),
      );

  @override
  List<SectionIssue> validate() {
    if (state.name.trim().isEmpty) {
      return [
        SectionIssue(
          sectionKey: ProductSectionKey.header,
          fieldKey: 'name',
          messageKey: ProductBasicKeys.nameRequired,
        ),
      ];
    }
    if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(state.slug)) {
      return [
        SectionIssue(
          sectionKey: ProductSectionKey.header,
          fieldKey: 'slug',
          messageKey: ProductBasicKeys.slugInvalid,
        ),
      ];
    }
    return const [];
  }

  @override
  Map<String, Object?> buildPayload() => {'header': _payload()};

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    final submitted = submittedPayload['header'];
    if (submitted is Map<String, Object?>) {
      _baseline = Map<String, Object?>.from(submitted);
    }
    onChanged?.call();
  }

  @override
  void discard() {
    final baseline = _baseline;
    if (baseline == null) return;
    emit(
      ProductHeaderState(
        loading: false,
        name: baseline['name'] as String? ?? '',
        slug: baseline['slug'] as String? ?? '',
        modelCode: baseline['model_code'] as String? ?? '',
        description: baseline['description'] as String? ?? '',
        authenticityStatus: baseline['authenticity_status'] as String? ?? 'unknown',
        productTypeId: baseline['product_type_id'] as int? ?? state.productTypeId,
        productTypeName: state.productTypeName,
        brandId: baseline['brand_id'] as int?,
        brandName: state.brandName,
        brandSlug: state.brandSlug,
        originCountryId: baseline['origin_country_id'] as int?,
        originCountryName: state.originCountryName,
        variantCount: state.variantCount,
        attributeValueCount: state.attributeValueCount,
        optionValueCount: state.optionValueCount,
      ),
    );
    onChanged?.call();
  }

  @override
  Future<void> close() async {
    await _eventsSubscription?.cancel();
    await super.close();
  }
}
