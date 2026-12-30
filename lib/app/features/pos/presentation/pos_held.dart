import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_held_card.dart';
import 'pos_widgets.dart';

class PosHeld extends StatefulWidget {
  const PosHeld({super.key, required this.controller});
  final PosController controller;
  @override
  State<PosHeld> createState() => _PosHeldState();
}

class _PosHeldState extends State<PosHeld> {
  PosController get c => widget.controller;
  List<PosHeldDraft> rows = [];
  bool busy = true;
  bool choosingPrice = false;
  bool failed = false;
  bool newestFirst = true;
  final search = TextEditingController();
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final result = await c.repo.heldDrafts(c.session!);
      if (mounted) setState(() => rows = result);
    } catch (e) {
      c.report(e);
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool _canResumeIn(int session) =>
      mounted &&
      !c.isClosed &&
      c.session == session &&
      c.access.state.isReady &&
      c.shift?.cashierUserId == c.access.state.snapshot?.userId &&
      c.allowed &&
      c.editable;

  Future<void> _resume(PosHeldDraft row) async {
    final session = c.session;
    if (busy || session == null || !_canResumeIn(session)) return;
    if (c.basket!.lines.isNotEmpty) {
      c.notice = PosKeys.basketMustBeHeldOrCleared;
      c.changed();
      return;
    }
    setState(() => busy = true);
    try {
      final warnings = await c.repo.heldDraftPriceWarnings(session, row.uuid);
      if (!_canResumeIn(session)) return;
      bool refresh = false;
      if (warnings.isNotEmpty) {
        setState(() => choosingPrice = true);
        final choice = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const AppText(PosKeys.priceChanged),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  for (final warning in warnings) ...[
                    if (warning.productName case final name?)
                      AppText.raw(name)
                    else
                      const AppText(PosKeys.unknownProduct),
                    const AppText(PosKeys.oldPrice),
                    posMoney(c, warning.lockedPrice),
                    const AppText(PosKeys.newPrice),
                    if (warning.currentPrice case final price?)
                      posMoney(c, price)
                    else
                      const AppText(PosKeys.noPrice),
                  ],
                ],
              ),
            ),
            actions: [
              AppButton(
                PosKeys.cancel,
                onPressed: () => Navigator.pop(context),
              ),
              AppButton(
                PosKeys.resume,
                onPressed: () => Navigator.pop(context, false),
                variant: AppButtonVariant.outlined,
              ),
              AppButton(
                PosKeys.refreshPrices,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        );
        if (choice == null || !_canResumeIn(session)) return;
        setState(() => choosingPrice = false);
        refresh = choice;
      }
      if (!_canResumeIn(session)) return;
      await c.resumeHeld(row.uuid, refresh: refresh, invoiceNumber: row.invoiceNumber);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (_canResumeIn(session)) c.report(e);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          choosingPrice = false;
        });
      }
    }
  }

  List<PosHeldDraft> get visibleRows {
    final filtered = rows
        .where(
          (row) => '${row.customerName ?? ''} ${row.invoiceNumber}'
              .toLowerCase()
              .contains(search.text.toLowerCase()),
        )
        .toList();
    filtered.sort((a, b) {
      final first = a.updatedAt;
      final second = b.updatedAt;
      if (first == null || second == null) return 0;
      return newestFirst ? second.compareTo(first) : first.compareTo(second);
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Row(
      children: [
        const AppIcon(
          AppIcons.block,
          size: AppIconSize.md,
          tone: AppIconTone.primary,
        ),
        SizedBox(width: context.ui.spacing.sm),
        const AppText(PosKeys.held, type: AppTextType.titleLarge),
      ],
    ),
    content: SizedBox(
      width: AppComponentSize.transactionDialogWidth.of(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineBanner(
            messageKey: PosKeys.heldNotice,
            variant: InlineBannerVariant.info,
            selectable: false,
          ),
          context.ui.spacing.gap(AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.sm,
            children: [
              SizedBox(
                width: AppComponentSize.searchFieldWidth.of(context),
                child: AppTextField(
                  controller: search,
                  labelKey: PosKeys.search,
                  prefixIcon: AppIcons.search,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              AppButton(
                newestFirst ? PosKeys.newerFirst : PosKeys.olderFirst,
                icon: AppIcons.sort,
                onPressed: () => setState(() => newestFirst = !newestFirst),
                variant: AppButtonVariant.outlined,
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.sm),
          if (busy && !choosingPrice)
            const Center(child: AppLoadingIndicator()),
          if (failed)
            AppEmptyState(
              icon: AppIcons.error,
              titleKey: PosKeys.error,
              descriptionKey: PosKeys.heldLoadFailed,
              compact: true,
              action: AppButton(
                PosKeys.retry,
                onPressed: _load,
                icon: AppIcons.refresh,
              ),
            ),
          if (!busy && !failed && visibleRows.isEmpty)
            const AppEmptyState(
              icon: AppIcons.sale,
              titleKey: PosKeys.heldEmpty,
              descriptionKey: PosKeys.heldNotice,
              compact: true,
            ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: visibleRows.length,
              separatorBuilder: (_, _) => context.ui.spacing.gap(AppSpacing.sm),
              itemBuilder: (context, index) {
                final row = visibleRows[index];
                return PosHeldCard(
                  controller: c,
                  row: row,
                  busy: busy,
                  onResume: () => _resume(row),
                  onDelete: () => _deleteHeld(row),
                );
              },
            ),
          ),
          PosNotice(controller: c),
        ],
      ),
    ),
    actions: [
      AppButton(
        PosKeys.cancel,
        icon: AppIcons.back,
        onPressed: busy ? null : () => Navigator.pop(context),
        variant: AppButtonVariant.outlined,
      ),
    ],
  );

  Future<void> _deleteHeld(PosHeldDraft row) async {
    if (!await posConfirm(context, PosKeys.deleteHeld)) return;
    setState(() => busy = true);
    try {
      await c.repo.discard(c.session!, row.uuid);
      await _load();
    } catch (e) {
      c.report(e);
      if (mounted) setState(() => busy = false);
    }
  }
}
