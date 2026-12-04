import 'package:equatable/equatable.dart';

class ProductCatalogStatsState extends Equatable {
  const ProductCatalogStatsState({
    this.loading = true,
    this.total,
    this.drafts,
    this.published,
    this.archived,
    this.hasError = false,
  });

  final bool loading;
  final int? total;
  final int? drafts;
  final int? published;
  final int? archived;
  final bool hasError;

  @override
  List<Object?> get props => [
    loading,
    total,
    drafts,
    published,
    archived,
    hasError,
  ];
}
