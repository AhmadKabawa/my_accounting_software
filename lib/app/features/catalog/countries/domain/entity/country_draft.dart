import 'package:equatable/equatable.dart';

class CountryDraft extends Equatable {
  const CountryDraft({
    required this.name,
    required this.code,
    this.isActive,
  });

  final String name;
  final String code;
  final bool? isActive;

  @override
  List<Object?> get props => [name, code, isActive];
}
