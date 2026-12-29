import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

class CountryOption extends Equatable {
  const CountryOption(this.id, this.name, this.code, this.isActive);
  final int id;
  final String name, code;
  final bool isActive;
  @override
  List<Object?> get props => [id, name, code, isActive];
}

/// Read contract for the currency country filter and the existing editor.
abstract interface class CurrencyCountryLookup {
  Future<Either<Failure, List<CountryOption>>> search(String query);
  Future<Either<Failure, CountryOption?>> byId(int id);
}
