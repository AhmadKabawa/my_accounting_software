import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/suggest_product_model_code_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class ProductHeaderSection extends Cubit<ProductHeaderState>
    implements ProductSection {
  ProductHeaderSection({
    required this.loader,
    required ProductDetailsScope scope,
    SuggestProductModelCodeUseCase? suggestModelCode,
    FlashMessages? flashMessages,
  }) : _suggestModelCode = suggestModelCode,
       _flashMessages = flashMessages,
       super(const ProductHeaderState()) {
    final events = scope.events;
    if (events != null) {
      _eventsSubscription = events.stream.listen((event) {
        if (event is SaveCompleted) unawaited(refreshTypeLock());
      });
    }
    unawaited(_load());
  }

  final BasicSectionsLoader loader;
  final SuggestProductModelCodeUseCase? _suggestModelCode;
  final FlashMessages? _flashMessages;
  String? _submittedModelCode;
  bool _submittedModelCodeGenerated = false;
  StreamSubscription<ProductDetailsEvent>? _eventsSubscription;
  Map<String, Object?>? _baseline;
  Map<String, String?>? _baselineDisplay;
  Map<String, String?>? _submittedDisplay;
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
        _baseline = ProductHeaderMapper.payloadFromData(data);
        _baselineDisplay = ProductHeaderMapper.displayFromData(data);
        emit(ProductHeaderMapper.fromData(data));
        onChanged?.call();
      },
    );
  }

  Future<void> reload() async {
    emit(state.copyWith(loading: true));
    final result = await loader.reload();
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(loading: false, failure: failure)),
      (data) {
        _baseline = ProductHeaderMapper.payloadFromData(data);
        _baselineDisplay = ProductHeaderMapper.displayFromData(data);
        emit(ProductHeaderMapper.fromData(data));
        onChanged?.call();
      },
    );
  }

  Future<void> refreshTypeLock() async {
    final result = await loader.reload();
    if (isClosed) return;
    result.fold((_) {}, (data) {
      emit(
        state.copyWith(
          variantCount: data.variantCount,
          attributeValueCount: data.attributeValueCount,
          optionValueCount: data.optionValueCount,
        ),
      );
      onChanged?.call();
    });
  }

  Map<String, String?> _display() => {
    'productTypeName': state.productTypeName,
    'brandName': state.brandName,
    'brandSlug': state.brandSlug,
    'originCountryName': state.originCountryName,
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
  void updateModelCode(String value) => _changed(
    state.copyWith(
      modelCode: value,
      modelCodeGenerated: false,
      generatingModelCode: false,
      clearModelCodeFailure: true,
    ),
  );

  Future<void> generateModelCode() async {
    if (state.generatingModelCode || isClosed) return;
    final useCase = _suggestModelCode;
    if (useCase == null) {
      const failure = UnexpectedFailure(messageKey: ErrorKeys.unexpected);
      emit(state.copyWith(modelCodeFailure: failure));
      _flashMessages?.post(failure.messageKey, MessageType.error);
      return;
    }
    final requestedBrandId = state.brandId;
    emit(
      state.copyWith(generatingModelCode: true, clearModelCodeFailure: true),
    );
    final result = await useCase(requestedBrandId);
    if (isClosed) return;
    result.fold(
      (failure) {
        if (!state.generatingModelCode || state.brandId != requestedBrandId)
          return;
        emit(
          state.copyWith(generatingModelCode: false, modelCodeFailure: failure),
        );
        _flashMessages?.post(failure.messageKey, MessageType.error);
      },
      (code) {
        if (!state.generatingModelCode || state.brandId != requestedBrandId)
          return;
        _changed(
          state.copyWith(
            modelCode: code,
            modelCodeGenerated: true,
            generatingModelCode: false,
            clearModelCodeFailure: true,
          ),
        );
      },
    );
  }

  void updateDescription(String value) =>
      _changed(state.copyWith(description: value));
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

  void updateBrand(int? id, String? name, String? slug) => _changed(
    state.copyWith(
      modelCode: state.modelCodeGenerated ? '' : state.modelCode,
      modelCodeGenerated: false,
      generatingModelCode: false,
      clearModelCodeFailure: true,
      brandId: id,
      clearBrand: id == null,
      brandName: name,
      clearBrandName: name == null,
      brandSlug: slug,
      clearBrandSlug: slug == null,
    ),
  );

  void updateOriginCountry(int? id, String? name) => _changed(
    state.copyWith(
      originCountryId: id,
      clearOriginCountry: id == null,
      originCountryName: name,
      clearOriginCountryName: name == null,
    ),
  );

  @override
  List<SectionIssue> validate() => ProductHeaderMapper.validate(state);

  @override
  Map<String, Object?> buildPayload() {
    _submittedDisplay = _display();
    _submittedModelCode = state.modelCode;
    _submittedModelCodeGenerated = state.modelCodeGenerated;
    final header = _payload();
    if (state.modelCodeGenerated) {
      header['model_code'] = null;
      header['generate_model_code'] = true;
    } else {
      header['model_code'] = state.modelCode.trim().isEmpty
          ? null
          : state.modelCode.trim();
    }
    return {'header': header};
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    final submitted = submittedPayload['header'];
    if (submitted is Map<String, Object?>) {
      final baseline = Map<String, Object?>.from(submitted)
        ..remove('generate_model_code');
      if (baseline.containsKey('model_code')) {
        baseline['model_code'] = result.modelCode ?? baseline['model_code'];
      }
      _baseline = baseline;
      _baselineDisplay = _submittedDisplay ?? _baselineDisplay;
      if (_submittedModelCodeGenerated &&
          state.modelCode == _submittedModelCode &&
          result.modelCode != null) {
        emit(
          state.copyWith(
            modelCode: result.modelCode,
            modelCodeGenerated: false,
            clearModelCodeFailure: true,
          ),
        );
      }
    }
    _submittedDisplay = null;
    _submittedModelCode = null;
    _submittedModelCodeGenerated = false;
    onChanged?.call();
  }

  @override
  void discard() {
    final baseline = _baseline;
    if (baseline == null) return;
    final display = _baselineDisplay ?? const <String, String?>{};
    _submittedDisplay = null;
    _submittedModelCode = null;
    _submittedModelCodeGenerated = false;
    emit(
      ProductHeaderMapper.restoreState(state, baseline, display).copyWith(
        modelCodeGenerated: false,
        generatingModelCode: false,
        clearModelCodeFailure: true,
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
