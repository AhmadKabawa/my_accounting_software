import 'package:equatable/equatable.dart';

enum MoneyDisplayMode { primaryOnly, primaryWithTooltip, both }
enum MoneyPrintMode { single, dual }

class DisplayCurrency extends Equatable {
  const DisplayCurrency(this.id, this.code, this.name);
  final int id;
  final String code, name;
  @override
  List<Object?> get props => [id, code, name];
}

class DisplayPreferences extends Equatable {
  const DisplayPreferences({
    required this.scope, required this.primary, required this.secondary,
    required this.displayMode, required this.printMode, required this.currencies,
  });
  final String scope;
  final int primary;
  final int? secondary;
  final MoneyDisplayMode displayMode;
  final MoneyPrintMode printMode;
  final List<DisplayCurrency> currencies;

  DisplayPreferences copyWith({
    int? primary, int? Function()? secondary,
    MoneyDisplayMode? displayMode, MoneyPrintMode? printMode,
  }) => DisplayPreferences(
    scope: scope, primary: primary ?? this.primary,
    secondary: secondary == null ? this.secondary : secondary(),
    displayMode: displayMode ?? this.displayMode,
    printMode: printMode ?? this.printMode, currencies: currencies,
  );

  DisplayPreferences swapped() => secondary == null ? this :
    copyWith(primary: secondary, secondary: () => primary);

  bool get valid => currencies.any((c) => c.id == primary) &&
    (secondary == null
      ? displayMode == MoneyDisplayMode.primaryOnly && printMode == MoneyPrintMode.single
      : secondary != primary && currencies.any((c) => c.id == secondary));

  @override
  List<Object?> get props => [scope, primary, secondary, displayMode, printMode, currencies];
}
