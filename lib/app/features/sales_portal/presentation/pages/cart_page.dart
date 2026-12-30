import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../cart/portal_cart_actions.dart';
import '../cart/portal_cart_cubit.dart';
import '../widgets/order_time.dart';
import '../cart/portal_cart_state.dart';
import '../dialogs/customer_picker.dart';
import '../localization/portal_cart_keys.dart';
import '../localization/portal_keys.dart';
import '../routing/portal_cart_routes.dart';
import '../routing/sales_portal_routes.dart';
import '../widgets/portal_cart_line.dart';

class PortalCartPage extends StatelessWidget {
  const PortalCartPage({super.key, required this.cart, this.panel = false});
  final PortalCartCubit cart;
  final bool panel;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PortalCartCubit, PortalCartState>(
    bloc: cart,
    builder: (context, s) {
      void back() => context.go(PortalRoutes.catalog.path);
      final order = s.server;
      final actions = Wrap(
        spacing: context.ui.spacing.sm,
        children: [
          AppButton(
            PortalCartKeys.orders,
            variant: AppButtonVariant.text,
            onPressed: s.busy
                ? null
                : () => context.go(PortalCartRoutes.orders.path),
          ),
          AppButton(
            PortalCartKeys.newCart,
            variant: AppButtonVariant.text,
            onPressed: s.busy
                ? null
                : () async {
                    if (await confirmCartChange(context, cart) &&
                        context.mounted) {
                      cart.reset();
                      back();
                    }
                  },
          ),
        ],
      );
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (!panel)
            AppPageHeader(
              titleKey: PortalCartKeys.cart,
              breadcrumb: AppBreadcrumb(
                items: [
                  AppBreadcrumbItem(label: PortalKeys.catalog, onTap: back),
                  const AppBreadcrumbItem(label: PortalCartKeys.cart),
                ],
              ),
            ),
          actions,
          if (s.busy) const AppText(CommonKeys.loading),
          if (s.error case final error?)
            InlineBanner(messageKey: error, variant: InlineBannerVariant.error),
          if (s.reconcile)
            AppButton(
              PortalCartKeys.reload,
              onPressed: () async {
                if (await confirmCartChange(context, cart) && context.mounted)
                  await cart.load(s.uuid);
              },
            ),
          if (order != null) ...[
            Wrap(
              spacing: context.ui.spacing.sm,
              children: [
                if (order.orderNo case final number?) ...[
                  const AppText(PortalCartKeys.orderNo),
                  AppText.raw(
                    number.toString(),
                    type: AppTextType.headlineSmall,
                  ),
                ],
                AppBadge(label: s.status.label),
              ],
            ),
            if (order.returnReason case final reason?) AppText.raw(reason),
            if (order.sentAt case final sent?)
              Wrap(
                spacing: context.ui.spacing.xs,
                children: [
                  const AppText(PortalCartKeys.sentAt),
                  orderTime(context, sent),
                ],
              ),
            if (order.expiresAt case final expiry?)
              Wrap(
                spacing: context.ui.spacing.xs,
                children: [
                  const AppText(PortalCartKeys.expires),
                  orderTime(context, expiry),
                ],
              ),
          ],
          if (s.items.isEmpty && !s.busy && !s.reconcile) ...[
            const AppText(PortalCartKeys.empty),
            AppButton(PortalKeys.catalog, onPressed: back),
          ],
          for (final line in s.items) PortalLineCard(cart: cart, line: line),
          if (s.editable && s.items.isNotEmpty) ...[
            PortalCustomerPicker(key: ValueKey(s.uuid), cart: cart),
            _Note(key: ValueKey((s.uuid, order?.updatedAt)), cart: cart),
          ] else ...[
            if (s.customer case final customer?) AppText.raw(customer.name),
            if (s.note case final note?) AppText.raw(note),
          ],
          if (s.cancellable)
            AppButton(
              PortalCartKeys.cancelOrder,
              variant: AppButtonVariant.outlined,
              onPressed: () async {
                if (await showConfirmDialog(
                      context,
                      titleKey: PortalCartKeys.cancelOrder,
                      messageKey: PortalCartKeys.cancelPrompt,
                    ) &&
                    context.mounted &&
                    identical(cart.state, s))
                  await cart.cancel();
              },
            ),
        ],
      );
      final footer = _Footer(cart: cart);
      if (panel)
        return AppDetailsPanel(
          titleKey: PortalCartKeys.cart,
          closeLabelKey: PortalCartKeys.close,
          onClose: back,
          flexibleBody: true,
          footer: footer,
          child: SingleChildScrollView(child: content),
        );
      return Column(
        children: [
          Expanded(child: AppPageBody(child: content)),
          SafeArea(
            top: false,
            child: Padding(
              padding: context.ui.padding.all(AppSpacing.sm),
              child: footer,
            ),
          ),
        ],
      );
    },
  );
}

class _Footer extends StatelessWidget {
  const _Footer({required this.cart});
  final PortalCartCubit cart;
  @override
  Widget build(BuildContext context) {
    final s = cart.state;
    final total = s.server?.approxTotal;
    final currency = s.currency;
    return Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (s.dirty && s.items.isNotEmpty)
          const AppText(PortalCartKeys.pending)
        else if (!s.dirty &&
            total != null &&
            currency != null &&
            total.currencyId == currency.currencyId) ...[
          const AppText(PortalCartKeys.total),
          AppBatchedMoneyText.resolved(money: total, currency: currency),
        ],
        if (s.editable && s.items.isNotEmpty) ...[
          if (s.dirty)
            AppButton(
              CommonKeys.save,
              variant: AppButtonVariant.outlined,
              onPressed: cart.save,
            ),
          AppButton(
            PortalCartKeys.send,
            onPressed: () => cart.save(send: true),
          ),
        ],
      ],
    );
  }
}

class _Note extends StatefulWidget {
  const _Note({super.key, required this.cart});
  final PortalCartCubit cart;
  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  late final _controller = TextEditingController(text: widget.cart.state.note);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _controller,
    labelKey: PortalCartKeys.note,
    onChanged: widget.cart.note,
  );
}
