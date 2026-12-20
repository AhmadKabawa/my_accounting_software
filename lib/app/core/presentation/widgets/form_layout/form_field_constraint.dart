import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';

/// Implemented by Core fields that expose semantic width to FormFieldRow.
/// Null preserves the previous field behavior outside the row.
abstract interface class FormWidthAware {
  AppFieldWidth? get fieldWidth;
}

/// A directional width cap for a field or an arbitrary form control.
/// Align loosens tight parent constraints so the input itself stays bounded.
class FormFieldConstraint extends StatelessWidget implements FormWidthAware {
  const FormFieldConstraint({
    super.key,
    required this.fieldWidth,
    required this.child,
  });

  @override
  final AppFieldWidth fieldWidth;
  final Widget child;

  /// Legacy consumers that omit width retain exactly their existing layout.
  static Widget apply(AppFieldWidth? width, Widget child) {
    if (width == null || width == AppFieldWidth.full) return child;
    return FormFieldConstraint(fieldWidth: width, child: child);
  }

  @override
  Widget build(BuildContext context) {
    if (fieldWidth == AppFieldWidth.full) return child;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: fieldWidth.of(context)),
        child: child,
      ),
    );
  }
}
