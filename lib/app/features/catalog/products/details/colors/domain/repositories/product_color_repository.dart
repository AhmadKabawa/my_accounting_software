import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:equatable/equatable.dart';
import '../entities/product_color.dart';

abstract interface class ProductColorRepository {
  Future<Either<Failure, List<ProductColor>>> getProductColors(int productId);
  Future<Either<Failure, List<ProductColorReference>>>
  getActiveReferenceColors();
  Future<Either<Failure, Set<int>>> getColorIdsUsedByVariants(int productId);
}

class ProductColorReference extends Equatable {
  const ProductColorReference({
    required this.id,
    required this.name,
    required this.isActive,
    this.code,
    this.hex,
    this.sortOrder = 0,
  });
  final int id;
  final String name;
  final bool isActive;
  final String? code;
  final String? hex;
  final int sortOrder;
  @override
  List<Object?> get props => [id, name, isActive, code, hex, sortOrder];
}
