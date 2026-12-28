import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/export/export_file.dart';
import 'package:accounting_software/app/core/platform/export/xlsx_report_encoder.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'statement_export_sheet.dart';
import 'statement_keys.dart';
import 'statement_list_cubit.dart';
import 'statement_pdf.dart';

enum _Format {
  pdf(StatementKeys.exportPdf, 'application/pdf'),
  xlsx(
    StatementKeys.exportXlsx,
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );

  const _Format(this.label, this.mimeType);
  final StatementKeys label;
  final String mimeType;
}

class StatementExportActions extends StatefulWidget {
  const StatementExportActions({super.key, required this.cubit});
  final StatementListCubit cubit;

  @override
  State<StatementExportActions> createState() => _StatementExportActionsState();
}

class _StatementExportActionsState extends State<StatementExportActions> {
  _Format? _busy;
  AppKey? _error;

  Future<void> _save(_Format format) async {
    final cubit = widget.cubit;
    final data = cubit.exportData();
    if (_busy != null || data == null) return;
    final scope = cubit.access.state.snapshot;
    final sheet = StatementExportSheet(context, data);
    setState(() {
      _busy = format;
      _error = null;
    });
    try {
      final bytes = switch (format) {
        _Format.pdf => await sl<PrintDocumentService>().exportPdf(
          composeStatementPdf(sheet),
        ),
        _Format.xlsx => encodeXlsxReport(
          rightToLeft: sheet.rtl,
          rows: sheet.workbookRows,
        ),
      };
      if (!mounted || cubit.isClosed) return;
      if (!cubit.canRead ||
          scope != cubit.access.state.snapshot ||
          !data.matches(cubit.state.query)) {
        setState(() => _error = StatementKeys.exportScopeChanged);
        return;
      }
      await saveExportFile(
        name: 'statement-${data.party.id}-${data.currency.code}.${format.name}',
        bytes: bytes,
        extension: format.name,
        mimeType: format.mimeType,
      );
    } on Object {
      if (mounted) setState(() => _error = StatementKeys.exportFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.sm,
    children: [
      Wrap(
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.xs,
        children: [
          for (final format in _Format.values)
            AppButton(
              format.label,
              variant: AppButtonVariant.outlined,
              isLoading: _busy == format,
              onPressed: _busy == null && widget.cubit.canExport
                  ? () => _save(format)
                  : null,
            ),
        ],
      ),
      if (_error case final error?)
        InlineBanner(messageKey: error, variant: InlineBannerVariant.error),
    ],
  );
}
