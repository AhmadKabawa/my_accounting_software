part of 'count_detail_page.dart';

class _ReverseDialog extends StatefulWidget {
  const _ReverseDialog({
    required this.row,
    required this.repository,
    required this.access,
    required this.lines,
    required this.catalog,
  });
  final StockAdjustment row;
  final CountRepository repository;
  final AccessCubit access;
  final List<CountLine> lines;
  final CountCatalog catalog;
  @override
  State<_ReverseDialog> createState() => _ReverseDialogState();
}

class _ReverseDialogState extends State<_ReverseDialog> {
  final _reason = TextEditingController();
  CountScope get scope => CountScope(widget.access.state.snapshot);
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      titleKey: CountKeys.reverse,
      saveLabelKey: CountKeys.reverse,
      changes: _reason,
      isDirty: () => _reason.text.trim().isNotEmpty,
      builder: (_, s) => FormSection(
        children: [
          CountSummaryBar(
            draft: CountDraft(
              uuid: widget.row.uuid,
              warehouse: widget.row.warehouse,
              date: widget.row.date,
              initial: widget.lines,
            ),
            catalog: widget.catalog,
          ),
          AppTextField(
            controller: _reason,
            labelKey: CountKeys.reverseReason,
            isRequired: true,
            maxLines: 3,
            enabled: !s.busy,
          ),
        ],
      ),
      onSave: () async {
        if (_reason.text.trim().isEmpty)
          return const EntityEditorFailure(CountKeys.reverseReason);
        if (!await showConfirmDialog(
          context,
          titleKey: CountKeys.reverse,
          messageKey: CountKeys.confirmReverse,
          severity: ConfirmDialogSeverity.warning,
        ))
          return null;
        if (!mounted || !scope.operates(widget.row.warehouse))
          return const EntityEditorFailure(CountKeys.reverse);
        final result = await widget.repository.reverse(
          widget.row,
          _reason.text,
          scope,
        );
        return result.fold(
          (f) => EntityEditorFailure(f.messageKey),
          (r) => EntityEditorSuccess(r['reversal_adjustment_id'] as int),
        );
      },
    ),
  );
}
