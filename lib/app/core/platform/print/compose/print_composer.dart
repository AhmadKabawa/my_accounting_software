import '../fields/print_field.dart';
import '../label/label_limits.dart';
import '../template/print_template.dart';

enum PrintCompositionIssueReason {
  missingBarcode,
  invalidBarcode,
  missingPrice,
  missingRequiredField,
  invalidCopies,
  tooManyRecords,
}

final class PrintCompositionIssue {
  const PrintCompositionIssue({
    required this.recordIndex,
    required this.elementIndex,
    required this.reason,
  });

  final int recordIndex;
  final int elementIndex;
  final PrintCompositionIssueReason reason;
}

final class ComposedElement {
  ComposedElement({
    required this.templateElement,
    this.value,
    this.visible = true,
    Iterable<ComposedElement> children = const [],
  }) : children = List.unmodifiable(children);

  final PrintTemplateElement templateElement;
  final PrintValue? value;
  final bool visible;
  final List<ComposedElement> children;
}

final class ComposedRecord {
  final int sourceIndex;
  ComposedRecord(Iterable<ComposedElement> elements, {this.sourceIndex = 0})
    : elements = List.unmodifiable(elements);

  final List<ComposedElement> elements;
}

final class ComposedDocument {
  final bool useStationery;
  ComposedDocument({
    this.useStationery = false,
    required this.template,
    required Iterable<ComposedRecord> records,
    required Iterable<PrintCompositionIssue> issues,
  }) : records = List.unmodifiable(records),
       issues = List.unmodifiable(issues);

  final PrintTemplate template;
  final List<ComposedRecord> records;
  final List<PrintCompositionIssue> issues;
}

final class PrintCompositionOptions {
  const PrintCompositionOptions({
    this.copies = 1,
    this.visibilityOverrides = const {},
  });

  final int copies;

  /// Element-index overrides apply to this composition only.
  final Map<int, bool> visibilityOverrides;
}

abstract final class PrintComposer {
  static ComposedDocument compose({
    required PrintTemplate template,
    required List<PrintRecord> records,
    required PrintFieldRegistry registry,
    PrintCompositionOptions options = const PrintCompositionOptions(),
  }) {
    final issues = <PrintCompositionIssue>[];
    if (options.copies < 1 || options.copies > LabelLimits.maxCopies) {
      return _invalidDocument(
        template,
        PrintCompositionIssueReason.invalidCopies,
      );
    }
    if (records.isEmpty) {
      return _invalidDocument(
        template,
        PrintCompositionIssueReason.tooManyRecords,
      );
    }

    var total = 0;
    for (var index = 0; index < records.length; index++) {
      final copies = records[index].copies;
      if (copies < 1 || copies > LabelLimits.maxCopies) {
        issues.add(
          PrintCompositionIssue(
            recordIndex: index,
            elementIndex: -1,
            reason: PrintCompositionIssueReason.invalidCopies,
          ),
        );
        continue;
      }
      total += copies * options.copies;
    }
    if (issues.isNotEmpty || total > LabelLimits.maxTotal) {
      if (total > LabelLimits.maxTotal) {
        issues.add(
          const PrintCompositionIssue(
            recordIndex: -1,
            elementIndex: -1,
            reason: PrintCompositionIssueReason.tooManyRecords,
          ),
        );
      }
      return ComposedDocument(
        template: template,
        records: const [],
        issues: issues,
      );
    }

    final composed = <ComposedRecord>[];
    for (var recordIndex = 0; recordIndex < records.length; recordIndex++) {
      final record = records[recordIndex];
      final elements = <ComposedElement>[];
      for (
        var elementIndex = 0;
        elementIndex < template.elements.length;
        elementIndex++
      ) {
        final element = template.elements[elementIndex];
        final visible =
            options.visibilityOverrides[elementIndex] ??
            _defaultVisible(element);
        elements.add(
          _composeElement(
            element,
            record,
            registry,
            recordIndex,
            elementIndex,
            issues,
            visible: visible,
          ),
        );
      }
      final composedRecord = ComposedRecord(elements, sourceIndex: recordIndex);
      final repeatCount = record.copies * options.copies;
      for (var copy = 0; copy < repeatCount; copy++) {
        composed.add(composedRecord);
      }
    }
    return ComposedDocument(
      template: template,
      records: composed,
      issues: issues,
    );
  }

