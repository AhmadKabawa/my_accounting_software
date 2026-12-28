import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';

class OwnerPaymentLookupState<T> {
  const OwnerPaymentLookupState({this.items = const [], this.search = '', this.page = 1,
    this.loading = false, this.more = false, this.failure});
  final List<T> items;
  final String search;
  final int page;
  final bool loading, more;
  final Failure? failure;
}

class OwnerPaymentLookupCubit<T> extends Cubit<OwnerPaymentLookupState<T>> {
  OwnerPaymentLookupCubit(this.load, this.allowed) : super(OwnerPaymentLookupState<T>());
  final Future<Either<Failure, PaginatedResult<T>>> Function(String, int) load;
  final bool Function() allowed;
  int _request = 0;
  Future<void> search(String term, {bool append = false}) async {
    if (append && (state.loading || !state.more)) return;
    final request = ++_request;
    final page = append ? state.page + 1 : 1;
    final previous = append ? state.items : <T>[];
    emit(OwnerPaymentLookupState(search: term, page: page, loading: true, items: previous));
    if (!allowed()) {
      emit(OwnerPaymentLookupState<T>(failure: const PermissionFailure()));
      return;
    }
    final result = await load(term, page);
    if (isClosed || request != _request || !allowed()) return;
    result.fold((failure) => emit(OwnerPaymentLookupState(search: term,
      page: append ? page - 1 : page, items: previous, failure: failure, more: append)),
      (rows) => emit(OwnerPaymentLookupState(search: term, page: page,
        items: [...previous, ...rows.items], more: rows.hasNextPage)));
  }
}

class OwnerPaymentLookup<T> extends StatelessWidget {
  const OwnerPaymentLookup({super.key, required this.load, required this.label, required this.id,
    required this.name, required this.selected, required this.onChanged, required this.allowed,
    required this.enabled, this.onEmpty, this.emptyKey});
  final Future<Either<Failure, PaginatedResult<T>>> Function(String, int) load;
  final AppKey label;
  final int Function(T) id;
  final String Function(T) name;
  final T? selected;
  final ValueChanged<T?> onChanged;
  final bool Function() allowed;
  final bool enabled;
  final VoidCallback? onEmpty;
  final AppKey? emptyKey;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => OwnerPaymentLookupCubit<T>(load, allowed)..search(''),
    child: BlocBuilder<OwnerPaymentLookupCubit<T>, OwnerPaymentLookupState<T>>(
      builder: (context, state) {
        final cubit = context.read<OwnerPaymentLookupCubit<T>>();
        final values = {
          if (selected case final value?) id(value): value,
          for (final value in state.items) id(value): value,
        };
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CoreEntityPickerField<int>.fromSource(
            label: label.tr(context: context), enabled: enabled, isRequired: true,
            selected: [if (selected case final value?) id(value)],
            source: EntityPickerSource<int>(
              canRead: allowed(), canQuickAdd: false, isLoading: state.loading,
              options: [for (final value in values.values) AppEntityOption(value: id(value), label: name(value))],
              hasMore: state.more, loadError: state.failure?.messageKey.tr(context: context),
              onRetry: () => cubit.search(state.search), onSearchChanged: cubit.search,
              onLoadMore: () => cubit.search(state.search, append: true),
            ),
            onChanged: (ids) => onChanged(ids.isEmpty ? null : values[ids.single]),
          ),
          if (!state.loading && state.failure == null && state.search.isEmpty && state.items.isEmpty && !state.more) ...[
            if (emptyKey != null) AppText(emptyKey!),
            if (onEmpty != null)
              AppButton(OwnerKeys.goReasons, variant: AppButtonVariant.outlined, onPressed: enabled ? onEmpty : null),
          ],
        ]);
      },
    ),
  );
}
