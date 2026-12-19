import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_ui_status.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PriceAlertsScreen extends StatelessWidget {
  const PriceAlertsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: sl<AccessCubit>(),
    builder: (context, state) {
      final access = sl<AccessCubit>();
      if (!state.isReady) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (!access.canAny([
        Permissions.pricing.manage,
        Permissions.costs.view,
      ])) {
        return const Scaffold(
          body: Center(child: AppText(PricingKeys.permissionRequired)),
        );
      }
      return const _PriceAlertsContent();
    },
  );
}

class PriceAlertRow {
  const PriceAlertRow({
    required this.priceListId,
    required this.productId,
    required this.variantId,
    required this.sku,
    required this.alertType,
    required this.status,
    this.effectivePrice,
    this.currencyId,
    this.fixedAmount,
    this.fixedCurrencyId,
    this.rulePrice,
    this.difference,
    this.costBase,
    this.marginPercent,
    this.minMarginPercent,
  });

  final int priceListId, productId, variantId;
  final String sku, alertType;
  final PricingUiStatus status;
  final String? effectivePrice,
      fixedAmount,
      rulePrice,
      difference,
      costBase,
      marginPercent,
      minMarginPercent;
  final int? currencyId, fixedCurrencyId;

  factory PriceAlertRow.fromJson(Map<String, dynamic> json) => PriceAlertRow(
    priceListId: int.parse(json['price_list_id']?.toString() ?? '0'),
    productId: int.parse(json['product_id'].toString()),
    variantId: int.parse(json['variant_id'].toString()),
    sku: (json['sku'] ?? '').toString(),
    alertType: (json['alert_type'] ?? '').toString(),
    status: PricingUiStatus.fromServer(json['status']),
    effectivePrice: json['effective_price']?.toString(),
    currencyId: json['currency_id'] == null
        ? null
        : int.tryParse(json['currency_id'].toString()),
    fixedAmount: json['fixed_amount']?.toString(),
    fixedCurrencyId: json['fixed_currency_id'] == null
        ? null
        : int.tryParse(json['fixed_currency_id'].toString()),
    rulePrice: json['rule_price']?.toString(),
    difference: json['difference']?.toString(),
    costBase: json['cost_base']?.toString(),
    marginPercent: json['margin_percent']?.toString(),
    minMarginPercent: json['min_margin_percent']?.toString(),
  );
}

