import 'sales_units/product_details_sales_tabs_mapper.dart';
import 'dart:async';
import 'package:accounting_software/app/core/platform/print/print.dart'
    show PrintTemplateKind;

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';

class ProductDetailsBarcode {
  const ProductDetailsBarcode({
    required this.variantId,
    required this.barcode,
    required this.barcodeType,
    required this.isPrimary,
    required this.isActive,
  });

  final int variantId;
  final String barcode;
  final String barcodeType;
  final bool isPrimary;
  final bool isActive;
}

/// Shared read-only barcode contract for independent product-detail owners.
abstract interface class ProductDetailsBarcodeSource {
  Future<Either<Failure, List<ProductDetailsBarcode>>> loadActiveBarcodes(
    int productId,
  );
}

/// Shared capabilities used by the pricing board without importing sibling owners.
abstract interface class ProductDetailsBarcodeManager
    implements ProductSection {
  bool get isDirty;
  Future<void> load();
  List<ProductDetailsBarcode> get activeBarcodes;
  bool hasActivePrimary(int variantId);
  bool useInternalAsPrimary(int variantId);
}

/// Pricing-owned implementation of the labels task, exposed without a sibling import.
abstract interface class ProductDetailsSalesUnitsLabelsTaskFactory {
  SalesUnitsPanelTask build(ProductDetailsScope scope);
}

/// A bounded entity option exposed to independent product-detail owners.
class ProductDetailsEntityPickerOption {
  const ProductDetailsEntityPickerOption({
    required this.id,
    required this.label,
    this.subtitle,
  });

  final int id;
  final String label;
  final String? subtitle;
}

/// Product-level composition point for the catalog-owned entity picker UI.
abstract interface class ProductDetailsEntityPickerFactory {
  Widget buildSingleSelection({
    required BuildContext context,
    required List<ProductDetailsEntityPickerOption> options,
    required int? selectedId,
    required String label,
    required ValueChanged<int?> onChanged,
  });
}

abstract interface class ProductDetailsColorManager {
  /// Renames a product-owned color. Reference colors are never mutated here.
  AppKey? renameColor(String colorKey, String newName, {String? newSwatch});
}

abstract interface class ProductDetailsVariantActions
    implements ProductSection {
  bool setActiveVariants(Set<int> variantIds, bool active);
}

/// Stable section identifiers shared by every CAT-02 block.
enum ProductSectionKey {
  header('header'),
  categories('categories'),
  genders('genders'),
  sizeGroups('size_groups'),
  sizes('sizes'),
  colors('colors'),
  descriptive('descriptive'),
  attributes('attributes'),
  variants('variants'),
  barcodes('barcodes'),
  productImages('product_images'),
  colorImages('color_images');

  const ProductSectionKey(this.payloadKey);

  final String payloadKey;
}

/// A validation issue retains its owner and field so the shell can navigate to it.
class SectionIssue extends Equatable {
  const SectionIssue({
    required this.sectionKey,
    required this.messageKey,
    this.fieldKey,
  });

  final ProductSectionKey sectionKey;
  final String? fieldKey;
  final AppKey messageKey;

  @override
  List<Object?> get props => [sectionKey, fieldKey, messageKey];
}

/// Contract implemented by each lazily-created CAT-02 editor section.
abstract interface class ProductSection {
  ProductSectionKey get sectionKey;
  bool get isDirty;
  int get dirtyChanges;

  List<SectionIssue> validate();
  Map<String, Object?> buildPayload();
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  });
  void discard();
}

/// Optional read-only snapshot exposed by the attribute section for type-change impact checks.
abstract interface class ProductAttributeTypeImpactSource {
  bool get isReadyForTypeChange;
  int? get productTypeIdForImpact;
  Set<int> get currentAttributeIdsForImpact;
  Set<int> get currentOptionSetIdsForImpact;
}

/// Shared shell contract; the attributes feature owns the implementation.
abstract interface class ProductAttributeTypeChangeCounter {
  Future<int?> count({
    required ProductDetailsScope scope,
    required int currentTypeId,
    required int nextTypeId,
  });
}

