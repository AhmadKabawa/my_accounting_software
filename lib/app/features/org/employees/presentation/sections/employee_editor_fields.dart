part of '../employee_editor.dart';

extension _EmployeeEditorFields on _EmployeeEditorState {
  Widget _text(
    TextEditingController controller,
    EmployeeKeys key,
    AppFieldWidth width,
    int max,
    bool enabled, {
    bool isRequired = false,
  }) => AppTextField(
    controller: controller,
    labelKey: key,
    fieldWidth: width,
    enabled: enabled,
    onChanged: (_) => _changed(),
    validator: (value) => isRequired && (value?.trim().isEmpty ?? true)
        ? EmployeeKeys.required.tr(context: context)
        : (value?.trim().length ?? 0) > max
        ? EmployeeKeys.tooLong.tr(context: context)
        : null,
  );
}
