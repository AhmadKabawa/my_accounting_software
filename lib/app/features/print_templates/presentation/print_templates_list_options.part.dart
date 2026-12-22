part of 'print_templates_list_config.dart';

typedef _Slot =
    CrudSlotContext<
      StoredPrintTemplate,
      PrintTemplateQuery,
      PrintTemplatesListCubit
    >;

List<Widget> _filterControls(_Slot slot) {
  final query = slot.state.query;
  return [
    _filter(
      slot.context,
      _K.kind,
      query.kind,
      {for (final kind in PrintTemplateKind.values) kind: _kindKey(kind)},
      (kind) => slot.cubit.setQuery(
        query.copyWith(page: 1, kind: kind, clearKind: kind == null),
      ),
    ),
    _filter(
      slot.context,
      _K.status,
      query.status,
      _statusLabels,
      (status) => slot.cubit.setQuery(
        query.copyWith(page: 1, status: status ?? PrintTemplateStatus.all),
      ),
    ),
    _filter(
      slot.context,
      _K.source,
      query.source,
      _sourceLabels,
      (source) => slot.cubit.setQuery(
        query.copyWith(page: 1, source: source ?? PrintTemplateSource.all),
      ),
    ),
  ];
}

const _statusLabels = {
  PrintTemplateStatus.all: _K.allStatuses,
  PrintTemplateStatus.active: _K.active,
  PrintTemplateStatus.archived: _K.archived,
};
const _sourceLabels = {
  PrintTemplateSource.all: _K.allSources,
  PrintTemplateSource.builtIn: _K.builtIn,
  PrintTemplateSource.custom: _K.custom,
};

Widget _filter<T extends Object>(
  BuildContext context,
  AppKey label,
  T? selected,
  Map<T, AppKey> labels,
  ValueChanged<T?> onChange,
) => CoreEntityPickerField<T>(
  label: label.tr(context: context),
  clearable: true,
  options: [
    for (final entry in labels.entries)
      AppEntityOption(
        value: entry.key,
        label: entry.value.tr(context: context),
      ),
  ],
  selected: [?selected],
  onChanged: (values) => onChange(values.firstOrNull),
);

List<FilterBarFilter> _activeFilters(_Slot slot) {
  final query = slot.state.query;
  return [
    if (query.search.isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: _K.search,
        value: query.search,
        onRemove: () => slot.cubit.searchChanged(''),
      ),
    if (query.kind case final kind?)
      FilterBarFilter(
        id: 'kind',
        label: _K.kind,
        value: _kindKey(kind).tr(context: slot.context),
        onRemove: () =>
            slot.cubit.setQuery(query.copyWith(page: 1, clearKind: true)),
      ),
    if (query.status != PrintTemplateStatus.all)
      FilterBarFilter(
        id: 'status',
        label: _K.status,
        value: _statusLabels[query.status]!.tr(context: slot.context),
        onRemove: () => slot.cubit.setQuery(
          query.copyWith(page: 1, status: PrintTemplateStatus.all),
        ),
      ),
    if (query.source != PrintTemplateSource.all)
      FilterBarFilter(
        id: 'source',
        label: _K.source,
        value: _sourceLabels[query.source]!.tr(context: slot.context),
        onRemove: () => slot.cubit.setQuery(
          query.copyWith(page: 1, source: PrintTemplateSource.all),
        ),
      ),
  ];
}

List<AppMenuEntry> _addMenu(_Slot slot) => [
  AppMenuEntry(
    label: PrintTemplateTransferKeys.importJson,
    icon: AppIcons.upload,
    enabled: slot.cubit.canManage,
    onSelected: () async {
      final saved = await showAppFormDialog<bool>(
        slot.context,
        (_) => PrintTemplateJsonImportDialog(cubit: slot.cubit),
      );
      if (saved == true && !slot.cubit.isClosed) await slot.cubit.refresh();
    },
  ),
  AppMenuEntry(
    label: _K.duplicate,
    enabled: slot.cubit.canManage,
    onSelected: () async {
      final chosen = await showDialog<PrintTemplate>(
        context: slot.context,
        builder: (context) => SimpleDialog(
          title: const AppText(_K.duplicate),
          children: [
            for (final template in BuiltInPrintTemplates.all)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, template),
                child: AppText.raw(_name(context, template)),
              ),
          ],
        ),
      );
      if (chosen == null || !slot.context.mounted) return;
      final saved = await slot.context.push<bool>(
        '${PrintRoutes.templates.path}/${chosen.id}?duplicate=1',
      );
      if (saved == true && !slot.cubit.isClosed) await slot.cubit.refresh();
    },
  ),
];

String _name(BuildContext context, PrintTemplate template) =>
    BuiltInPrintTemplates.nameKey(template)?.tr(context: context) ??
    template.name;

Widget _nameWithDefault(BuildContext context, StoredPrintTemplate item) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(_name(context, item.template)),
        if (item.remote?.isDefault == true)
          const AppBadge(label: _K.defaultTemplate),
      ],
    );

List<AppRowAction> _rowActions(
  BuildContext context,
  PrintTemplatesListCubit cubit,
  StoredPrintTemplate item,
) => [
  if (item.remote?.isActive == true && item.remote?.isDefault == false)
    AppRowAction(
      icon: AppIcons.starOutline,
      labelKey: _K.setDefault,
      onPressed: cubit.canManage ? () => cubit.setDefault(item) : null,
    ),
  AppRowAction(
    icon: AppIcons.upload,
    labelKey: PrintTemplateTransferKeys.exportJson,
    onPressed: () async {
      final json = PrintTemplateJsonTransfer.exportTemplate(
        item.template.copyWith(name: _name(context, item.template)),
      );
      await Clipboard.setData(ClipboardData(text: json));
      if (context.mounted) {
        sl<FlashMessages>().post(_K.copied, MessageType.success);
      }
    },
  ),
];