class PriceAlertsList extends StatelessWidget {
  const PriceAlertsList({
    super.key,
    required this.alerts,
    required this.productNames,
    required this.visibleCount,
    this.onLoadMore,
  });
  final List<PriceAlertRow> alerts;
  final Map<int, String> productNames;
  final int visibleCount;
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty)
      return const Center(child: AppText(PricingKeys.alertsEmpty));
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1200
            ? 3
            : constraints.maxWidth >= 900
            ? 2
            : 1;
        final count = math.min(visibleCount, alerts.length).toInt();
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.extentAfter < 400 && onLoadMore != null)
              onLoadMore!.call();
            return false;
          },
          child: GridView.builder(
            padding: EdgeInsets.all(AppSpacing.md.of(context)),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.smMd.of(context),
              mainAxisSpacing: AppSpacing.smMd.of(context),
              mainAxisExtent: AppComponentSize.cardHeight.of(context),
            ),
            itemCount: count + (onLoadMore != null ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == count) {
                return Center(
                  child: AppButton(
                    PricingKeys.alertLoadMore,
                    onPressed: onLoadMore,
                  ),
                );
              }
              final row = alerts[index];
              return Card(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md.of(context)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        productNames[row.productId] ?? '#${row.productId}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: AppSpacing.xs.of(context)),
                      Text(
                        row.sku,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                      ),
                      const Spacer(),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Chip(
                            label: Text(
                              _alertTypeLabel(context, row.alertType),
                            ),
                          ),
                          Chip(label: Text(_statusLabel(context, row.status))),
                        ],
                      ),
                      Text(
                        row.effectivePrice ??
                            PricingKeys.notAvailable.tr(context: context),
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      if (row.fixedAmount != null ||
                          row.rulePrice != null ||
                          row.difference != null ||
                          row.costBase != null ||
                          row.marginPercent != null)
                        Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            if (row.fixedAmount != null)
                              Text(
                                '${PricingKeys.alertFixedPrice.tr(context: context)}: ${row.fixedAmount} (${row.fixedCurrencyId?.toString() ?? PricingKeys.notAvailable.tr(context: context)})',
                              ),
                            if (row.rulePrice != null)
                              Text(
                                '${PricingKeys.alertRulePrice.tr(context: context)}: ${row.rulePrice}',
                              ),
                            if (row.difference != null)
                              Text(
                                '${PricingKeys.alertDifference.tr(context: context)}: ${row.difference}',
                              ),
                            if (row.costBase != null)
                              Text(
                                '${PricingKeys.alertCostBase.tr(context: context)}: ${row.costBase}',
                              ),
                            if (row.marginPercent != null)
                              Text(
                                '${PricingKeys.alertMargin.tr(context: context)}: ${row.marginPercent}% / ${row.minMarginPercent ?? PricingKeys.notAvailable.tr(context: context)}%',
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  static String _statusLabel(BuildContext context, PricingUiStatus status) =>
      switch (status) {
        PricingUiStatus.ok => PricingKeys.alertStatusOk.tr(context: context),
        PricingUiStatus.noRule => PricingKeys.alertStatusNoRule.tr(
          context: context,
        ),
        PricingUiStatus.noCost => PricingKeys.alertStatusNoCost.tr(
          context: context,
        ),
        PricingUiStatus.noRate => PricingKeys.alertStatusNoRate.tr(
          context: context,
        ),
        PricingUiStatus.unknown => PricingKeys.alertStatusUnknown.tr(
          context: context,
        ),
      };

  static String _alertTypeLabel(BuildContext context, String type) =>
      switch (type.toUpperCase()) {
        'BELOW_COST' => PricingKeys.alertBelowCost.tr(context: context),
        'BELOW_MIN_MARGIN' => PricingKeys.alertBelowMargin.tr(context: context),
        'DIFFERS_FROM_RULE' => PricingKeys.alertDiffersFromRule.tr(
          context: context,
        ),
        'FIXED_NON_BASE' => PricingKeys.alertFixedNonBase.tr(context: context),
        'CHECK_SKIPPED' => PricingKeys.alertCheckSkipped.tr(context: context),
        _ => PricingKeys.alertUnknown.tr(context: context),
      };
}

class _PriceAlertsContent extends StatefulWidget {
  const _PriceAlertsContent();
  @override
  State<_PriceAlertsContent> createState() => _PriceAlertsContentState();
}

class _PriceAlertsContentState extends State<_PriceAlertsContent> {
  final IApiClient _api = sl<IApiClient>();
  final PricingRepository _pricing = sl<PricingRepository>();
  List<PricingRulePriceList> _lists = const [];
  List<PriceAlertRow> _alerts = const [];
  final Map<int, String> _productNames = {};
  int? _selectedListId;
  bool _hasMoreAlerts = false;
  bool _loadingLists = true,
      _loadingAlerts = false,
      _loadingMoreAlerts = false,
      _loadingNames = false;
  Failure? _failure, _loadMoreFailure;
  bool _nameFailure = false;
  final Set<int> _requestedProductIds = {};
  AppKey? _nameFailureKey;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLists());
  }

  Future<void> _loadLists() async {
    setState(() {
      _loadingLists = true;
      _failure = null;
    });
    final result = await _pricing.getActivePricingRuleLists();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _failure = failure;
        _loadingLists = false;
      }),
      (lists) {
        setState(() {
          _lists = lists;
          _selectedListId = lists.isEmpty ? null : lists.first.id;
          _loadingLists = false;
        });
        if (_selectedListId != null) unawaited(_loadAlerts(_selectedListId!));
      },
    );
  }

  Future<void> _loadAlerts(int listId, {bool append = false}) async {
    final offset = append ? _alerts.length : 0;
    setState(() {
      if (append) {
        _loadingMoreAlerts = true;
        _loadMoreFailure = null;
      } else {
        _loadingAlerts = true;
        _failure = null;
        _loadMoreFailure = null;
        _alerts = const [];
        _hasMoreAlerts = false;
        _productNames.clear();
        _requestedProductIds.clear();
        _nameFailure = false;
        _nameFailureKey = null;
      }
    });
    final result = await _api.post<List<Map<String, dynamic>>>(
      AppEndpoint('/rest/v1/rpc/get_price_alerts'),
      data: {'p_price_list_id': listId},
      queryParameters: {
        'limit': '41',
        'offset': offset.toString(),
        'order': 'product_id.asc,variant_id.asc',
      },
      fromJsonList: (rows) =>
          rows.map((row) => Map<String, dynamic>.from(row as Map)).toList(),
    );
    if (!mounted) return;
    switch (result) {
      case ApiSuccess(:final data):
        final page = data.take(40).map(PriceAlertRow.fromJson).toList();
        setState(() {
          _alerts = append ? [..._alerts, ...page] : page;
          _hasMoreAlerts = data.length > 40;
          _loadingAlerts = false;
          _loadingMoreAlerts = false;
        });
        unawaited(_loadVisibleProductNames());
      case ApiFailure(:final exception):
        final failure = _mapFailure(exception);
        setState(() {
          if (append)
            _loadMoreFailure = failure;
          else
            _failure = failure;
          _loadingAlerts = false;
          _loadingMoreAlerts = false;
        });
    }
  }

  void _loadMoreAlerts() {
    if (!_hasMoreAlerts || _loadingMoreAlerts || _selectedListId == null)
      return;
    unawaited(_loadAlerts(_selectedListId!, append: true));
  }

  Future<void> _loadVisibleProductNames() async {
    if (_loadingNames || _alerts.isEmpty) return;
    final ids = _alerts
        .map((row) => row.productId)
        .toSet()
        .where(
          (id) =>
              !_productNames.containsKey(id) &&
              !_requestedProductIds.contains(id),
        )
        .toList();
    if (ids.isEmpty) return;
    _requestedProductIds.addAll(ids);
    setState(() {
      _loadingNames = true;
      _nameFailure = false;
      _nameFailureKey = null;
    });
    final result = await _api.get<List<Map<String, dynamic>>>(
      AppEndpoint('/rest/v1/products'),
      queryParameters: {
        'select': 'id,name',
        'id': 'in.(${ids.join(',')})',
        'limit': ids.length.toString(),
      },
      fromJsonList: (rows) =>
          rows.map((row) => Map<String, dynamic>.from(row as Map)).toList(),
    );
    if (!mounted) return;
    switch (result) {
      case ApiSuccess(:final data):
        for (final row in data) {
          final id = int.tryParse(row['id'].toString());
          final name = row['name']?.toString().trim();
          if (id != null && name != null && name.isNotEmpty)
            _productNames[id] = name;
        }
        setState(() {
          _loadingNames = false;
        });
        if (mounted) unawaited(_loadVisibleProductNames());
      case ApiFailure(:final exception):
        _requestedProductIds.removeAll(ids);
        final failure = _mapFailure(exception);
        setState(() {
          _loadingNames = false;
          _nameFailure = true;
          _nameFailureKey = failure.messageKey;
        });
    }
  }

  Failure _mapFailure(AppException exception) {
    if (exception is ApiException && exception.errorCode == 'ERP16') {
      return const PermissionFailure(
        messageKey: PricingKeys.rulePermissionDenied,
      );
    }
    if (exception is ApiException && exception.errorCode == 'ERP22') {
      return PricingRuleServerFailure(exception.message);
    }
    return ExceptionMapper.map(exception);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md.of(context),
          AppSpacing.md.of(context),
          AppSpacing.md.of(context),
          AppSpacing.sm.of(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(
              PricingKeys.titleAlerts,
              type: AppTextType.titleMedium,
            ),
            SizedBox(height: AppSpacing.smMd.of(context)),
            DropdownButtonFormField<int>(
              value: _selectedListId,
              decoration: InputDecoration(
                labelText: PricingKeys.priceList.tr(context: context),
              ),
              items: [
                for (final list in _lists)
                  DropdownMenuItem(value: list.id, child: Text(list.name)),
              ],
              onChanged: _loadingAlerts
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedListId = value);
                        unawaited(_loadAlerts(value));
                      }
                    },
            ),
            if (_nameFailure)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  PricingKeys.retry,
                  onPressed: _loadVisibleProductNames,
                  variant: AppButtonVariant.secondary,
                ),
              ),
            if (_nameFailure)
              AppText(_nameFailureKey ?? PricingKeys.alertNamesUnavailable),
            if (_loadingNames || _loadingMoreAlerts)
              const LinearProgressIndicator(),
            if (_loadMoreFailure != null)
              Row(
                children: [
                  Expanded(child: AppText(_loadMoreFailure!.messageKey)),
                  AppButton(
                    PricingKeys.retry,
                    onPressed: _loadMoreAlerts,
                    variant: AppButtonVariant.secondary,
                  ),
                ],
              ),
          ],
        ),
      ),
      if (_loadingLists || _loadingAlerts)
        const Expanded(child: Center(child: CircularProgressIndicator())),
      if (!_loadingLists && !_loadingAlerts && _failure != null)
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(_failure!.messageKey),
                AppButton(
                  PricingKeys.retry,
                  onPressed: _selectedListId == null
                      ? _loadLists
                      : () => _loadAlerts(_selectedListId!),
                  variant: AppButtonVariant.secondary,
                ),
              ],
            ),
          ),
        ),
      if (!_loadingLists &&
          !_loadingAlerts &&
          _failure == null &&
          _lists.isEmpty)
        const Expanded(child: Center(child: AppText(PricingKeys.listEmpty))),
      if (!_loadingLists &&
          !_loadingAlerts &&
          _failure == null &&
          _lists.isNotEmpty)
        Expanded(
          child: PriceAlertsList(
            alerts: _alerts,
            productNames: _productNames,
            visibleCount: _alerts.length,
            onLoadMore: _hasMoreAlerts && !_loadingMoreAlerts
                ? _loadMoreAlerts
                : null,
          ),
        ),
    ],
  );
}
