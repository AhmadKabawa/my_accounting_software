part of 'print_tab.dart';

extension _Panel on _PrintTabState {
  Widget _panelContent(
    BuildContext context,
    PrintTabState state,
    PrintPricingView? prices,
  ) {
    final selection = state.selection;
    final access = sl<AccessCubit>();
    final canSave = access.can(const Permission('print.templates.manage'));
    final template = state.template;
    final preview = state.preview;
    final outcome = state.outcome;
    final readyCount = state.readyVariantIds.length;
    final role = template?.template.printerRole;
    final lists = {
      for (final p in prices?.priceLists ?? const <ProductPricingPriceList>[])
        if (p.isActive) p.id: p.name,
    };
    final currencies = {
      for (final c
          in prices?.currenciesById.values ?? const <ProductPricingCurrency>[])
        if (c.isActive) c.id: c.label,
    };
    void change({
      Set<int>? priceIds,
      Set<int>? currencyIds,
      ProductPrintColorMode? color,
      ProductPrintComponentMode? material,
      ProductPrintSizeMode? size,
    }) {
      final ids = priceIds ?? selection.priceListIds.toSet();
      final selectedCurrencies = currencyIds ?? selection.currencyIds.toSet();
      if (selectedCurrencies.isEmpty && ids.isNotEmpty && priceIds != null) {
        for (final list
            in (prices?.priceLists ?? const <ProductPricingPriceList>[]).where(
              (l) => ids.contains(l.id),
            )) {
          if (currencies.containsKey(list.currencyId)) {
            selectedCurrencies.add(list.currencyId);
          }
        }
      }
      unawaited(
        cubit.refresh(
          selection: ProductPrintSelection(
            priceListIds: ids.where(lists.containsKey),
            currencyIds: ids.isEmpty
                ? const []
                : selectedCurrencies.where(currencies.containsKey),
            colorMode: color ?? selection.colorMode,
            materialMode: material ?? selection.materialMode,
            sizeMode: size ?? selection.sizeMode,
          ),
        ),
      );
    }

    Widget choice<T>(
      AppKey title,
      T value,
      Map<T, AppKey> labels,
      ValueChanged<T> update,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(title),
        AppChipSelect<T>(
          options: [
            for (final e in labels.entries)
              AppChipOption(
                value: e.key,
                label: e.value.tr(context: context),
              ),
          ],
          selected: {value},
          multiple: false,
          onChanged: (v) {
            if (v.isNotEmpty) update(v.first);
          },
        ),
      ],
    );
    Widget multiple(
      AppKey title,
      Map<int, String> items,
      List<int> selected,
      int max,
      ValueChanged<Set<int>> update,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(title),
        AppChipSelect<int>(
          options: [
            for (final entry in items.entries)
              AppChipOption(value: entry.key, label: entry.value),
          ],
          selected: selected.toSet(),
          maxSelected: max,
          onChanged: update,
        ),
      ],
    );
    return SingleChildScrollView(
      padding: EdgeInsets.all(context.ui.spacing.md),
      child: AbsorbPointer(
        absorbing: state.sending,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.sm,
          children: [
            AppButton(K.close, onPressed: () => _dismiss(context)),
            if (state.templates?.isStale == true)
              const InlineBanner(
                messageKey: K.stale,
                variant: InlineBannerVariant.warning,
              ),
            if (state.message case final message?)
              InlineBanner(
                messageKey: message,
                variant: message == K.saved
                    ? InlineBannerVariant.success
                    : InlineBannerVariant.error,
              ),
            if (_selected.isEmpty) const AppText(K.select),
            const AppText(K.template),
            AppChipSelect<StoredPrintTemplate>(
              options: [
                for (final item
                    in state.templates?.templates ??
                        const <StoredPrintTemplate>[])
                  AppChipOption(
                    value: item,
                    label:
                        K.values
                            .where((key) => key.key == item.template.name)
                            .firstOrNull
                            ?.tr(context: context) ??
                        item.template.name,
                  ),
              ],
              selected: {?template},
              multiple: false,
              onChanged: (s) {
                if (s.isNotEmpty) cubit.selectTemplate(s.first);
              },
            ),
            for (final group
                in ProductPrintFields.registry.definitions
                    .map((field) => field.group)
                    .toSet())
              if (group != 'price' || selection.priceListIds.isNotEmpty)
                AppChipSelect<String>(
                  options: [
                    for (final field in ProductPrintFields.registry.definitions)
                      if (field.group == group && field.id != 'colorParts')
                        AppChipOption(
                          value: field.id,
                          label: field.labelKey.tr(context: context),
                        ),
                  ],
                  selected: state.fields,
                  onChanged: cubit.changeFields,
                ),
            choice(ProductPrintKeys.color, selection.colorMode, {
              ProductPrintColorMode.name: K.nameOnly,
              ProductPrintColorMode.parts: K.parts,
              ProductPrintColorMode.partsWithPercentages: K.percent,
            }, (v) => change(color: v)),
            choice(
              ProductPrintKeys.materials,
              selection.materialMode,
              {
                ProductPrintComponentMode.names: K.nameOnly,
                ProductPrintComponentMode.namesWithPercentages: K.percent,
              },
              (v) => change(material: v),
            ),
            choice(ProductPrintKeys.size, selection.sizeMode, {
              ProductPrintSizeMode.name: K.nameOnly,
              ProductPrintSizeMode.code: K.code,
            }, (v) => change(size: v)),
            if (cubit.loader.canReadPrices) ...[
              multiple(
                K.lists,
                lists,
                selection.priceListIds,
                5,
                (v) => change(priceIds: v),
              ),
              if (selection.priceListIds.isNotEmpty)
                multiple(
                  K.currencies,
                  currencies,
                  selection.currencyIds,
                  4,
                  (v) => change(currencyIds: v),
                ),
              AppButton(
                K.noPrices,
                onPressed: selection.priceListIds.isEmpty
                    ? null
                    : () => change(priceIds: {}),
              ),
            ],
            if (_selected.isNotEmpty) ...[
              AppText.raw(
                '${K.readiness.tr(context: context)}: '
                '$readyCount / ${_selected.length}',
              ),
              const AppText(K.copies),
              _counter(
                state.copies[_selected.first] ?? 1,
                (n) => cubit.setCopies(_selected, n),
              ),
            ],
            if (canSave && template != null) ...[
              AppTextField(controller: _name, labelKey: K.copyName),
              AppButton(K.save, onPressed: () => _save(template, false)),
              if (template.isBuiltIn)
                AppButton(K.duplicate, onPressed: () => _save(template, true)),
            ],
            if (role != null)
              FutureBuilder<PrinterRoleSettings?>(
                future: cubit.service.settingsForRole(role),
                builder: (context, snapshot) {
                  final settings = snapshot.data ?? const PrinterRoleSettings();
                  return AppText.raw(
                    [
                      switch (role) {
                        PrinterRole.label => K.label,
                        PrinterRole.receipt => K.receipt,
                        PrinterRole.document => K.document,
                      }.tr(context: context),
                      settings.systemPrinterName ??
                          settings.portName ??
                          (settings.method == PrinterSendMethod.serial
                                  ? K.webSerial
                                  : K.systemDialog)
                              .tr(context: context),
                      settings.dpi.toString(),
                    ].join(' · '),
                  );
                },
              ),
            AppButton(
              K.settings,
              onPressed: () {
                _dismiss(context);
                this.context.push(PrintRoutes.settings.path);
              },
            ),
            if (state.busy) const AppText(K.loading),
            if (preview != null && preview.pages.isNotEmpty)
              _Preview(key: ObjectKey(preview), document: preview),
            for (final id in _selected)
              if (state.readiness(id) case final key? when key != K.ready)
                _issue(context, key, id),
            for (final issue
                in (outcome is Blocked
                    ? outcome.issues
                    : preview?.issues ?? const <PrintLayoutIssue>[]))
              if (issue.reason != PrintLayoutIssueReason.compositionIssue)
                _issue(
                  context,
                  issue.blocking ? K.layout : K.warning,
                  state.sourceId(issue.sourceRecordIndex),
                ),
            if (outcome != null) AppText(printOutcomeMessage(outcome)),
            if (outcome case Failed(failedPageIndex: final page?))
              AppButton.raw(
                K.retryPage.tr(
                  context: context,
                  namedArgs: {'page': '${page + 1}'},
                ),
                onPressed: state.canPrint
                    ? () => cubit.send(startPage: page)
                    : null,
              ),
            if (readyCount > 0 && readyCount < _selected.length)
              AppButton(
                K.printReady,
                onPressed: state.canPrintReady
                    ? () => cubit.sendReadyOnly()
                    : null,
              ),
            AppButton(
              K.tab,
              onPressed: state.canPrint ? () => cubit.send() : null,
            ),
          ],
        ),
      ),
    );
  }

  void _dismiss(BuildContext context) {
    if (_sheet) {
      Navigator.of(context).pop();
    } else {
      scope.desktopSidePanel.value = null;
    }
  }

  Widget _issue(BuildContext context, AppKey key, int? id) {
    final row = _rows(
      pricing?.state,
    ).where((v) => v.variantId == id).firstOrNull;
    if (row == null) return AppText(key);
    return AppButton.raw(
      '${row.sku} · ${key.tr(context: context)}',
      onPressed: () {
        scope.salesUnitsViewController
          ?..clearFilters()
          ..setSearch(row.sku)
          ..openVariantDetails('id:${row.variantId}');
        _dismiss(context);
      },
    );
  }

  Future<void> _save(StoredPrintTemplate template, bool duplicate) async {
    if (!sl<AccessCubit>().can(const Permission('print.templates.manage'))) {
      return;
    }
    await cubit.save(template, _name.text.trim(), duplicate: duplicate);
  }
}

class _Preview extends StatefulWidget {
  const _Preview({super.key, required this.document});
  final RenderedPrintDocument document;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  int page = 0;
  late Future<Uint8List> image = widget.document.pages[page].toPng();
  void move(int delta) => setState(() {
    page += delta;
    image = widget.document.pages[page].toPng();
  });
  @override
  Widget build(BuildContext context) => Column(
    children: [
      FutureBuilder<Uint8List>(
        future: image,
        builder: (context, snapshot) => snapshot.hasData
            ? AppImage.memory(snapshot.requireData, fit: BoxFit.contain)
            : const AppText(K.loading),
      ),
      AppText.raw('${page + 1} / ${widget.document.pages.length}'),
      Wrap(
        children: [
          AppButton(K.previous, onPressed: page > 0 ? () => move(-1) : null),
          AppButton(
            K.next,
            onPressed: page + 1 < widget.document.pages.length
                ? () => move(1)
                : null,
          ),
        ],
      ),
    ],
  );
}
