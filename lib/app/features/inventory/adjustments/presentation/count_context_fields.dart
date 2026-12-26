part of 'count_editor_page.dart';

class _CountContextFields extends StatelessWidget {
  const _CountContextFields({
    required this.editor,
    required this.draft,
    required this.notes,
    required this.enabled,
    required this.onWarehouse,
  });

  final CountEditorCubit editor;
  final CountDraft draft;
  final TextEditingController notes;
  final bool enabled;
  final ValueChanged<int?> onWarehouse;

  @override
  Widget build(BuildContext context) {
    String label(AppKey key) => key.tr(context: context);
    return AppCard(
      child: FormSection(
        children: [
          CoreEntityPickerField<int>.fromSource(
            label: label(CountKeys.warehouse),
            source: EntityPickerSource(
              canRead: editor.scope.canRead,
              options: [
                for (final w in editor.scope.writable)
                  AppEntityOption(value: w.id, label: w.name, code: w.code),
              ],
            ),
            isRequired: true,
            enabled: enabled,
            selected: draft.warehouse == null ? [] : [draft.warehouse!],
            onChanged: (v) => onWarehouse(v.firstOrNull),
          ),
          AppDatePickerField(
            label: CountKeys.date,
            value: draft.date,
            lastDate: CountDates.today(),
            enabled: enabled,
            isRequired: true,
            onChanged: (v) {
              if (v != null) {
                draft.date = v;
                editor.changed();
              }
            },
          ),
          CoreEntityPickerField<CountReason>(
            label: label(CountKeys.reason),
            selected: [draft.reason],
            enabled: enabled,
            clearable: false,
            isRequired: true,
            options: [
              for (final v in CountReason.values)
                AppEntityOption(value: v, label: label(CountKeys.reasonKey(v))),
            ],
            onChanged: (v) {
              draft.reason = v.firstOrNull ?? CountReason.countCorrection;
              editor.changed();
            },
          ),
          AppTextField(
            controller: notes,
            labelKey: CountKeys.notes,
            isRequired: draft.reason == CountReason.other,
            enabled: enabled,
            maxLines: 3,
            onChanged: (v) {
              draft.notes = v;
              editor.changed();
            },
          ),
        ],
      ),
    );
  }
}
