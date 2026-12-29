import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';

import 'return_values.dart';

class ReturnDocumentProductLine extends StatefulWidget {
  const ReturnDocumentProductLine({
    super.key,
    required this.name,
    required this.fields,
    required this.details,
    this.initiallyExpanded = false,
  });

  final String? name;
  final List<({AppKey label, Widget value})> fields;
  final List<Widget> details;
  final bool initiallyExpanded;

  @override
  State<ReturnDocumentProductLine> createState() =>
      _ReturnDocumentProductLineState();
}

class _ReturnDocumentProductLineState extends State<ReturnDocumentProductLine> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final identity = ValueOrDash(value: widget.name);
    final adapter = sl.isRegistered<ProductLineDocumentAdapter>()
        ? sl<ProductLineDocumentAdapter>()
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        if (adapter != null)
          adapter.invoiceLine(
            identity: identity,
            fields: widget.fields,
            expanded: _expanded,
            onToggle: widget.details.isEmpty
                ? null
                : () => setState(() => _expanded = !_expanded),
          )
        else ...[
          identity,
          for (final field in widget.fields)
            ReturnField(field.label, field.value),
        ],
        if (_expanded || adapter == null) ...widget.details,
      ],
    );
  }
}