  static ComposedDocument _invalidDocument(
    PrintTemplate template,
    PrintCompositionIssueReason reason,
  ) {
    return ComposedDocument(
      template: template,
      records: const [],
      issues: [
        PrintCompositionIssue(
          recordIndex: -1,
          elementIndex: -1,
          reason: reason,
        ),
      ],
    );
  }

  static bool _defaultVisible(PrintTemplateElement element) =>
      element is PrintTextFieldElement ? element.visible : true;

  static ComposedElement _composeElement(
    PrintTemplateElement element,
    PrintRecord record,
    PrintFieldRegistry registry,
    int recordIndex,
    int elementIndex,
    List<PrintCompositionIssue> issues, {
    required bool visible,
  }) {
    if (element is PrintSectionElement) {
      return ComposedElement(
        templateElement: element,
        visible: visible,
        children: visible
            ? [
                for (final child in element.children)
                  _composeElement(
                    child,
                    record,
                    registry,
                    recordIndex,
                    elementIndex,
                    issues,
                    visible: _defaultVisible(child),
                  ),
              ]
            : const [],
      );
    }
    if (element is PrintTwoColumnRowElement) {
      if (!visible) {
        return ComposedElement(templateElement: element, visible: false);
      }
      return ComposedElement(
        templateElement: element,
        visible: true,
        children: [
          _composeElement(
            element.left,
            record,
            registry,
            recordIndex,
            elementIndex,
            issues,
            visible: _defaultVisible(element.left),
          ),
          _composeElement(
            element.right,
            record,
            registry,
            recordIndex,
            elementIndex,
            issues,
            visible: _defaultVisible(element.right),
          ),
        ],
      );
    }
    return ComposedElement(
      templateElement: element,
      value: visible
          ? _valueFor(
              element,
              record,
              registry,
              recordIndex,
              elementIndex,
              issues,
            )
          : null,
      visible: visible,
    );
  }

  static PrintValue? _valueFor(
    PrintTemplateElement element,
    PrintRecord record,
    PrintFieldRegistry registry,
    int recordIndex,
    int elementIndex,
    List<PrintCompositionIssue> issues,
  ) {
    final fieldId = switch (element) {
      PrintTextFieldElement() => element.fieldId,
      PrintBarcodeElement() => element.fieldId,
      PrintImageElement(source: PrintImageSource.brandLogo) =>
        printBrandLogoFieldId,
      _ => null,
    };
    if (fieldId == null) return null;
    final definition = registry[fieldId];
    final value = record[fieldId];
    if (element is PrintImageElement) {
      return value is PrintImageValue &&
              value.reference.bucket == 'product-images'
          ? value
          : null;
    }
    if (value == null) {
      if (definition?.required != true) return null;
      final reason = element is PrintBarcodeElement
          ? PrintCompositionIssueReason.missingBarcode
          : definition?.type == PrintFieldType.money
          ? PrintCompositionIssueReason.missingPrice
          : PrintCompositionIssueReason.missingRequiredField;
      issues.add(
        PrintCompositionIssue(
          recordIndex: recordIndex,
          elementIndex: elementIndex,
          reason: reason,
        ),
      );
      return null;
    }
    if (definition == null) {
      issues.add(
        PrintCompositionIssue(
          recordIndex: recordIndex,
          elementIndex: elementIndex,
          reason: PrintCompositionIssueReason.missingRequiredField,
        ),
      );
      return null;
    }
    if (element is PrintBarcodeElement) {
      if (definition.type != PrintFieldType.barcode ||
          value is! PrintBarcodeValue ||
          !element.symbology.isValid(value.value)) {
        issues.add(
          PrintCompositionIssue(
            recordIndex: recordIndex,
            elementIndex: elementIndex,
            reason: PrintCompositionIssueReason.invalidBarcode,
          ),
        );
        return null;
      }
    } else if (element is PrintTextFieldElement) {
      final matchesType = switch (definition.type) {
        PrintFieldType.text => value is PrintTextValue,
        PrintFieldType.money => value is PrintMoneyValue,
        PrintFieldType.barcode => value is PrintBarcodeValue,
        PrintFieldType.list => value is PrintListValue,
        PrintFieldType.image => false,
      };
      if (!matchesType) {
        final reason = definition.type == PrintFieldType.money
            ? PrintCompositionIssueReason.missingPrice
            : PrintCompositionIssueReason.missingRequiredField;
        issues.add(
          PrintCompositionIssue(
            recordIndex: recordIndex,
            elementIndex: elementIndex,
            reason: reason,
          ),
        );
        return null;
      }
    }
    return value;
  }
}