/// Registry owns lifecycle bookkeeping, not section state.
class ProductDraftRegistry {
  final Map<ProductSectionKey, ProductSection> _sections = {};
  final Map<ProductSectionKey, VoidCallback> _listeners = {};
  final Map<ProductSectionKey, StreamSubscription<dynamic>> _subscriptions = {};

  /// Called whenever a registered Listenable section changes its draft.
  VoidCallback? onChanged;

  Iterable<ProductSection> get sections => _sections.values;

  Set<ProductSectionKey> get dirtyKeys => {
    for (final entry in _sections.entries)
      if (entry.value.isDirty) entry.key,
  };

  int get dirtyCount => _sections.values.fold<int>(
    0,
    (total, section) => total + (section.isDirty ? section.dirtyChanges : 0),
  );

  void register(ProductSection section) {
    final existing = _sections[section.sectionKey];
    if (existing != null && !identical(existing, section)) {
      throw StateError(
        'A section is already registered: ${section.sectionKey}',
      );
    }
    if (identical(existing, section)) return;
    _sections[section.sectionKey] = section;
    if (section is Listenable) {
      void listener() => onChanged?.call();
      _listeners[section.sectionKey] = listener;
      (section as Listenable).addListener(listener);
    } else if (section is Cubit<dynamic>) {
      _subscriptions[section.sectionKey] = (section as Cubit<dynamic>).stream
          .listen((_) {
            onChanged?.call();
          });
    }
  }

  void unregister(ProductSectionKey key) {
    final section = _sections.remove(key);
    final listener = _listeners.remove(key);
    if (section is Listenable && listener != null) {
      (section as Listenable).removeListener(listener);
    }
    final subscription = _subscriptions.remove(key);
    if (subscription != null) unawaited(subscription.cancel());
  }

  void dispose() {
    for (final entry in _listeners.entries) {
      final section = _sections[entry.key];
      if (section is Listenable)
        (section as Listenable).removeListener(entry.value);
    }
    _listeners.clear();
    for (final subscription in _subscriptions.values) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    _sections.clear();
    onChanged = null;
  }

  ProductSection? section(ProductSectionKey key) => _sections[key];

  ProductDraftSnapshot snapshot() {
    final payload = <String, Object?>{};
    final sectionPayloads = <ProductSectionKey, Map<String, Object?>>{};
    for (final key in ProductSectionKey.values) {
      final section = _sections[key];
      if (section == null || !section.isDirty) {
        continue;
      }

      final sectionPayload = Map<String, Object?>.unmodifiable(
        section.buildPayload(),
      );
      if (!sectionPayload.containsKey(key.payloadKey)) {
        throw StateError(
          'Section payload is missing its primary B-57 key: ${key.payloadKey}',
        );
      }
      for (final entry in sectionPayload.entries) {
        if (payload.containsKey(entry.key)) {
          throw StateError('Duplicate B-57 payload key: ${entry.key}');
        }
        payload[entry.key] = entry.value;
      }
      sectionPayloads[key] = sectionPayload;
    }
    return ProductDraftSnapshot(
      payload: payload,
      sectionPayloads: sectionPayloads,
    );
  }

  Map<String, Object?> collect() => snapshot().payload;

  List<SectionIssue> validateDirty() => [
    for (final section in _sections.values)
      if (section.isDirty) ...section.validate(),
  ];

  void discard() {
    for (final section in _sections.values) {
      section.discard();
    }
  }

  void applySaved(
    ProductDefinitionSaveResult result,
    ProductDraftSnapshot snapshot,
  ) {
    for (final entry in snapshot.sectionPayloads.entries) {
      final section = _sections[entry.key];
      if (section == null) {
        continue;
      }
      if (entry.value.keys.any(result.appliedSections.contains)) {
        section.onSaved(result, submittedPayload: entry.value);
      }
    }
  }
}

class ProductDraftSnapshot {
  ProductDraftSnapshot({
    required Map<String, Object?> payload,
    required Map<ProductSectionKey, Map<String, Object?>> sectionPayloads,
  }) : payload = Map<String, Object?>.unmodifiable(payload),
       sectionPayloads =
           Map<ProductSectionKey, Map<String, Object?>>.unmodifiable(
             sectionPayloads,
           );

  final Map<String, Object?> payload;
  final Map<ProductSectionKey, Map<String, Object?>> sectionPayloads;
}

