import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/export/xlsx_report_encoder.dart';
import '../domain/party_statement.dart';
import '../domain/statement_export_data.dart';
import 'statement_keys.dart';

/// A localized report shared by the PDF and the XLSX writer.
final class StatementExportSheet {
  StatementExportSheet(BuildContext context, StatementExportData data)
    : rtl = Directionality.of(context) == TextDirection.rtl,
      title = StatementKeys.title.tr(context: context),
      empty =
          (data.totals.movements.isEmpty
                  ? StatementKeys.empty
                  : StatementKeys.noResults)
              .tr(context: context),
      totalsTitle = StatementKeys.fullPeriodTotals.tr(context: context),
      metadata = _metadata(context, data),
      headers = [
        for (final key in [
          StatementKeys.date,
          StatementKeys.type,
          StatementKeys.document,
          StatementKeys.debit,
          StatementKeys.credit,
          if (data.query.showRunning) StatementKeys.running,
        ])
          key.tr(context: context),
      ],
      rows = [
        for (final row in data.rows)
          [
            ReportCell.text(DateOnly.format(context, row.entry.date)),
            ReportCell.text(
              StatementKeys.entryType(row.entry.type).tr(context: context),
            ),
            ReportCell.text(
              row.entry.documentNumber ??
                  CommonKeys.noValue.tr(context: context),
            ),
            _amount(row.entry.debit, data.currency),
            _amount(row.entry.credit, data.currency),
            if (data.query.showRunning) _amount(row.running, data.currency),
          ],
      ],
      totals = [
        for (final (label, value) in [
          (StatementKeys.opening, data.totals.opening),
          (StatementKeys.totalDebit, data.totals.debit),
          (StatementKeys.totalCredit, data.totals.credit),
          (StatementKeys.closing, data.totals.closing),
        ])
          (label.tr(context: context), _amount(value, data.currency)),
      ];

  final bool rtl;
  final String title, empty, totalsTitle;
  final List<(String, String)> metadata;
  final List<String> headers;
  final List<List<ReportCell>> rows;
  final List<(String, ReportCell)> totals;

  Iterable<List<ReportCell>> get workbookRows sync* {
    for (final (key, value) in metadata) {
      yield [ReportCell.text(key), ReportCell.text(value)];
    }
    yield const [];
    yield headers.map(ReportCell.text).toList(growable: false);
    yield* rows;
    if (rows.isEmpty) yield [ReportCell.text(empty)];
    yield const [];
    yield [ReportCell.text(totalsTitle)];
    for (final (label, value) in totals) {
      yield [ReportCell.text(label), value];
    }
  }

  static ReportCell _amount(Money money, StatementCurrency currency) =>
      ReportCell.number(
        AmountFormatter.format(money, currency: currency.display),
        money.amount,
      );

  static List<(String, String)> _metadata(
    BuildContext context,
    StatementExportData data,
  ) {
    final query = data.query;
    String tr(AppKey key) => key.tr(context: context);
    return [
      (tr(StatementKeys.title), data.party.name),
      (tr(StatementKeys.exportCurrency), data.currency.code),
      (
        tr(StatementKeys.period),
        '${DateOnly.format(context, query.period.start)} – ${DateOnly.format(context, query.period.through)}',
      ),
      if (query.search.trim().isNotEmpty)
        (tr(StatementKeys.search), query.search.trim()),
      if (query.type case final type?)
        (tr(StatementKeys.type), tr(StatementKeys.entryType(type))),
      (
        tr(StatementKeys.exportOrder),
        [
          tr(
            query.sort == StatementSort.date
                ? StatementKeys.date
                : StatementKeys.amount,
          ),
          tr(
            query.ascending
                ? StatementKeys.exportAscending
                : StatementKeys.exportDescending,
          ),
        ].join(' · '),
      ),
    ];
  }
}
