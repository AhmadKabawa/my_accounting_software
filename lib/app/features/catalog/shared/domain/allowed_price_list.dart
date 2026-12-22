import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

class AllowedPriceList {
  const AllowedPriceList({
    required this.id,
    required this.name,
    required this.code,
    required this.currencyId,
    required this.isDefault,
  });
  final int id;
  final String name;
  final String code;
  final int currencyId;
  final bool isDefault;
}

abstract interface class AllowedPriceListsRepository {
  Future<Either<Failure, List<AllowedPriceList>>> load({
    required int? branchId,
    int? terminalId,
    int? customerId,
  });
}