enum SaveStatus { idle, saving, saved, conflict, error }

class ProductDraftCoordinatorState extends Equatable {
  const ProductDraftCoordinatorState({
    this.status = SaveStatus.idle,
    this.dirtyCount = 0,
    this.issues = const [],
    this.failure,
    this.updatedAt,
  });

  final SaveStatus status;
  final int dirtyCount;
  final List<SectionIssue> issues;
  final Failure? failure;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [status, dirtyCount, issues, failure, updatedAt];
}

/// Executes one atomic B-57 save for the dirty sections only.
class ProductDraftCoordinatorCubit extends Cubit<ProductDraftCoordinatorState> {
  ProductDraftCoordinatorCubit({
    required int productId,
    required SaveProductDefinitionUseCase saveProductDefinition,
    required ProductDraftRegistry registry,
    required ProductDetailsEvents events,
    required Future<void> Function(List<String> paths) cleanupStoragePaths,
  }) : _productId = productId,
       _saveProductDefinition = saveProductDefinition,
       _registry = registry,
       _events = events,
       _cleanupStoragePaths = cleanupStoragePaths,
       super(const ProductDraftCoordinatorState());

  final int _productId;
  final SaveProductDefinitionUseCase _saveProductDefinition;
  final ProductDraftRegistry _registry;
  final ProductDetailsEvents _events;
  final Future<void> Function(List<String> paths) _cleanupStoragePaths;
  DateTime? _baseline;

  void setBaseline(DateTime updatedAt) {
    _baseline = updatedAt;
    _emitStatus(status: SaveStatus.idle);
  }

  void refreshDirtyCount() => _emitStatus(status: state.status);

  Future<void> save() async {
    if (state.status == SaveStatus.saving || _registry.dirtyKeys.isEmpty) {
      return;
    }
    final baseline = _baseline;
    if (baseline == null) {
      emit(
        ProductDraftCoordinatorState(
          status: SaveStatus.error,
          dirtyCount: _registry.dirtyCount,
        ),
      );
      return;
    }

    final issues = _registry.validateDirty();
    if (issues.isNotEmpty) {
      emit(
        ProductDraftCoordinatorState(
          status: SaveStatus.idle,
          dirtyCount: _registry.dirtyCount,
          issues: List.unmodifiable(issues),
          updatedAt: baseline,
        ),
      );
      return;
    }

    late ProductDraftSnapshot snapshot;
    try {
      snapshot = _registry.snapshot();
    } catch (_) {
      emit(
        ProductDraftCoordinatorState(
          status: SaveStatus.error,
          dirtyCount: _registry.dirtyCount,
          failure: const UnexpectedFailure(),
          updatedAt: baseline,
        ),
      );
      return;
    }
    final payload = snapshot.payload;
    if (payload.isEmpty) {
      return;
    }
    emit(
      ProductDraftCoordinatorState(
        status: SaveStatus.saving,
        dirtyCount: _registry.dirtyCount,
        updatedAt: baseline,
      ),
    );

    Either<Failure, ProductDefinitionSaveResult> result;
    try {
      result = await _saveProductDefinition(
        ProductDefinitionSaveCommand(
          productId: _productId,
          expectedUpdatedAt: baseline,
          payload: payload,
        ),
      );
    } on ArgumentError {
      if (isClosed) {
        return;
      }
      emit(
        ProductDraftCoordinatorState(
          status: SaveStatus.error,
          dirtyCount: _registry.dirtyCount,
          failure: const ValidationFailure(),
          updatedAt: baseline,
        ),
      );
      return;
    } catch (_) {
      if (isClosed) {
        return;
      }
      emit(
        ProductDraftCoordinatorState(
          status: SaveStatus.error,
          dirtyCount: _registry.dirtyCount,
          failure: const UnexpectedFailure(),
          updatedAt: baseline,
        ),
      );
      return;
    }
    if (isClosed) {
      return;
    }

    await result.fold<Future<void>>(
      (failure) async {
        final conflict =
            failure.messageKey == ErpErrorKeys.productVersionConflict;
        emit(
          ProductDraftCoordinatorState(
            status: conflict ? SaveStatus.conflict : SaveStatus.error,
            dirtyCount: _registry.dirtyCount,
            failure: failure,
            updatedAt: baseline,
          ),
        );
      },
      (saved) async {
        _registry.applySaved(saved, snapshot);
        _baseline = saved.updatedAt;
        emit(
          ProductDraftCoordinatorState(
            status: SaveStatus.saved,
            dirtyCount: _registry.dirtyCount,
            updatedAt: saved.updatedAt,
          ),
        );
        _events.publish(SaveCompleted(saved));
        if (saved.storageCleanupPaths.isNotEmpty) {
          try {
            await _cleanupStoragePaths(saved.storageCleanupPaths);
          } catch (_) {
            _events.publish(StorageCleanupFailed(saved.storageCleanupPaths));
          }
        }
      },
    );
  }

