import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import '../../domain/entities/product_color.dart';
import '../../domain/repositories/product_color_repository.dart';
import '../../domain/services/product_color_validator.dart';
import '../../domain/use_cases/product_color_use_cases.dart';
import '../localization/colors_keys.dart';
import 'product_colors_state.dart';

class ProductColorsCubit extends Cubit<ProductColorsState>
    implements ProductSection, ProductDetailsColorManager {
  ProductColorsCubit({
    required int productId,
    required GetProductColorsUseCase getProductColors,
    required GetActiveReferenceColorsUseCase getReferences,
    required GetColorIdsUsedByVariantsUseCase getUsedColors,
    required ProductPreviewHub previewHub,
  }) : _productId = productId,
       _getProductColors = getProductColors,
       _getReferences = getReferences,
       _getUsedColors = getUsedColors,
       _previewHub = previewHub,
       super(const ProductColorsState()) {
    _previewSubscription = _previewHub.stream.listen(
      _onPreviewSlice,
      onDone: () {
        // The hub is already closing this subscription. Calling close() here
        // would await cancel() on the same onDone callback and deadlock.
        _previewSubscription = null;
        unawaited(close());
      },
    );
  }

  final int _productId;
  final GetProductColorsUseCase _getProductColors;
  final GetActiveReferenceColorsUseCase _getReferences;
  final GetColorIdsUsedByVariantsUseCase _getUsedColors;
  final ProductPreviewHub _previewHub;
  final ProductColorValidator _validator = const ProductColorValidator();
  StreamSubscription<ProductPreviewSlice>? _previewSubscription;
  Future<void>? _closeFuture;
  List<ProductColor> _baseline = const [];
  List<ProductColor>? _submitted;
  Set<int> _previewUsedIds = const {};
  Set<String> _previewUsedTempIds = const {};
  int _nextTempId = 0;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.colors;
  @override
  bool get isDirty => !_sameColors(state.colors, _baseline);
  @override
  int get dirtyChanges => isDirty ? 1 : 0;

  Future<void> load() async {
    emit(
      state.copyWith(
        status: ProductColorsLoadStatus.loading,
        clearFailure: true,
      ),
    );
    final colorsResult = await _getProductColors(_productId);
    final referencesResult = await _getReferences();
    final usedResult = await _getUsedColors(_productId);
    if (isClosed) return;
    final failure =
        colorsResult.fold((value) => value, (_) => null) ??
        referencesResult.fold((value) => value, (_) => null) ??
        usedResult.fold((value) => value, (_) => null);
    if (failure != null) {
      emit(
        state.copyWith(status: ProductColorsLoadStatus.error, failure: failure),
      );
      return;
    }
    final colors = colorsResult.getOrElse(() => const <ProductColor>[]);
    final references = referencesResult.getOrElse(
      () => const <ProductColorReference>[],
    );
    final used = usedResult.getOrElse(() => <int>{});
    _baseline = List.unmodifiable(colors);
    _nextTempId = 0;
    emit(
      state.copyWith(
        status: colors.isEmpty
            ? ProductColorsLoadStatus.empty
            : ProductColorsLoadStatus.content,
        colors: List.unmodifiable(colors),
        references: List.unmodifiable(references),
        usedProductColorIds: Set.unmodifiable(used),
        clearFailure: true,
      ),
    );
    _publish();
  }

  String createTempId() => '$_productId-${++_nextTempId}';
  Future<void> refreshReferences() async {
    final result = await _getReferences();
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(failure: failure)),
      (references) => emit(
        state.copyWith(
          references: List.unmodifiable(references),
          clearFailure: true,
        ),
      ),
    );
  }

  bool isUsed(ProductColor color) {
    final id = color.id;
    if (id != null &&
        (state.usedProductColorIds.contains(id) ||
            state.previewUsedColorIds.contains(id)))
      return true;
    final tempId = color.tempId;
    return tempId != null && state.previewUsedTempIds.contains(tempId);
  }

  void add(ProductColor color) => _emitColors([...state.colors, color]);

  @override
  AppKey? renameColor(String colorKey, String newName, {String? newSwatch}) {
    final normalized = newName.trim();
    if (normalized.isEmpty) return ProductColorsKeys.nameRequired;
    final index = state.colors.indexWhere(
      (color) => _identity(color) == colorKey,
    );
    if (index < 0) return ProductColorsKeys.renameUnavailable;
    final duplicate = state.colors.any(
      (color) =>
          _identity(color) != colorKey &&
          color.name.trim().toLowerCase() == normalized.toLowerCase(),
    );
    if (duplicate) return ProductColorsKeys.nameDuplicate;

    final current = state.colors[index];
    final renamed = ProductColor(
      id: current.id,
      tempId: current.tempId,
      name: normalized,
      sortOrder: current.sortOrder,
      parts: current.parts,
    );
    final next = [...state.colors]..[index] = renamed;
    _emitColors(next);
    // ProductColor has no independent swatch field: its visible swatch is
    // derived from its component reference colors. Do not mutate shared refs.
    return null;
  }

  void update(ProductColor color) => _emitColors([
    for (final current in state.colors)
      if (_identity(current) == _identity(color)) color else current,
  ]);

  bool remove(ProductColor color) {
    if (isUsed(color)) return false;
    _emitColors(
      state.colors
          .where((item) => _identity(item) != _identity(color))
          .toList(),
    );
    return true;
  }

  void _onPreviewSlice(ProductPreviewSlice slice) {
    if (slice is! VariantsPreviewSlice) return;
    final ids = <int>{};
    final tempIds = <String>{};
    for (final variant in slice.values) {
      final id = _asInt(variant['product_color_id']);
      final tempId = variant['product_color_temp_id'];
      if (id != null) ids.add(id);
      if (tempId is String && tempId.isNotEmpty) tempIds.add(tempId);
    }
    _previewUsedIds = Set.unmodifiable(ids);
    _previewUsedTempIds = Set.unmodifiable(tempIds);
    emit(
      state.copyWith(
        previewUsedColorIds: _previewUsedIds,
        previewUsedTempIds: _previewUsedTempIds,
      ),
    );
  }

  int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  void _emitColors(List<ProductColor> colors) {
    emit(
      state.copyWith(
        status: colors.isEmpty
            ? ProductColorsLoadStatus.empty
            : ProductColorsLoadStatus.content,
        colors: List.unmodifiable(colors),
      ),
    );
    _publish();
  }

  void _publish() {
    _previewHub.publish(
      ColorsPreviewSlice([
        for (final color in state.colors)
          {
            'key': color.id == null ? 'temp:${color.tempId}' : 'id:${color.id}',
            'id': color.id,
            'temp_id': color.tempId,
            'name': color.name,
            'is_composite': color.isComposite,
            'parts': [
              for (final part in color.parts)
                {
                  'part_name': part.partName,
                  'components': [
                    for (final component in part.components)
                      {
                        'color_id': component.colorId,
                        'color_name': component.colorName,
                        'code': component.code,
                        'hex': component.hex,
                        'percentage': component.percentage,
                        'is_primary': component.isPrimary,
                      },
                  ],
                },
            ],
          },
      ]),
    );
    _previewHub.publish(StepStatusSlice(3, state.colors.isNotEmpty, 0));
  }

  @override
  List<SectionIssue> validate() {
    final issues = <SectionIssue>[];
    final names = <String>{};
    for (final color in state.colors) {
      if (!names.add(color.name.trim())) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.colors,
            messageKey: ProductColorsKeys.nameDuplicate,
            fieldKey: color.tempId ?? color.id?.toString(),
          ),
        );
      }
      for (final issue in _validator.validate(color)) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.colors,
            messageKey: _messageFor(issue.code),
            fieldKey: color.tempId ?? color.id?.toString(),
          ),
        );
      }
    }
    return List.unmodifiable(issues);
  }

  AppKey _messageFor(ProductColorIssueCode code) => switch (code) {
    ProductColorIssueCode.emptyName => ProductColorsKeys.nameRequired,
    ProductColorIssueCode.emptyParts => ProductColorsKeys.partRequired,
    ProductColorIssueCode.unnamedPart => ProductColorsKeys.partNameRequired,
    ProductColorIssueCode.duplicatePartName =>
      ProductColorsKeys.partNameDuplicate,
    ProductColorIssueCode.emptyComponents =>
      ProductColorsKeys.componentRequired,
    ProductColorIssueCode.missingReferenceColor =>
      ProductColorsKeys.referenceRequired,
    ProductColorIssueCode.invalidPercentage =>
      ProductColorsKeys.percentageInvalid,
    ProductColorIssueCode.percentagesDoNotTotalOneHundred =>
      ProductColorsKeys.percentageTotalInvalid,
    ProductColorIssueCode.duplicateComponent =>
      ProductColorsKeys.componentDuplicate,
    ProductColorIssueCode.inactiveColor => ProductColorsKeys.inactiveColor,
    ProductColorIssueCode.multiplePrimaryComponents =>
      ProductColorsKeys.primaryInvalid,
  };

  @override
  Map<String, Object?> buildPayload() {
    _submitted = List.unmodifiable(state.colors);
    return {
      'colors': [
        for (final color in state.colors)
          {
            if (color.id != null) 'id': color.id,
            if (color.tempId != null) 'temp_id': color.tempId,
            'name': color.name.trim(),
            'sort_order': color.sortOrder,
            'components': [
              for (final part in color.parts)
                for (final component in part.components)
                  {
                    'color_id': component.colorId,
                    'part_name': part.partName,
                    'percentage': component.percentage,
                    'is_primary': component.isPrimary,
                    'sort_order': component.sortOrder,
                  },
            ],
          },
      ],
    };
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    final submittedRows = submittedPayload['colors'];
    final submittedTempIds = <String>{};
    if (submittedRows is List<Object?>) {
      for (final row in submittedRows) {
        if (row is Map<String, Object?> && row['temp_id'] is String) {
          submittedTempIds.add(row['temp_id'] as String);
        }
      }
    }
    final submitted = _submitted ?? _baseline;
    _baseline = List.unmodifiable([
      for (final color in submitted)
        _withSavedId(color, result.colorIdMap, submittedTempIds),
    ]);
    final current = [
      for (final color in state.colors)
        _withSavedId(color, result.colorIdMap, submittedTempIds),
    ];
    emit(state.copyWith(colors: List.unmodifiable(current)));
    _submitted = null;
    _publish();
  }

  ProductColor _withSavedId(
    ProductColor color,
    Map<String, int> idMap,
    Set<String> submittedTempIds,
  ) {
    final tempId = color.tempId;
    final mappedId = tempId == null || !submittedTempIds.contains(tempId)
        ? null
        : idMap[tempId];
    return ProductColor(
      id: color.id ?? mappedId,
      tempId: mappedId == null ? color.tempId : null,
      name: color.name,
      sortOrder: color.sortOrder,
      parts: color.parts,
    );
  }

  @override
  void discard() {
    emit(
      state.copyWith(
        colors: _baseline,
        status: _baseline.isEmpty
            ? ProductColorsLoadStatus.empty
            : ProductColorsLoadStatus.content,
      ),
    );
    _publish();
  }

  String _identity(ProductColor color) =>
      color.id == null ? 'temp:${color.tempId}' : 'id:${color.id}';
  bool _sameColors(List<ProductColor> left, List<ProductColor> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  @override
  Future<void> close() {
    final existing = _closeFuture;
    if (existing != null) return existing;
    final subscription = _previewSubscription;
    _previewSubscription = null;
    // Detach the listener immediately, but do not make Cubit shutdown wait
    // for the stream's cancellation future. Broadcast stream cancellation can
    // remain pending while its controller is completing; awaiting it here
    // prevents the Cubit from ever reaching super.close().
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
    final closing = super.close();
    _closeFuture = closing;
    return closing;
  }
}
