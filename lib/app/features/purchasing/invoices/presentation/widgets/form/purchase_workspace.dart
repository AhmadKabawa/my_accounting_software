import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/tokens/app_motion.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';
import '../../cubit/purchase_invoice_form_state.dart';
import '../../localization/purchase_entry_keys.dart';

/// Keep all form controls mounted while jumping between invoice sections.
class PurchaseWorkspace extends StatefulWidget {
  const PurchaseWorkspace({
    super.key,
    required this.header,
    required this.catalog,
    required this.lines,
    required this.footer,
    required this.invoiceFields,
    required this.state,
  });

  final Widget header, catalog, lines, footer, invoiceFields;
  final PurchaseInvoiceFormReady state;

  @override
  State<PurchaseWorkspace> createState() => _PurchaseWorkspaceState();
}

class _PurchaseWorkspaceState extends State<PurchaseWorkspace> {
  final _catalog = GlobalKey();
  final _lines = GlobalKey();
  final _details = GlobalKey();

  Widget _jump(PurchaseEntryKeys label, GlobalKey section) => AppButton(
    label,
    size: AppButtonSize.small,
    variant: AppButtonVariant.outlined,
    onPressed: () {
      final target = section.currentContext;
      if (target == null) return;
      FocusScope.of(context).unfocus();
      Scrollable.ensureVisible(
        target,
        duration: AppMotion.duration(context, AppMotionDuration.base),
      );
    },
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= PosLayout.wideBreakpoint;
      final state = widget.state;
      final catalog = KeyedSubtree(key: _catalog, child: widget.catalog);
      final links = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: context.ui.spacing.xs,
          children: [
            if (!wide) _jump(PurchaseEntryKeys.productsSection, _catalog),
            _jump(PurchaseEntryKeys.basket, _lines),
            _jump(PurchaseEntryKeys.headerSection, _details),
          ],
        ),
      );
      final document = SingleChildScrollView(
        primary: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.md,
          children: [
            if (!wide) catalog,
            KeyedSubtree(key: _lines, child: widget.lines),
            KeyedSubtree(key: _details, child: widget.invoiceFields),
            if (!state.canSave && !state.saving && !state.blocked)
              const InlineBanner(messageKey: PurchaseEntryKeys.incompleteForm),
          ],
        ),
      );
      return PosLayout(
        header: widget.header,
        cart: wide
            ? SingleChildScrollView(primary: false, child: catalog)
            : document,
        cartHeader: wide ? null : links,
        summary: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.messageKey case final message?)
              InlineBanner(messageKey: message, variant: InlineBannerVariant.error),
            widget.footer,
          ],
        ),
        settlementDetails: wide
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: context.ui.spacing.sm,
                children: [links, Expanded(child: document)],
              )
            : null,
      );
    },
  );
}
