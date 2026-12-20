import 'package:accounting_software/app/core/platform/print/print.dart';

extension PrintTextFieldElementEditorCopyWith on PrintTextFieldElement {
  PrintTextFieldElement copyWith({
    String? fieldId,
    String? caption,
    bool clearCaption = false,
    int? fontSizePt,
    bool? bold,
    PrintTextAlignment? alignment,
    int? priority,
    bool? visible,
  }) => PrintTextFieldElement(
    fieldId: fieldId ?? this.fieldId,
    caption: clearCaption ? null : caption ?? this.caption,
    fontSizePt: fontSizePt ?? this.fontSizePt,
    bold: bold ?? this.bold,
    alignment: alignment ?? this.alignment,
    priority: priority ?? this.priority,
    visible: visible ?? this.visible,
  );
  PrintTextFieldElement copyWithField(String value) => copyWith(fieldId: value);
}
