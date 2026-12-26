import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app_money_text.dart';

enum AppMoneyBatchKind { price, book }

typedef AppMoneyBatchPreferences = ({
  int? branchId,
  int primary,
  int? secondary,
  AppMoneyDisplayMode mode,
});

typedef AppMoneyBatchAmounts = Map<Money, Map<int, AppMoneySecondary>>;
typedef AppMoneyBatchLoader =
    Future<AppMoneyBatchAmounts> Function(
      List<Money> amounts,
      List<int> targets,
      AppMoneyBatchKind kind,
      int? branchId,
    );

class AppMoneyDisplayPreferences extends InheritedWidget {
  const AppMoneyDisplayPreferences({
    super.key,
    required this.preferences,
    required this.load,
    required super.child,
  });

  final AppMoneyBatchPreferences? preferences;
  final AppMoneyBatchLoader load;

  static AppMoneyDisplayPreferences? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppMoneyDisplayPreferences>();

  @override
  bool updateShouldNotify(AppMoneyDisplayPreferences oldWidget) =>
      preferences != oldWidget.preferences || load != oldWidget.load;
}

/// Loads conversions once for a collection. Cells only read the resulting map.
class AppMoneyDisplayBatch extends StatefulWidget {
  const AppMoneyDisplayBatch({
    super.key,
    required this.amounts,
    required this.kind,
    required this.child,
  });

  final List<Money> amounts;
  final AppMoneyBatchKind kind;
  final Widget child;

  @override
  State<AppMoneyDisplayBatch> createState() => _AppMoneyDisplayBatchState();
}

class _AppMoneyDisplayBatchState extends State<AppMoneyDisplayBatch> {
  AppMoneyBatchPreferences? _preferences;
  AppMoneyBatchLoader? _load;
  Future<AppMoneyBatchAmounts>? _result;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inherited = AppMoneyDisplayPreferences.maybeOf(context);
    if (_preferences == inherited?.preferences && _load == inherited?.load) {
      return;
    }
    _preferences = inherited?.preferences;
    _load = inherited?.load;
    _request();
  }

  @override
  void didUpdateWidget(AppMoneyDisplayBatch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.kind != oldWidget.kind ||
        !listEquals(widget.amounts, oldWidget.amounts)) {
      _request();
    }
  }

  void _request() {
    final preferences = _preferences;
    final load = _load;
    if (preferences == null || load == null || widget.amounts.isEmpty) {
      _result = null;
      return;
    }
    final targets = [
      preferences.primary,
      if (preferences.mode != AppMoneyDisplayMode.primaryOnly)
        ?preferences.secondary,
    ];
    _result = load(
      widget.amounts.toSet().toList(),
      targets,
      widget.kind,
      preferences.branchId,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AppMoneyBatchAmounts>(
    key: ValueKey(_result),
    future: _result,
    builder: (_, snapshot) => _BatchValues(
      preferences: _preferences,
      values: snapshot.data ?? const {},
      child: widget.child,
    ),
  );
}

class _BatchValues extends InheritedWidget {
  const _BatchValues({
    required this.preferences,
    required this.values,
    required super.child,
  });

  final AppMoneyBatchPreferences? preferences;
  final AppMoneyBatchAmounts values;

  @override
  bool updateShouldNotify(_BatchValues oldWidget) =>
      preferences != oldWidget.preferences || values != oldWidget.values;
}

class AppBatchedMoneyText extends StatelessWidget {
  const AppBatchedMoneyText({
    super.key,
    required this.money,
    required this.currency,
    this.keepNative = false,
    this.nativeApproximate = false,
    this.rateSource,
    this.textType = AppTextType.bodyMedium,
  }) : _resolved = null,
       _resolvedMode = null;

  /// Use saved or explicitly resolved equivalents. A posted record must also
  /// be omitted from the enclosing batch's live [AppMoneyDisplayBatch.amounts].
  const AppBatchedMoneyText.resolved({
    super.key,
    required this.money,
    required this.currency,
    Map<int, AppMoneySecondary> equivalents = const {},
    AppMoneyDisplayMode? displayMode,
    this.keepNative = true,
    this.nativeApproximate = false,
    this.rateSource,
    this.textType = AppTextType.bodyMedium,
  }) : _resolved = equivalents,
       _resolvedMode = displayMode;

  final Money money;
  final CurrencyDisplay currency;
  final bool keepNative;
  final bool nativeApproximate;
  final String? rateSource;
  final AppTextType textType;
  final Map<int, AppMoneySecondary>? _resolved;
  final AppMoneyDisplayMode? _resolvedMode;

  @override
  Widget build(BuildContext context) {
    final batch = context.dependOnInheritedWidgetOfExactType<_BatchValues>();
    final preferences = batch?.preferences;
    final values = _resolved ?? batch?.values[money];
    final mode = _resolvedMode ?? preferences?.mode;
    if (_resolved != null && _resolvedMode != null) {
      final secondary = values?.length == 1 ? values!.values.single : null;
      return AppMoneyText(
        money: money,
        currency: currency,
        approximate: nativeApproximate,
        rateSource: rateSource,
        textType: textType,
        displayMode: _resolvedMode,
        secondary: secondary?.money.currencyId == money.currencyId
            ? null
            : secondary,
      );
    }
    if (preferences == null || values == null) {
      return AppMoneyText(
        money: money,
        currency: currency,
        approximate: nativeApproximate,
        rateSource: rateSource,
        textType: textType,
      );
    }
    final native = AppMoneySecondary(
      money: money,
      currency: currency,
      approximate: nativeApproximate,
      rateSource: rateSource,
    );
    AppMoneySecondary? valueFor(int? id) =>
        id == money.currencyId ? native : values[id];
    final primary = keepNative
        ? native
        : valueFor(preferences.primary) ?? native;
    final secondary = keepNative && preferences.primary != money.currencyId
        ? valueFor(preferences.primary)
        : valueFor(preferences.secondary);
    return AppMoneyText(
      money: primary.money,
      currency: primary.currency,
      approximate:
          nativeApproximate || primary.money.currencyId != money.currencyId,
      displayMode: mode ?? preferences.mode,
      rateSource: primary.rateSource,
      textType: textType,
      secondary: secondary?.money.currencyId == primary.money.currencyId
          ? null
          : secondary,
    );
  }
}
