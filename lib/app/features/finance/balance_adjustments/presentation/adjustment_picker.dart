part of 'adjustment_editor_form.dart';

class _AdjustmentPicker extends StatelessWidget {
  const _AdjustmentPicker({
    required this.label,
    required this.id,
    required this.options,
    required this.onChanged,
    required this.busy,
    required this.canReadParties,
  });

  final AppKey label;
  final int? id;
  final List<AdjustmentOption> options;
  final ValueChanged<int?> onChanged;
  final bool busy, canReadParties;

  @override
  Widget build(BuildContext context) => CoreEntityPickerField<int>.fromSource(
    label: label.tr(context: context),
    enabled: !busy,
    selected: [if (id case final value?) value],
    source: EntityPickerSource<int>(
      canRead: label != AdjustmentKeys.party || canReadParties,
      unknownItemLabel: AdjustmentKeys.unavailable.tr(context: context),
      options: [
        for (final o in options) AppEntityOption(value: o.id, label: o.label),
      ],
    ),
    onChanged: (values) {
      if (!busy) onChanged(values.firstOrNull);
    },
  );
}
