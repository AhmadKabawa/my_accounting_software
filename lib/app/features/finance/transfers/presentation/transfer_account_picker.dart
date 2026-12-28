import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_access.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';

class TransferAccountLookupState extends Equatable {
  const TransferAccountLookupState({this.items = const [], this.search = '', this.page = 1,
    this.loading = false, this.more = false, this.failure});
  final List<TransferAccount> items;
  final String search;
  final int page;
  final bool loading, more;
  final Failure? failure;
  @override
  List<Object?> get props => [items, search, page, loading, more, failure];
}

class TransferAccountLookupCubit extends Cubit<TransferAccountLookupState> {
  TransferAccountLookupCubit(this.repository, this.access, this.edit)
      : super(const TransferAccountLookupState());
  final TransferRepository repository;
  final AccessCubit access;
  final bool edit;
  int _request = 0;
  bool get allowed => access.can(edit ? TransferAccess.write : TransferAccess.read);
  Object? get scope => (access.state.snapshot?.userId, access.state.selectedBranchId);

  Future<void> search(String term, {bool append = false}) async {
    if (append && (state.loading || !state.more)) return;
    final request = ++_request;
    final before = scope;
    final page = append ? state.page + 1 : 1;
    final previous = append ? state.items : <TransferAccount>[];
    emit(TransferAccountLookupState(search: term, page: page, items: previous, loading: true));
    if (!allowed) {
      emit(const TransferAccountLookupState(failure: PermissionFailure()));
      return;
    }
    final result = await repository.accounts(term, page, activeOnly: edit, readBalances: edit);
    if (isClosed || request != _request || before != scope || !allowed) return;
    result.fold(
      (failure) => emit(TransferAccountLookupState(search: term, items: previous,
        page: append ? page - 1 : page, failure: failure, more: append)),
      (rows) => emit(TransferAccountLookupState(search: term, page: page,
        items: [...previous, ...rows.items.where((row) => !edit ||
          row.active && row.glAccountId != null && TransferAccess.canAccount(access.state.snapshot, row))],
        more: rows.hasNextPage)),
    );
  }
}

class TransferAccountPicker extends StatelessWidget {
  const TransferAccountPicker({super.key, required this.repository, required this.access,
    required this.label, required this.selectedId, required this.onChanged, this.selected,
    this.excludeId, this.edit = false, this.enabled = true});
  final TransferRepository repository;
  final AccessCubit access;
  final AppKey label;
  final int? selectedId, excludeId;
  final TransferAccount? selected;
  final bool edit, enabled;
  final ValueChanged<TransferAccount?> onChanged;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => TransferAccountLookupCubit(repository, access, edit)..search(''),
    child: BlocBuilder<TransferAccountLookupCubit, TransferAccountLookupState>(
      builder: (context, state) {
        final cubit = context.read<TransferAccountLookupCubit>();
        final values = {
          if (selected != null) selected!.id: selected!,
          for (final account in state.items)
            if (account.id != excludeId) account.id: account,
        };
        return CoreEntityPickerField<int>.fromSource(
          label: label.tr(context: context),
          selected: [if (selectedId != null) selectedId!],
          enabled: enabled, isRequired: edit,
          source: EntityPickerSource<int>(
            canRead: cubit.allowed, canQuickAdd: false,
            options: [
              for (final account in values.values)
                AppEntityOption(value: account.id, label: account.name, subtitle: account.currencyCode),
            ],
            isLoading: state.loading, hasMore: state.more,
            unknownItemLabel: MoneyTransferKeys.unavailable.tr(context: context),
            loadError: state.failure?.messageKey.tr(context: context),
            onSearchChanged: cubit.search,
            onRetry: () => cubit.search(state.search),
            onLoadMore: () => cubit.search(state.search, append: true),
          ),
          onChanged: (ids) => onChanged(ids.isEmpty ? null : values[ids.single]),
        );
      },
    ),
  );
}
