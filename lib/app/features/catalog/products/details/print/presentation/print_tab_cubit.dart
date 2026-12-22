import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'dart:async';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/product_print_fields.dart';
import '../domain/product_print_loader.dart';
import '../domain/product_print_selection.dart';
import '../domain/product_print_data.dart';

typedef K = PrintTemplateKeys;

final class PrintTabState extends Equatable {
  const PrintTabState({
    required this.selection,
    this.fields = const {},
    this.templates,
    this.template,
    this.data,
    this.document,
    this.preview,
    this.message,
    this.copies = const {},
    this.busy = false,
    this.sending = false,
    this.outcome,
  });
  final Set<String> fields;
  final ProductPrintSelection selection;
  final PrintTemplateCollection? templates;
  final StoredPrintTemplate? template;
  final ProductPrintLoadResult? data;
  final ComposedDocument? document;
  final RenderedPrintDocument? preview;
  final Map<int, int> copies;
  final AppKey? message;
  final bool busy, sending;
  final PrintDocumentOutcome? outcome;
  @override
  List<Object?> get props => [
    fields,
    selection,
    templates,
    template,
    data,
    document,
    preview,
    copies,
    message,
    busy,
    sending,
    outcome,
  ];
  int? sourceId(int index) {
    final rows = data?.records;
    return rows == null || index < 0 || index >= rows.length
        ? null
        : rows[index].variantId;
  }

  AppKey? readiness(int id) {
    final result = data;
    if (result == null) return null;
    if (result.inactiveVariantIds.contains(id)) return K.inactive;
    if (result.missingVariantIds.contains(id)) return K.missing;
    final index = result.records.indexWhere((r) => r.variantId == id);
    if (index < 0) return null;
    for (final issue in document?.issues ?? const <PrintCompositionIssue>[]) {
      if (issue.recordIndex != index && issue.recordIndex != -1) continue;
      return switch (issue.reason) {
        PrintCompositionIssueReason.missingBarcode ||
        PrintCompositionIssueReason.invalidBarcode => K.noBarcode,
        PrintCompositionIssueReason.missingPrice =>
          switch (result.priceStatusByVariant[id]) {
            'rate_missing' => K.rate,
            'unavailable' => K.unavailable,
            _ => K.noPrice,
          },
        PrintCompositionIssueReason.invalidCopies ||
        PrintCompositionIssueReason.tooManyRecords => K.limit,
        _ => K.missing,
      };
    }
    return K.ready;
  }

  List<int> get readyVariantIds => [
    for (final record in data?.records ?? const <ProductPrintLoadedRecord>[])
      if (readiness(record.variantId) == K.ready) record.variantId,
  ];

  bool get canPrintReady => !busy && !sending && readyVariantIds.isNotEmpty;

  bool get canPrint =>
      !busy &&
      !sending &&
      preview != null &&
      !preview!.hasBlockingIssues &&
      preview!.pages.isNotEmpty &&
      data?.inactiveVariantIds.isEmpty == true &&
      data?.missingVariantIds.isEmpty == true;
}

final class PrintTabCubit extends Cubit<PrintTabState> {
  PrintTabCubit(this.loader, this.repository, this.service)
    : super(PrintTabState(selection: ProductPrintSelection()));
  final ProductPrintLoader loader;
  final PrintTemplateRepository repository;
  final PrintDocumentService service;
  PrintTemplateCollection? _templates;
  StoredPrintTemplate? _template;
  Set<String> _fields = const {};
  void changeFields(Set<String> fields) {
    if (_sending) return;
    _fields = Set.unmodifiable(fields);
    unawaited(refresh());
  }

  PrintTemplate _forJob(PrintTemplate item) => ProductPrintFields.forJob(
    item,
    _fields,
    prices: _selection.priceListIds.isNotEmpty,
    multiplePrices:
        _selection.priceListIds.length > 1 || _selection.currencyIds.length > 1,
  );
  List<int> _ids = const [];
  Map<int, int> _copies = const {};
  ProductPrintSelection _selection = ProductPrintSelection();
  ({int id, int currencyId})? _defaultPriceList;

