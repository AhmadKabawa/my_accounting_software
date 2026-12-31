import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import '../domain/pos_portal_models.dart';
import 'localization/pos_floor_keys.dart';
import 'pos_controller.dart';
import 'pos_floor_cubit.dart';
import 'pos_floor_return.dart';
import 'pos_widgets.dart';

Future<void> reviewFloorOrder(
  BuildContext context,
  PosPortalInboxRow row,
  PosFloorCubit cubit,
) async {
  final c = cubit.controller;
  if (!c.floorReady || cubit.reviewing) return;
  cubit.reviewing = true;
  try {
    final result = await showAppFormDialog<PosFloorKeys>(
      context,
      (_) => BlocBuilder<AccessCubit, AccessState>(
        bloc: c.access,
        builder: (context, _) => AppDetailsPanel(
          titleKey: PosFloorKeys.orders,
          closeLabelKey: PosKeys.cancel,
          onClose: () => Navigator.pop(context),
          flexibleBody: true,
          child: SingleChildScrollView(
            child: c.floorAllowed
                ? FloorSummary(row)
                : const AppText(PosFloorKeys.scope),
          ),
          footer: c.floorAllowed
              ? Wrap(
                  spacing: context.ui.spacing.sm,
                  runSpacing: context.ui.spacing.xs,
                  children: [
                    if (row.status == PosPortalCartStatus.sent)
                      AppButton(
                        PosFloorKeys.claim,
                        onPressed: () =>
                            Navigator.pop(context, PosFloorKeys.claim),
                      ),
                    if (row.claimedByMe && row.claimedSaleUuid != null) ...[
                      AppButton(
                        PosFloorKeys.resume,
                        onPressed: () =>
                            Navigator.pop(context, PosFloorKeys.resume),
                      ),
                      AppButton(
                        PosFloorKeys.release,
                        variant: AppButtonVariant.outlined,
                        onPressed: () =>
                            Navigator.pop(context, PosFloorKeys.release),
                      ),
                      AppButton(
                        PosFloorKeys.sendBack,
                        variant: AppButtonVariant.outlined,
                        onPressed: () =>
                            Navigator.pop(context, PosFloorKeys.sendBack),
                      ),
                    ],
                  ],
                )
              : null,
        ),
      ),
    );
    if (result == null || !context.mounted || !c.floorReady) return;
    if (result == PosFloorKeys.sendBack) {
      await returnFloorOrder(context, c, row);
    } else if (result == PosFloorKeys.release) {
      if (await posConfirm(context, PosFloorKeys.confirm) && context.mounted)
        await c.relinquishFloorOrder(row);
    } else {
      var accepted = false;
      final done = await c.openFloorOrder(row, (claim, variants) async {
        if (!context.mounted || !c.floorAllowed) return false;
        accepted = await _review(context, c, claim, variants) == true;
        return accepted;
      });
      if (done && accepted && context.mounted) {
        Navigator.pop(context, true);
        return;
      }
    }
    if (context.mounted && c.notice != null && c.floorAllowed) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const AppText(PosFloorKeys.orders),
          content: AppText(c.notice ?? PosKeys.error),
          actions: [
            AppButton(PosKeys.confirm, onPressed: () => Navigator.pop(context)),
          ],
        ),
      );
    }
  } finally {
    cubit.reviewing = false;
    await cubit.refresh();
  }
}

class FloorSummary extends StatelessWidget {
  const FloorSummary(this.row, {super.key});
  final PosPortalInboxRow row;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.xs,
    children: [
      AppText.raw(
        PosFloorKeys.order.tr(
          context: context,
          namedArgs: {'number': row.orderNo.toString()},
        ),
        type: AppTextType.titleMedium,
      ),
      FloorStatus(row),
      const AppText(PosFloorKeys.staff),
      AppText.raw(row.createdByName),
      if (row.customerName case final name?) ...[
        const AppText(PosFloorKeys.customer),
        AppText.raw(name),
      ],
      AppText.raw(
        PosFloorKeys.summary.tr(
          context: context,
          namedArgs: {
            'lines': row.lineCount.toString(),
            'pieces': row.pieceCount.toString(),
          },
        ),
      ),
      const AppText(PosFloorKeys.sentAt),
      AppDateText(value: row.sentAt),
      const AppText(PosFloorKeys.expires),
      AppDateText(value: row.expiresAt),
    ],
  );
}