  void discard() {
    _registry.discard();
    _emitStatus(status: SaveStatus.idle);
  }

  void _emitStatus({required SaveStatus status}) {
    if (isClosed) {
      return;
    }
    emit(
      ProductDraftCoordinatorState(
        status: status,
        dirtyCount: _registry.dirtyCount,
        updatedAt: _baseline,
      ),
    );
  }
}

sealed class ProductDetailsEvent {
  const ProductDetailsEvent();
}

class SaveCompleted extends ProductDetailsEvent {
  const SaveCompleted(this.result);
  final ProductDefinitionSaveResult result;
}

class StatusChanged extends ProductDetailsEvent {
  const StatusChanged(this.status);
  final String status;
}

class VariantsChanged extends ProductDetailsEvent {
  const VariantsChanged();
}

class ImagesChanged extends ProductDetailsEvent {
  const ImagesChanged();
}

class BarcodesChanged extends ProductDetailsEvent {
  const BarcodesChanged();
}

class StorageCleanupFailed extends ProductDetailsEvent {
  const StorageCleanupFailed(this.paths);
  final List<String> paths;
}

/// Typed event stream between independent detail blocks.
class ProductDetailsEvents {
  final StreamController<ProductDetailsEvent> _controller =
      StreamController<ProductDetailsEvent>.broadcast();

  Stream<ProductDetailsEvent> get stream => _controller.stream;

  void publish(ProductDetailsEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  Future<void> close() => _controller.close();
}

sealed class ProductPreviewSlice {
  const ProductPreviewSlice();
}

class IdentityPreviewSlice extends ProductPreviewSlice {
  IdentityPreviewSlice(Map<String, Object?> values)
    : values = Map<String, Object?>.unmodifiable(values);
  final Map<String, Object?> values;
}

class PlacementPreviewSlice extends ProductPreviewSlice {
  const PlacementPreviewSlice({this.categoryName});

  final String? categoryName;
}

class ColorsPreviewSlice extends ProductPreviewSlice {
  ColorsPreviewSlice(List<Map<String, Object?>> values)
    : values = List<Map<String, Object?>>.unmodifiable(
        values.map((value) => Map<String, Object?>.unmodifiable(value)),
      );
  final List<Map<String, Object?>> values;
}

class SizesPreviewSlice extends ProductPreviewSlice {
  SizesPreviewSlice(List<Map<String, Object?>> values)
    : values = List<Map<String, Object?>>.unmodifiable(
        values.map((value) => Map<String, Object?>.unmodifiable(value)),
      );
  final List<Map<String, Object?>> values;
}

class VariantsPreviewSlice extends ProductPreviewSlice {
  VariantsPreviewSlice(List<Map<String, Object?>> values)
    : values = List<Map<String, Object?>>.unmodifiable(
        values.map((value) => Map<String, Object?>.unmodifiable(value)),
      );
  final List<Map<String, Object?>> values;
}

class ImagesPreviewSlice extends ProductPreviewSlice {
  ImagesPreviewSlice(List<Map<String, Object?>> values)
    : values = List<Map<String, Object?>>.unmodifiable(
        values.map((value) => Map<String, Object?>.unmodifiable(value)),
      );
  final List<Map<String, Object?>> values;
}

class BarcodesPreviewSlice extends ProductPreviewSlice {
  BarcodesPreviewSlice(List<Map<String, Object?>> values)
    : values = List<Map<String, Object?>>.unmodifiable(
        values.map((value) => Map<String, Object?>.unmodifiable(value)),
      );
  final List<Map<String, Object?>> values;
}

class StepStatusSlice extends ProductPreviewSlice {
  const StepStatusSlice(
    this.step,
    this.isComplete,
    this.missingCount, {
    this.source,
  });
  final int step;
  final bool isComplete;
  final int missingCount;