  void setDefaultPriceList(({int id, int currencyId})? value) {
    final changed = _defaultPriceList != value;
    _defaultPriceList = value;
    if (changed && _applyDefaultPriceList()) unawaited(refresh());
  }

  bool _applyDefaultPriceList() {
    final list = _defaultPriceList;
    if (list == null ||
        !loader.canReadPrices ||
        _selection.priceListIds.isNotEmpty ||
        !_fields.any(
          (id) => ProductPrintFields.registry[id]?.group == 'price',
        )) {
      return false;
    }
    _selection = ProductPrintSelection(
      priceListIds: [list.id],
      currencyIds: [list.currencyId],
      colorMode: _selection.colorMode,
      materialMode: _selection.materialMode,
      sizeMode: _selection.sizeMode,
    );
    return true;
  }

  final _cache = <String, ProductPrintData>{};
  Timer? _timer;
  int _revision = 0;
  bool _sending = false;
  bool _refreshPending = false;
  bool _invalidatePending = false;
  void _finish({AppKey? message}) {
    _sending = false;
    if (_refreshPending) {
      _refreshPending = false;
      final invalidate = _invalidatePending;
      _invalidatePending = false;
      unawaited(refresh(invalidate: invalidate));
    } else {
      _publish(message: message);
    }
  }

  PrintDocumentOutcome? _outcome;
  ProductPrintLoadResult? _data;
  ComposedDocument? _document;
  RenderedPrintDocument? _preview;
  void _publish({AppKey? message, bool busy = false}) {
    if (isClosed) return;
    emit(
      PrintTabState(
        fields: _fields,
        selection: _selection,
        templates: _templates,
        template: _template,
        data: _data,
        document: _document,
        preview: _preview,
        copies: _copies,
        busy: busy,
        sending: _sending,
        outcome: _outcome,
        message: message,
      ),
    );
  }

  Future<void> start(PrintTemplateKind kind) async {
    _publish(busy: true);
    try {
      _templates = await repository.getAllStored();
      if (isClosed) return;
      _template = _templates?.defaultFor(kind);
      if (_template case final item?) {
        _fields = ProductPrintFields.selectedFields(item.template);
        _applyDefaultPriceList();
      }
      await refresh();
    } catch (_) {
      _publish(message: K.failed);
    }
  }

  void selectTemplate(StoredPrintTemplate item) {
    if (_sending) return;
    _template = item;
    _fields = ProductPrintFields.selectedFields(item.template);
    _applyDefaultPriceList();
    unawaited(refresh());
  }

  void setCopies(Iterable<int> ids, int count) {
    if (_sending || count < 1 || count > LabelLimits.maxCopies) return;
    _copies = Map.unmodifiable({..._copies, for (final id in ids) id: count});
    unawaited(refresh());
  }

  Future<void> refresh({
    List<int>? ids,
    ProductPrintSelection? selection,
    bool invalidate = false,
  }) async {
    if (isClosed) return;
    if (ids != null) _ids = List.unmodifiable(ids);
    if (_sending) {
      _refreshPending = true;
      _invalidatePending = _invalidatePending || invalidate;
      return;
    }
    if (selection != null) _selection = selection;
    if (invalidate ||
        (!loader.canReadPrices && _selection.priceListIds.isNotEmpty)) {
      _cache.clear();
      _selection = _selection.withoutPrices();
    }
    _timer?.cancel();
    final revision = ++_revision;
    _data = null;
    _preview = null;
    _document = null;
    _outcome = null;
    final template = _template?.template;
    if (template == null || _ids.isEmpty) {
      _publish();
      return;
    }
    if (_ids.length > LabelLimits.maxTotal) {
      _publish(message: K.limit);
      return;
    }
    _publish(busy: true);
    final key = [
      _ids,
      loader.branchId,
      _selection.priceListIds,
      _selection.currencyIds,
    ].join('|');
    try {
      var data = _cache[key];
      if (data == null) {
        final result = await loader.loadData(_ids, _selection);
        if (isClosed || revision != _revision) return;
        data = result.fold((failure) {
          _publish(message: failure.messageKey);
          return null;
        }, (value) => value);
        if (data == null) return;
        if (_cache.length >= 4) _cache.remove(_cache.keys.first);
        _cache[key] = data;
      }
      final loaded = loader.build(data, _selection);
      _data = loaded;
      if (loaded.records.isEmpty) {
        _publish(message: K.blocked);
        return;
      }
      final job = _forJob(template);
      if (job.elements.isEmpty ||
          job.elements.length > PrintTemplateLimits.maxElements) {
        _publish(message: K.invalid);
        return;
      }
      final document = PrintComposer.compose(
        template: job,
        records: [
          for (final row in loaded.records)
            PrintRecord(row.record.values, copies: _copies[row.variantId] ?? 1),
        ],
        registry: ProductPrintFields.registry,
      );
      _document = document;
      _publish(busy: true);
      _timer = Timer(const Duration(milliseconds: 300), () async {
        try {
          final preview = await service.preview(document, includeRaster: false);
          if (revision != _revision || isClosed) return;
          _preview = preview;
          _publish();
        } catch (_) {
          if (revision == _revision) _publish(message: K.failed);
        }
      });
    } catch (_) {
      if (revision == _revision) _publish(message: K.failed);
    }
  }

