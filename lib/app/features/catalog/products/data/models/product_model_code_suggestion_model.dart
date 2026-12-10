class ProductModelCodeSuggestionModel {
  const ProductModelCodeSuggestionModel(this.modelCode);

  final String modelCode;

  factory ProductModelCodeSuggestionModel.fromJson(Map<String, dynamic> json) {
    final value = json['model_code'];
    if (value is! String || value.isEmpty) {
      throw const FormatException('Invalid model code suggestion');
    }
    return ProductModelCodeSuggestionModel(value);
  }
}
