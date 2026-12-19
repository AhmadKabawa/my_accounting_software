class ProductPricingProductNameModel {
  const ProductPricingProductNameModel({required this.name});

  final String name;

  factory ProductPricingProductNameModel.fromJson(Map<String, Object?> json) =>
      ProductPricingProductNameModel(name: json['name'] as String? ?? '');
}
