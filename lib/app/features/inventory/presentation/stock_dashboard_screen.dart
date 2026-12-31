import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_dashboard.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/localization/stock_report_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/inventory/presentation/stock_dashboard_cubit.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/routing/reorder_routes.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';

part 'widgets/stock_report_body.dart';
part 'widgets/stock_report_rows.dart';

typedef _K = StockReportKeys;

class StockDashboard extends StatelessWidget {
  const StockDashboard({
    super.key,
    required this.repository,
    required this.access,
    required this.uri,
  });
  final StockReader repository;
  final AccessCubit access;
  final Uri uri;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final scope = InventoryScope(state.isReady ? state.snapshot : null);
      final branch = scope.snapshot?.viewableBranches
          .where((b) => b.id == state.selectedBranchId)
          .firstOrNull;
      if (!scope.canRead || branch == null) {
        return DashboardTemplate.sections(
          titleKey: _K.title,
          child: AppText(
            state.status == AccessStatus.loading ? _K.loading : _K.denied,
          ),
        );
      }
      return _ScopedDashboard(
        key: ValueKey((scope.snapshot, branch.id, uri)),
        branch: branch,
        scope: scope,
        repository: repository,
        uri: uri,
      );
    },
  );
}

class _ScopedDashboard extends StatefulWidget {
  const _ScopedDashboard({
    super.key,
    required this.scope,
    required this.branch,
    required this.repository,
    required this.uri,
  });
  final InventoryScope scope;
  final AccessBranch branch;
  final StockReader repository;
  final Uri uri;
  @override
  State<_ScopedDashboard> createState() => _ScopedDashboardState();
}

class _ScopedDashboardState extends State<_ScopedDashboard> {
  late final params = widget.uri.queryParameters;
  late int site = int.tryParse(params['warehouse'] ?? '0') ?? -1;

  @override
  Widget build(BuildContext context) {
    final branch = widget.branch;
    final options = dashboardSites(widget.scope, branch.id);
    final selected = options
        .where((w) => site == 0 ? !centralSite(w) : w.id == site)
        .toList();
    final metric = StockMetric.values
        .where((m) => m.name == params['metric'])
        .firstOrNull;
    if ((params.containsKey('metric') &&
            (metric == null || params['branch'] != branch.id.toString())) ||
        (site != 0 && selected.isEmpty)) {
      return const DashboardTemplate.sections(
        titleKey: _K.title,
        child: AppText(_K.denied),
      );
    }
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(branch.name, type: AppTextType.titleMedium),
        if (metric == null)
          AppChipSelect<int>(
            multiple: false,
            selected: {site},
            options: [
              AppChipOption(value: 0, label: _K.all.tr(context: context)),
              for (final w in options)
                AppChipOption(
                  value: w.id,
                  label: centralSite(w)
                      ? '${_K.central.tr(context: context)} · ${w.name}'
                      : w.name,
                ),
            ],
            onChanged: (v) {
              if (v.isNotEmpty) setState(() => site = v.single);
            },
          )
        else if (site == 0)
          const AppText(_K.all)
        else
          AppText.raw(selected.single.name),
      ],
    );
    if (selected.isEmpty) {
      return DashboardTemplate.sections(
        titleKey: _K.title,
        subtitle: controls,
        child: const AppText(_K.empty),
      );
    }
    return BlocProvider(
      key: ValueKey(site),
      create: (_) => StockDashboardCubit(
        widget.repository,
        branch.id,
        selected.map((w) => w.id).toList(),
        metric,
      )..refresh(),
      child: _ReportBody(controls, selected, site, widget.scope),
    );
  }
}

Widget _grid(BuildContext context, List<Widget> children, {int max = 5, bool wide = false}) =>
    LayoutBuilder(
      builder: (context, box) {
        final gap = context.ui.spacing.sm;
        final min = MediaQuery.textScalerOf(
          context,
        ).scale(AppComponentSize.fieldSmallWidth.of(context));
        final itemWidth = wide ? min * 2 : min;
        final columns = ((box.maxWidth + gap) / (itemWidth + gap)).floor().clamp(
          1,
          max,
        );
        final width = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );

String _date(BuildContext context, DateTime date) =>
    '${MaterialLocalizations.of(context).formatShortDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}';

_K _label(StockMetric metric) => _K.values.byName(metric.name);
