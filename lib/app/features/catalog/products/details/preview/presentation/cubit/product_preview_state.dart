import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';

enum ProductPreviewLoadStatus { loading, ready, error }

class ProductPreviewState extends Equatable {
  const ProductPreviewState({
    this.status = ProductPreviewLoadStatus.loading,
    this.data,
  });

  final ProductPreviewLoadStatus status;
  final ProductPreviewData? data;

  @override
  List<Object?> get props => [status, data];
}
