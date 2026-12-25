part of 'print_tab_cubit.dart';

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

