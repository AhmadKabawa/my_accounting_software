import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/badge_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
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
  const SalesDetailPage({super.key, required this.id, this.returns = false, this.printOnOpen = false});
  final int id;
  final bool returns;
  final bool printOnOpen;

  @override
  State<SalesDetailPage> createState() => _SalesDetailPageState();
}

class _SalesDetailPageState extends State<SalesDetailPage> {
  late Future<Either<Failure, SalesHistoryDocument>> _document = _load();

  Future<Either<Failure, SalesHistoryDocument>> _load() =>
      sl<SalesRepository>().document(widget.id, returns: widget.returns);

  @override
  void didUpdateWidget(covariant SalesDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id || widget.returns != oldWidget.returns) _document = _load();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.returns ? SalesKeys.returnDocument : SalesKeys.invoice;
    final breadcrumb = AppBreadcrumb(items: [
      AppBreadcrumbItem(label: SalesKeys.sales, onTap: () => context.go(SalesRoutes.list)),
      AppBreadcrumbItem(label: title),
    ]);
    return FutureBuilder(
      future: _document,
      builder: (context, snapshot) {
        final result = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting || result == null) {
          return DetailPageTemplate(titleKey: title, sections: const [],
            breadcrumb: breadcrumb, state: AppPageState.loading);
        }
        return result.fold(
          (failure) => DetailPageTemplate(titleKey: title, sections: const [],
            breadcrumb: breadcrumb, state: AppPageState.error, errorKey: failure.messageKey,
            onRetry: failure is PermissionFailure || failure is NotFoundFailure
                ? null : () => setState(() => _document = _load())),
          (document) {
            final row = document.row;
            final allReturned = document.lines.isNotEmpty &&
                document.lines.every((line) => line.returned == line.quantity);
            final canReturn = document.canReturn && !allReturned && document.lines.isNotEmpty;
            return DetailPageTemplate(
              titleKey: title, breadcrumb: breadcrumb,
              detailHeader: AppDetailHeader(
                titleKey: title, identity: AppText.raw(row.number, type: AppTextType.docCode),
                status: Wrap(spacing: context.ui.spacing.sm, runSpacing: context.ui.spacing.xs, children: [
                  const AppBadge(label: BadgeKeys.posted), saleBadge(row),
                  if (!widget.returns && row.hasReturn) const AppBadge(label: SalesKeys.hasReturn),
                ]),
                amount: saleAmount(row, prominent: true),
                actions: [
                  if (!widget.returns)
                    AppButton(SalesKeys.newReturn, onPressed: canReturn ? () async {
                      await context.push(SalesRoutes.createReturn(widget.id));
                      if (mounted) setState(() => _document = _load());
                    } : null),
                ],
              ),
              sections: [
                if (!widget.returns && !canReturn)
                  AppPageSection(children: [AppText(allReturned || document.lines.isEmpty
                      ? SalesKeys.noRemaining : ErrorKeys.permission)]),
                ...salesDetailSections(context,document,returns: widget.returns),
              ],
            );
          },
        );
      },
    );
  }
}
