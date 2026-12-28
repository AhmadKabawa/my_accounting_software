import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../domain/purchase_return_repository.dart';
import '../../domain/purchase_return.dart';
import '../../domain/return_access.dart';
import '../routing/returns_routes.dart';
import 'return_values.dart';

class InvoiceReturnsSection extends StatefulWidget {
  const InvoiceReturnsSection({
    super.key,
    required this.repository,
    required this.invoice,
    required this.access,
  });
  final PurchaseReturnRepository repository;
  final int invoice;
  final ReturnAccess access;

  @override
  State<InvoiceReturnsSection> createState() => _InvoiceReturnsSectionState();
}

class _InvoiceReturnsSectionState extends State<InvoiceReturnsSection> {
  late Future<List<PurchaseReturn>> _rows = _load();

  Future<List<PurchaseReturn>> _load() =>
      widget.repository.forInvoice(widget.invoice, widget.access);
  void _reload() => setState(() => _rows = _load());

  @override
  void didUpdateWidget(covariant InvoiceReturnsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.invoice != oldWidget.invoice ||
        widget.access.snapshot != oldWidget.access.snapshot)
      _rows = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<PurchaseReturn>>(
    future: _rows,
    builder: (context, snapshot) => AppPageSection(
      titleKey: ReturnKeys.title,
      children: [
        if (snapshot.connectionState == ConnectionState.waiting)
          const AppSkeleton.line()
        else if (snapshot.hasError) ...[
          const InlineBanner(
            messageKey: ErrorKeys.server,
            variant: InlineBannerVariant.error,
          ),
          AppButton(CommonKeys.retry, onPressed: _reload),
        ] else if (snapshot.data?.isEmpty ?? true)
          const AppText(ReturnKeys.empty)
        else
          for (final row in snapshot.data!)
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                AppText.raw(row.number),
                returnStatus(row.status),
                AppButton(
                  ReturnKeys.details,
                  variant: AppButtonVariant.outlined,
                  onPressed: () async {
                    await context.push(ReturnsRoutes.detailPath(row.id));
                    if (mounted) _reload();
                  },
                ),
              ],
            ),
      ],
    ).build(),
  );
}