  /// Stable producer identity for aggregation (for example p9, p10, or p11).
  /// Null preserves compatibility with existing publishers until they migrate.
  final String? source;
}

class ReviewPreviewSlice extends ProductPreviewSlice {
  ReviewPreviewSlice(Map<String, Object?> values)
    : values = Map<String, Object?>.unmodifiable(values);
  final Map<String, Object?> values;
}

/// Broadcasts immutable preview slices without coupling blocks to one another.
class ProductPreviewHub {
  final StreamController<ProductPreviewSlice> _controller =
      StreamController<ProductPreviewSlice>.broadcast();

  Stream<ProductPreviewSlice> get stream => _controller.stream;

  void publish(ProductPreviewSlice slice) {
    if (!_controller.isClosed) {
      _controller.add(slice);
    }
  }

  Future<void> close() => _controller.close();
}

/// Shared runtime scope. Sections are constructed only when first requested.
class ProductDetailsScope {
  ProductDetailsScope({
    required this.productId,
    required this.readOnly,
    required this.canManage,
    required this.registry,
    this.previewHub,
    this.events,
    this.salesUnitsViewController,
  }) {
    _previewSubscription = previewHub?.stream.listen((_) {
      if (!_disposed) previewRevision.value++;
    });
  }

  factory ProductDetailsScope.fromAccess({
    required int? productId,
    required AccessCubit accessCubit,
    required ProductDraftRegistry registry,
    ProductPreviewHub? previewHub,
    ProductDetailsEvents? events,
    SalesUnitsViewController? salesUnitsViewController,
  }) {
    final canManage = accessCubit.can(const Permission('catalog.manage'));
    return ProductDetailsScope(
      productId: productId,
      readOnly: !canManage,
      canManage: canManage,
      registry: registry,
      previewHub: previewHub,
      events: events,
      salesUnitsViewController: salesUnitsViewController,
    );
  }

  final int? productId;
  final bool readOnly;
  final bool canManage;
  final ProductDraftRegistry registry;
  final ProductPreviewHub? previewHub;
  final ProductDetailsEvents? events;
  final SalesUnitsViewController? salesUnitsViewController;

  /// Read-only replay access for lazily opened sections.
  T? Function<T extends ProductPreviewSlice>()? latestPreview;

  ProductDetailsBarcodeManager? Function()? createBarcodeManager;

  ProductDetailsBarcodeManager? get barcodeManager {
    final existing = _sections[ProductSectionKey.barcodes];
    if (existing is ProductDetailsBarcodeManager) return existing;
    final manager = createBarcodeManager?.call();
    if (manager == null) return null;
    return ensure(ProductSectionKey.barcodes, () => manager)
        as ProductDetailsBarcodeManager;
  }

  T? latestPreviewSlice<T extends ProductPreviewSlice>() =>
      latestPreview?.call<T>();

  // A new explicit action must also reset a previously visited, kept-alive tab.
  int printRequestRevision = 0;
  PrintTemplateKind? requestedPrintKind;
  int? requestedPrintList;
  void openPrint(
    Iterable<int> ids, {
    bool priceCards = false,
    int? priceListId,
  }) {
    final selection = {
      for (final id in ids)
        if (id > 0) 'id:$id',
    };
    if (selection.isEmpty) return;
    printRequestRevision++;
    requestedPrintKind = priceCards
        ? PrintTemplateKind.priceTag
        : PrintTemplateKind.label;
    requestedPrintList = priceCards ? priceListId : null;
    desktopSidePanel.value = null;
    salesUnitsViewController?.setSelectedRowKeys(selection);
    navigateTo(
      ProductDetailsSalesTabsMapper.locationForTab(SalesUnitsTab.print),
    );
  }