class FloorStatus extends StatelessWidget {
  const FloorStatus(this.row, {super.key});
  final PosPortalInboxRow row;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: context.ui.spacing.xs,
    runSpacing: context.ui.spacing.xs,
    children: [
      AppBadge(
        label: row.claimedByMe ? PosFloorKeys.claimed : PosFloorKeys.sent,
        tone: AppBadgeTone.neutral,
      ),
      if (row.availabilityWarning) const AppText(PosFloorKeys.stock),
      if (row.priceChanged != false)
        AppText(
          row.priceChanged == true
              ? PosFloorKeys.changed
              : PosFloorKeys.unknownPrice,
        ),
    ],
  );
}

Future<bool?> _review(
  BuildContext context,
  PosController c,
  PosPortalClaim claim,
  Map<int, PosVariant> variants,
) => showAppFormDialog<bool>(
  context,
  (_) => BlocBuilder<AccessCubit, AccessState>(
    bloc: c.access,
    builder: (context, _) => AppDetailsPanel(
      titleKey: PosFloorKeys.orders,
      closeLabelKey: PosKeys.cancel,
      onClose: () => Navigator.pop(context, false),
      flexibleBody: true,
      child: !c.floorAllowed
          ? const AppText(PosFloorKeys.scope)
          : ListView(
              shrinkWrap: true,
              children: [
                if (claim.customerName case final customer?)
                  AppText.raw(customer),
                if (claim.note case final note?) AppText.raw(note),
                for (final line in claim.items)
                  AppCard(child: FloorLine(c, line, variants[line.variantId])),
              ],
            ),
      footer: AppButton(
        PosFloorKeys.openTab,
        onPressed:
            c.floorAllowed &&
                claim.items.every(
                  (line) => variants.containsKey(line.variantId),
                )
            ? () => Navigator.pop(context, true)
            : null,
      ),
    ),
  ),
);

class FloorLine extends StatelessWidget {
  const FloorLine(this.c, this.line, this.variant, {super.key});
  final PosController c;
  final PosPortalClaimLine line;
  final PosVariant? variant;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (variant?.title case final title?) AppText.raw(title),
      AppText.raw(
        PosFloorKeys.variant.tr(
          context: context,
          namedArgs: {
            'id': line.variantId.toString(),
            'qty': line.quantity.toString(),
          },
        ),
      ),
      if (variant == null) const AppText(PosFloorKeys.unavailable),
      if (line.availabilityWarning ||
          (variant != null && variant!.available < line.quantity))
        const AppText(PosFloorKeys.stock),
      if (line.otherWarehouseHasStock) const AppText(PosFloorKeys.otherStock),
      if (line.priceCompare == PosPortalPriceCompare.noRate)
        const AppText(PosFloorKeys.noRate)
      else if (line.priceCompare == PosPortalPriceCompare.noPrice)
        const AppText(PosFloorKeys.noPrice)
      else ...[
        if (line.priceCompare == PosPortalPriceCompare.converted)
          const AppText(PosFloorKeys.converted),
        if (line.priceChanged == true) const AppText(PosFloorKeys.changed),
        if (line.priceChanged == null) const AppText(PosFloorKeys.unknownPrice),
      ],
      if (line.seenUnitPrice case final seen?) ...[
        const AppText(PosKeys.oldPrice),
        if (c.currencies.containsKey(seen.currencyId))
          posMoney(c, seen)
        else
          const AppText(PosKeys.unknownCurrency),
      ],
      if (variant?.price case final current?) ...[
        const AppText(PosKeys.newPrice),
        posMoney(c, current),
      ],
    ],
  );
}
