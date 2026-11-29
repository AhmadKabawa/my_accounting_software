import 'package:equatable/equatable.dart';

class Country extends Equatable {
  const Country({
    required this.id,
    required this.name,
    required this.code,
    required this.isActive,
  });

  final int id;
  final String name;
  final String code;
  final bool isActive;

  @override
  List<Object?> get props => [id, name, code, isActive];
}
