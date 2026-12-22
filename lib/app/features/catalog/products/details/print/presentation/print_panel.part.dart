part of 'print_tab.dart';

extension _Panel on _PrintTabState {
  Widget _panelContent(
    BuildContext context,
    PrintTabState state,
    PrintPricingView? prices,
  ) {
    final access = sl<AccessCubit>();
    final canSave = access.can(const Permission('print.templates.manage'));
    final template = state.template;
    final preview = state.preview;
    final outcome = state.outcome;
    final readyCount = state.readyVariantIds.length;
    final role = template?.template.printerRole;
    final body = SingleChildScrollView(
      padding: EdgeInsets.all(context.ui.spacing.md),
      child: AbsorbPointer(
        absorbing: state.sending,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.lg,
          children: [
            AppButtonGroup(
              buttons: [
                AppButton(
                  K.close,
                  onPressed: () => _dismiss(context),
                  variant: AppButtonVariant.outlined,
                ),
              ],
            ),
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
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: context.ui.spacing.md,
                children: [
                  const AppText(K.template),
                  AppChipSelect<StoredPrintTemplate>(
                    options: [
                      for (final item
                          in state.templates?.templates ??
                              const <StoredPrintTemplate>[])
                        AppChipOption(
                          value: item,
                          label:
                              BuiltInPrintTemplates.nameKey(
                                item.template,
                              )?.tr(context: context) ??
                              item.template.name,
                        ),
                    ],
                    selected: {?template},
                    multiple: false,
                    onChanged: (s) {
                      if (s.isNotEmpty) cubit.selectTemplate(s.first);
                    },
                  ),
                  if (role != null)
                    FutureBuilder<PrinterRoleSettings?>(
                      future: cubit.service.settingsForRole(role),
                      builder: (context, snapshot) {
                        final settings =
                            snapshot.data ?? const PrinterRoleSettings();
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
                  AppButtonGroup(
                    buttons: [
                      AppButton(
                        K.settings,
                        variant: AppButtonVariant.outlined,
                        onPressed: () {
                          _dismiss(context);
                          this.context.push(PrintRoutes.settings.path);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _printFieldOptions(context, state, prices),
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
              if (issue.reason == PrintLayoutIssueReason.printerHeadTooNarrow)
                AppText.raw(
                  K.printerHeadTooNarrow.tr(
                    context: context,
                    namedArgs: {
                      'page': issue.pageWidthDots.toString(),
                      'head': issue.headWidthDots.toString(),
                    },
                  ),
                )
              else if (issue.reason ==
                  PrintLayoutIssueReason.brandLogoUnavailable)
                const AppText(K.brandLogoUnavailable)
              else if (issue.reason != PrintLayoutIssueReason.compositionIssue)
                _issue(
                  context,
                  issue.blocking ? K.layout : K.warning,
                  state.sourceId(issue.sourceRecordIndex),
                ),
            if (outcome != null) AppText(printOutcomeMessage(outcome)),
          ],
        ),
      ),
    );
    final footer = Padding(
      padding: context.ui.padding.all(AppSpacing.md),
      child: AppButtonGroup(
        buttons: [
          if (outcome case Failed(failedPageIndex: final page?))
            AppButton.raw(
              K.retryPage.tr(
                context: context,
                namedArgs: {'page': '${page + 1}'},
              ),
              variant: AppButtonVariant.outlined,
              onPressed: state.canPrint
                  ? () => cubit.send(startPage: page)
                  : null,
            ),
          if (readyCount > 0 && readyCount < _selected.length)
            AppButton(
              K.printReady,
              variant: AppButtonVariant.outlined,
              onPressed: state.canPrintReady
                  ? () => cubit.sendReadyOnly()
                  : null,
            ),
          if (canSave && template != null)
            AppButton(
              K.save,
              variant: AppButtonVariant.outlined,
              onPressed: state.sending
                  ? null
                  : () => _saveDialog(context, template),
            ),
          AppButton.raw(
            K.printCount.tr(
              context: context,
              namedArgs: {
                'count':
                    '${_selected.fold<int>(0, (total, id) => total + (state.copies[id] ?? 1))}',
              },
            ),
            isLoading: state.sending,
            onPressed: state.canPrint ? () => cubit.send() : null,
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [body, footer],
          );
        }
        return Column(
          children: [
            Expanded(child: body),
            footer,
          ],
        );
      },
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
        final tab = switch (key) {
          K.noBarcode => SalesUnitsTab.barcode,
          K.noPrice || K.unavailable || K.rate => SalesUnitsTab.price,
          _ => SalesUnitsTab.print,
        };
        _dismiss(context);
        scope.salesUnitsViewController
          ?..setTab(
            tab,
            canViewCosts: sl<AccessCubit>().can(const Permission('costs.view')),
          )
          ..clearFilters()
          ..setSearch(row.sku)
          ..openVariantDetails('id:${row.variantId}');
      },
    );
  }

  Future<void> _saveDialog(
    BuildContext context,
    StoredPrintTemplate template,
  ) async {
    if (!sl<AccessCubit>().can(const Permission('print.templates.manage'))) {
      return;
    }
    _name.clear();
    final name = await showAppFormDialog<String>(
      context,
      (dialogContext) => StatefulBuilder(
        builder: (context, update) => AppFormDialog(
          titleKey: K.save,
          saveLabelKey: K.save,
          dirty: _name.text.trim().isNotEmpty,
          saveEnabled: _name.text.trim().isNotEmpty,
          onSave: () async => Navigator.pop(dialogContext, _name.text.trim()),
          child: AppTextField(
            controller: _name,
            labelKey: K.copyName,
            onChanged: (_) => update(() {}),
          ),
        ),
      ),
    );
    if (name != null && mounted) {
      await cubit.save(template, name, duplicate: false);
    }
  }
}
