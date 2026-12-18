import 'package:equatable/equatable.dart';

/// A selling unit from `units` (read-only lookup for the variants editor).
class VariantUnitRecord extends Equatable {
  const VariantUnitRecord({
    required this.id,
    required this.name,
    this.symbol = '',
  });
  final int id;
  final String name;
  final String symbol;

  /// "Piece (pc)" when a symbol exists, otherwise just the name.
  String get label => symbol.trim().isEmpty ? name : '$name ($symbol)';

  @override
  List<Object?> get props => [id, name, symbol];
}
