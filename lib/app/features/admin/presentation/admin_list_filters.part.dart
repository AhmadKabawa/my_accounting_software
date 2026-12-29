part of 'admin_list_page.dart';

extension _AdminFilters on _AdminListPageState {
  List<Widget> _adminFilters(
    CrudSlotContext<AdminIndexRow, AdminQuery, AdminListCubit> slot,
  ) => [
    CoreEntityPickerField<bool>(
      label: AdminKeys.status.tr(context: slot.context),
      selected: [if (slot.state.query.active case final active?) active],
      options: [
        AppEntityOption(
          value: true,
          label: AdminKeys.active.tr(context: slot.context),
        ),
        AppEntityOption(
          value: false,
          label: AdminKeys.inactive.tr(context: slot.context),
        ),
      ],
      onChanged: (v) => slot.cubit.query(
        slot.state.query.change(active: v.firstOrNull, changeActive: true),
      ),
    ),
    if (users)
      FutureBuilder(
        future: _filters,
        builder: (context, snapshot) => switch (snapshot.data) {
          [final choices, _] => _filter(
            context,
            AdminKeys.role,
            choices,
            slot.state.query.role,
            (id) => slot.cubit.query(
              slot.state.query.change(role: id, changeRole: true),
            ),
          ),
          _ => AppText(snapshot.hasError ? AdminKeys.failed : AdminKeys.role),
        },
      ),
    if (users)
      FutureBuilder(
        future: _filters,
        builder: (context, snapshot) => switch (snapshot.data) {
          [_, final choices] => _filter(
            context,
            AdminKeys.branch,
            choices,
            slot.state.query.branch,
            (id) => slot.cubit.query(
              slot.state.query.change(branch: id, changeBranch: true),
            ),
          ),
          _ => AppText(snapshot.hasError ? AdminKeys.failed : AdminKeys.branch),
        },
      ),
  ];

  List<FilterBarFilter> _adminChips(
    CrudSlotContext<AdminIndexRow, AdminQuery, AdminListCubit> slot,
  ) {
    final q = slot.state.query;
    final roles = _loadedFilters?.first ?? const <AdminChoice>[];
    final branches = _loadedFilters?.last ?? const <AdminChoice>[];
    return [
      if (q.active case final active?)
        FilterBarFilter(
          id: 'status',
          label: AdminKeys.status,
          value: (active ? AdminKeys.active : AdminKeys.inactive).tr(
            context: slot.context,
          ),
          onRemove: () => slot.cubit.query(q.change(changeActive: true)),
        ),
      if (q.role case final role?)
        FilterBarFilter(
          id: 'role',
          label: AdminKeys.role,
          value:
              roles.where((choice) => choice.id == role).firstOrNull?.name ??
              role.toString(),
          onRemove: () => slot.cubit.query(q.change(changeRole: true)),
        ),
      if (q.branch case final branch?)
        FilterBarFilter(
          id: 'branch',
          label: AdminKeys.branch,
          value:
              branches
                  .where((choice) => choice.id == branch)
                  .firstOrNull
                  ?.name ??
              branch.toString(),
          onRemove: () => slot.cubit.query(q.change(changeBranch: true)),
        ),
    ];
  }

  Widget _filter(
    BuildContext context,
    AdminKeys label,
    List<AdminChoice> choices,
    int? selected,
    ValueChanged<int?> onChanged,
  ) => CoreEntityPickerField<int>(
    label: label.tr(context: context),
    selected: [if (selected case final id?) id],
    options: [
      for (final choice in choices)
        AppEntityOption(
          value: choice.id,
          label: choice.name,
          subtitle: choice.code,
        ),
    ],
    onChanged: (values) => onChanged(values.firstOrNull),
  );
}
