import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_lookup_cubit.dart';

class PartyLookupField extends StatelessWidget {
  const PartyLookupField({
    super.key,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.kind,
    this.supplierId,
    this.enabled = true,
    this.fieldWidth,
    this.createCubit,
  });
  final PartyKeys label;
  final PartyReferenceKind? kind;
  final int? supplierId;
  final PartyReference? selected;
  final ValueChanged<PartyReference?> onChanged;
  final bool enabled;
  final AppFieldWidth? fieldWidth;
  final PartyLookupCubit Function()? createCubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => (createCubit?.call() ?? sl<PartyLookupCubit>(
      param1: PartyLookupArgs(kind: kind, supplierId: supplierId),
    ))..load(),
    child: BlocBuilder<PartyLookupCubit, PartyLookupState>(
      builder: (context, state) {
        final cubit = context.read<PartyLookupCubit>();
        final values = {
          if (selected != null) selected!.id: selected!,
          for (final value in state.items) value.id: value,
        };
        return CoreEntityPickerField<int>.fromSource(
          label: label.tr(context: context),
          selected: [if (selected != null) selected!.id],
          fieldWidth: fieldWidth,
          enabled: enabled,
          source: EntityPickerSource<int>(
            canRead: cubit.canRead,
            options: [
            for (final value in values.values)
              AppEntityOption(
                value: value.id,
                label: value.label.isEmpty
                    ? PartyKeys.unknownReference.tr(context: context)
                    : value.label,
                subtitle: value.code,
              ),
          ],
          canQuickAdd: false,
          isLoading: state.loading,
          loadError: state.failure?.messageKey.tr(context: context),
          unknownItemLabel: PartyKeys.unknownReference.tr(context: context),
          hasMore: state.hasMore,
          onLoadMore: () => cubit.load(append: true),
          onRetry: cubit.load,
          onSearchChanged: cubit.search,
          ),
          onChanged: (ids) => onChanged(
            ids.isEmpty ? null : values[ids.single],
          ),
        );
      },
    ),
  );
}
