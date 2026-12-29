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
  Widget _personPicker(bool enabled) =>
      FutureBuilder<Either<Failure, List<EmployeeParty>>>(
        future: _parties,
        builder: (context, snapshot) {
          final result = snapshot.data;
          if (result == null) return const AppText(EmployeeKeys.existing);
          return result.fold(
            (failure) => FormSection(
              children: [
                AppText(failure.messageKey),
                AppButton(
                  CommonKeys.retry,
                  variant: AppButtonVariant.outlined,
                  onPressed: enabled ? _refreshParties : null,
                ),
              ],
            ),
            (parties) => CoreEntityPickerField<int>(
              label: EmployeeKeys.existing.tr(context: context),
              fieldWidth: AppFieldWidth.medium,
              enabled: enabled,
              selected: _linkedParty == null ? const [] : [_linkedParty!],
              options: [
                for (final p in parties)
                  AppEntityOption(
                    value: p.id,
                    label: p.name,
                    subtitle: p.phone,
                  ),
              ],
              onChanged: (ids) => _selectParty(ids.firstOrNull, parties),
            ),
          );
        },
      );
}
