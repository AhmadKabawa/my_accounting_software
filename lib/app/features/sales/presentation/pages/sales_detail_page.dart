import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/badge_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/sales/presentation/sales_receipt.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_detail_sections.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_values.dart';

class SalesDetailPage extends StatefulWidget {
  const SalesDetailPage({
    super.key,
    required this.id,
    this.returns = false,
    this.printOnOpen = false,
    this.originalPrint = false,
  });
  final int id;
  final bool returns;
  final bool printOnOpen;
  final bool originalPrint;

  @override
  State<SalesDetailPage> createState() => _SalesDetailPageState();
}

class _SalesDetailPageState extends State<SalesDetailPage> {
  late Future<Either<Failure, SalesHistoryDocument>> _document = _load();
  bool _requestedPrint = false;
  bool _printing = false;

  Future<void> _print(
    SalesHistoryDocument document, {
    bool pdf = false,
    bool copy = true,
  }) async {
    if (_printing) return;
    setState(() => _printing = true);
    try {
      final receipt = sl<SalesReceipt>();
      final composed = SalesReceipt.compose(context, document, copy: copy);
      final bool accepted;
      if (pdf) {
        accepted = await receipt.openPdf(composed);
      } else {
        final outcome = await receipt.print(composed);
        accepted =
            outcome is Sent || outcome is DialogOpened || outcome is Cancelled;
      }
      if (!accepted && mounted && !pdf) _printError();
    } on Object {
      if (mounted) _printError();
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  void _printError() =>
      sl<FlashMessages>().post(SalesKeys.printError, MessageType.error);

  Future<Either<Failure, SalesHistoryDocument>> _load() =>
      sl<SalesRepository>().document(widget.id, returns: widget.returns);

  @override
  void didUpdateWidget(covariant SalesDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id || widget.returns != oldWidget.returns)
      _document = _load();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.returns ? SalesKeys.returnDocument : SalesKeys.invoice;
    final breadcrumb = AppBreadcrumb(
      items: [
        AppBreadcrumbItem(
          label: SalesKeys.sales,
          onTap: () => SalesRoutes.backToHistory(context),
        ),
        AppBreadcrumbItem(label: title),
      ],
    );
    return FutureBuilder(
      future: _document,
      builder: (context, snapshot) {
        final result = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting ||
            result == null) {
          return DetailPageTemplate(
            titleKey: title,
            sections: const [],
            breadcrumb: breadcrumb,
            state: AppPageState.loading,
          );
        }
        return result.fold(
          (failure) => DetailPageTemplate(
            titleKey: title,
            sections: const [],
            breadcrumb: breadcrumb,
            state: AppPageState.error,
            errorKey: failure.messageKey,
            onRetry: failure is PermissionFailure || failure is NotFoundFailure
                ? null
                : () => setState(() => _document = _load()),
          ),
          (document) {
            if (widget.printOnOpen && !_requestedPrint) {
              _requestedPrint = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _print(document, copy: !widget.originalPrint);
              });
            }
            final row = document.row;
            final allReturned =
                document.lines.isNotEmpty &&
                document.lines.every((line) => line.returned == line.quantity);
            final canReturn =
                document.canReturn && !allReturned && document.lines.isNotEmpty;
            return DetailPageTemplate(
              titleKey: title,
              breadcrumb: breadcrumb,
              detailHeader: AppDetailHeader(
                titleKey: title,
                identity: AppText.raw(row.number, type: AppTextType.docCode),
                status: Wrap(
                  spacing: context.ui.spacing.sm,
                  runSpacing: context.ui.spacing.xs,
                  children: [
                    const AppBadge(label: BadgeKeys.posted),
                    saleBadge(row),
                    if (!widget.returns && row.hasReturn)
                      const AppBadge(label: SalesKeys.hasReturn),
                  ],
                ),
                amount: saleAmount(row, prominent: true),
                actions: [
                  AppButton(
                    SalesKeys.reprint,
                    onPressed: _printing ? null : () => _print(document),
                    isLoading: _printing,
                    variant: AppButtonVariant.outlined,
                  ),
                  AppButton(
                    SalesKeys.openPdf,
                    onPressed: _printing
                        ? null
                        : () => _print(document, pdf: true),
                    variant: AppButtonVariant.outlined,
                  ),
                  if (!widget.returns)
                    AppButton(
                      SalesKeys.newReturn,
                      onPressed: canReturn
                          ? () async {
                              await SalesRoutes.push(
                                context,
                                SalesRoutes.createReturn(widget.id),
                              );
                              if (mounted) setState(() => _document = _load());
                            }
                          : null,
                    ),
                ],
              ),
              sections: [
                if (!widget.returns && !canReturn)
                  AppPageSection(
                    children: [
                      AppText(
                        allReturned || document.lines.isEmpty
                            ? SalesKeys.noRemaining
                            : ErrorKeys.permission,
                      ),
                    ],
                  ),
                ...salesDetailSections(
                  context,
                  document,
                  returns: widget.returns,
                ),
              ],
            );
          },
        );
      },
    );
  }
}