  ValueChanged<ProductDetailsLocation>? onNavigate;
  Future<void> Function()? onSave;
  VoidCallback? onDraftChanged;
  Future<int?> Function(int currentTypeId, int nextTypeId)?
  countAttributeValuesToDelete;
  final Map<String, GlobalKey> navigationTargets = {};
  final Map<ProductSectionKey, ProductSection> _sections = {};
  final List<void Function()> _disposers = [];
  bool _disposed = false;

  bool get isDisposed => _disposed;

  /// Registers page-runtime resources (subscriptions/listeners) for disposal.
  void registerDisposer(void Function() disposer) {
    if (_disposed) {
      disposer();
      return;
    }
    _disposers.add(disposer);
  }

  void registerSubscription(StreamSubscription<dynamic> subscription) {
    registerDisposer(() => unawaited(subscription.cancel()));
  }

  final ValueNotifier<WidgetBuilder?> desktopSidePanel =
      ValueNotifier<WidgetBuilder?>(null);
  final ValueNotifier<SalesUnitsSidePanelMode?> desktopSidePanelMode =
      ValueNotifier<SalesUnitsSidePanelMode?>(null);
  SalesUnitsTableController? _salesUnitsTableController;

  /// The product preview is closed until the user asks for it.
  final ValueNotifier<bool> salesUnitsPreviewOpen = ValueNotifier(false);

  /// Desktop rail fold state, kept while moving between stages.
  final ValueNotifier<bool> previewCollapsed = ValueNotifier(false);

  final Map<SalesUnitsTab, void Function(SalesUnitsAction? action)>
  salesUnitsPanelOpeners = {};
  final salesUnitsAvailableActions = <SalesUnitsTab, Set<SalesUnitsAction>>{};
  VoidCallback? openSalesUnitsAdd;
  final salesUnitsScanBuilder = ValueNotifier<WidgetBuilder?>(null);
  final Map<SalesUnitsTab, VoidCallback> salesUnitsAlertsOpeners = {};
  final ValueNotifier<int> salesUnitsPanelOpenersRevision = ValueNotifier(0);
  final ValueNotifier<int> previewRevision = ValueNotifier(0);
  StreamSubscription<ProductPreviewSlice>? _previewSubscription;

  /// One scroll/selection controller shared by every sales-units tab.
  SalesUnitsTableController? get salesUnitsTableController {
    final viewController = salesUnitsViewController;
    if (viewController == null) return null;
    return _salesUnitsTableController ??= SalesUnitsTableController(
      viewController: viewController,
    );
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final disposer in _disposers.reversed) {
      disposer();
    }
    _disposers.clear();
    salesUnitsPanelOpeners.clear();
    salesUnitsAvailableActions.clear();
    salesUnitsAlertsOpeners.clear();
    salesUnitsPanelOpenersRevision.dispose();
    salesUnitsScanBuilder.dispose();
    unawaited(_previewSubscription?.cancel() ?? Future<void>.value());
    previewRevision.dispose();
    _salesUnitsTableController?.dispose();
    desktopSidePanel.dispose();
    desktopSidePanelMode.dispose();
    salesUnitsPreviewOpen.dispose();
    previewCollapsed.dispose();
    salesUnitsViewController?.dispose();
  }

  GlobalKey navigationTargetKey(String target) =>
      navigationTargets.putIfAbsent(target, GlobalKey.new);

  void navigateTo(ProductDetailsLocation location) =>
      onNavigate?.call(location);

  ProductSection ensure(
    ProductSectionKey key,
    ProductSection Function() factory,
  ) {
    if (_disposed) throw StateError('Product details scope is disposed');
    final existing = _sections[key];
    if (existing != null) {
      return existing;
    }
    final section = factory();
    if (section.sectionKey != key) {
      throw StateError('Section factory returned a different section key');
    }
    _sections[key] = section;
    registry.register(section);
    return section;
  }

  Iterable<ProductSection> get loadedSections => _sections.values;

  ProductSection? section(ProductSectionKey key) => _sections[key];
}

enum ProductDetailsTab {
  basic,
  classification,
  colors,
  sizes,
  variants,
  details,
  pricing,
  review,
}

enum ProductDetailsSection { barcodes, images, descriptive, attributes }