  Future<void> send({int startPage = 0}) async {
    final document = _document;
    if (document == null || !state.canPrint) return;
    if (!loader.canReadPrices && _selection.priceListIds.isNotEmpty) {
      await refresh(invalidate: true);
      return;
    }
    _sending = true;
    _publish();
    try {
      _outcome = await service.print(document, startPage: startPage);
    } finally {
      _finish();
    }
  }

  Future<void> sendReadyOnly() async {
    if (!state.canPrintReady || _sending) return;
    final loaded = _data;
    final template = _template?.template;
    if (loaded == null || template == null) return;
    final readyIds = state.readyVariantIds.toSet();
    final document = PrintComposer.compose(
      template: _forJob(template),
      records: [
        for (final row in loaded.records)
          if (readyIds.contains(row.variantId))
            PrintRecord(row.record.values, copies: _copies[row.variantId] ?? 1),
      ],
      registry: ProductPrintFields.registry,
    );
    if (document.issues.isNotEmpty || document.records.isEmpty) {
      _publish(message: K.blocked);
      return;
    }
    _sending = true;
    _publish();
    AppKey? message;
    try {
      _outcome = await service.print(document);
    } catch (_) {
      message = K.failed;
    } finally {
      _finish(message: message);
    }
  }

  Future<void> save(
    StoredPrintTemplate item,
    String name, {
    required bool duplicate,
  }) async {
    if (_sending) return;
    if (!duplicate &&
        (name.isEmpty ||
            name.length > PrintTemplateLimits.maxNameLength ||
            _forJob(item.template).elements.isEmpty)) {
      _publish(message: K.invalid);
      return;
    }
    _sending = true;
    _publish();
    AppKey message = K.failed;
    try {
      final id = 'custom.${DateTime.now().microsecondsSinceEpoch}';
      final result = duplicate
          ? await repository.saveBuiltInCopy(
              builtInId: item.template.id,
              newId: id,
            )
          : await repository.save(
              template: _forJob(item.template).copyWith(id: id, name: name),
              isDefault: false,
              isActive: true,
            );
      message = switch (result) {
        PrintTemplateSaved() => K.saved,
        PrintTemplateConflict() => K.reload,
        PrintTemplateInvalid(:final failure) ||
        PrintTemplateForbidden(:final failure) ||
        PrintTemplateSaveFailed(:final failure) => failure.messageKey,
      };
      if (result is PrintTemplateSaved) {
        _templates = await repository.getAllStored();
        _template =
            _templates?.templates
                .where((t) => t.template.id == item.template.id)
                .firstOrNull ??
            item;
      }
    } catch (_) {
      message = K.failed;
    } finally {
      _finish(message: message);
    }
  }

  @override
  Future<void> close() {
    _revision++;
    _timer?.cancel();
    _cache.clear();
    return super.close();
  }
}