class ProductDetailsLocation extends Equatable {
  const ProductDetailsLocation({
    this.tab = ProductDetailsTab.basic,
    this.section,
    this.anchor,
    this.subTab,
  }) : assert(section == null || tab == ProductDetailsTab.details);

  final ProductDetailsTab tab;
  final ProductDetailsSection? section;
  final String? anchor;
  final String? subTab;

  factory ProductDetailsLocation.fromUri(Uri uri) {
    final rawTab = uri.queryParameters['tab'];
    final rawSection = uri.queryParameters['section'];
    final tab = ProductDetailsTab.values.firstWhere(
      (value) => value.name == rawTab,
      orElse: () => ProductDetailsTab.basic,
    );
    ProductDetailsSection? section;
    for (final value in ProductDetailsSection.values) {
      if (value.name == rawSection) {
        section = value;
        break;
      }
    }
    final resolvedTab = section == null ? tab : ProductDetailsTab.details;
    return ProductDetailsLocation(
      tab: resolvedTab,
      section: section,
      anchor: uri.queryParameters['anchor'],
      subTab: uri.queryParameters['subTab'],
    );
  }

  ProductDetailsLocation copyWith({
    ProductDetailsTab? tab,
    ProductDetailsSection? section,
    String? anchor,
    String? subTab,
    bool clearSection = false,
    bool clearAnchor = false,
    bool clearSubTab = false,
  }) {
    final nextSection = clearSection ? null : section ?? this.section;
    return ProductDetailsLocation(
      tab: nextSection == null ? tab ?? this.tab : ProductDetailsTab.details,
      section: nextSection,
      anchor: clearAnchor ? null : anchor ?? this.anchor,
      subTab: clearSubTab ? null : subTab ?? this.subTab,
    );
  }

  Map<String, String> toQuery() => {
    if (tab != ProductDetailsTab.basic) 'tab': tab.name,
    if (section != null) 'section': section!.name,
    if (anchor != null && anchor!.isNotEmpty) 'anchor': anchor!,
    if (subTab != null && subTab!.isNotEmpty) 'subTab': subTab!,
  };

  @override
  List<Object?> get props => [tab, section, anchor, subTab];
}

enum ProductStage { identity, configuration, salesUnits, visualContent, review }

enum ProductStageGroup { identity, classification, description, attributes }

enum ProductBlockSaveMode { definition }

typedef ProductBlockBuilder =
    Widget Function(BuildContext context, ProductDetailsScope scope);

class ProductBlockSpec {
  const ProductBlockSpec({
    required this.id,
    required this.tab,
    required this.section,
    this.subTab,
    required this.order,
    required this.builder,
    required this.titleKey,
    required this.descriptionKey,
    required this.anchorId,
    required this.stage,
    this.stageGroup,
    this.badgeKey,
    this.sectionKeys = const {},
    this.collapsibleByDefault = false,
    this.headerAction,
    this.saveMode = ProductBlockSaveMode.definition,
  });

  final String id;
  final ProductDetailsTab tab;
  final ProductDetailsSection? section;
  final String? subTab;
  final int order;
  final ProductBlockBuilder builder;
  final AppKey titleKey;
  final AppKey descriptionKey;
  final AppKey? badgeKey;
  final Set<ProductSectionKey> sectionKeys;
  final bool collapsibleByDefault;

  /// View controls shown beside the block title.
  final ProductBlockBuilder? headerAction;
  final String anchorId;
  final ProductStage stage;
  final ProductStageGroup? stageGroup;
  final ProductBlockSaveMode saveMode;
}

/// Owns the complete, stable block inventory used by the shell.
class ProductBlockRegistry {
  final Map<String, ProductBlockSpec> _blocks = {};

  Iterable<ProductBlockSpec> get all => _blocks.values;

  void register(ProductBlockSpec spec) {
    if (_blocks.containsKey(spec.id)) {
      throw StateError('A product block is already registered: ${spec.id}');
    }
    _blocks[spec.id] = spec;
  }

  List<ProductBlockSpec> forLocation(ProductDetailsLocation location) =>
      _blocks.values
          .where(
            (block) =>
                block.tab == location.tab &&
                block.subTab == location.subTab &&
                (location.section == null || block.section == location.section),
          )
          .toList()
        ..sort((left, right) => left.order.compareTo(right.order));
}
