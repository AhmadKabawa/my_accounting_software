import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';

class CountryModel {
  const CountryModel({
    required this.id,
    required this.name,
    required this.code,
    required this.isActive,
  });

  final int id;
  final String name;
  final String code;
  final bool isActive;

  factory CountryModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId.toString());
    if (id == null) throw const FormatException('Invalid country id');
    final name = json['name'];
    final code = json['code'];
    if (name is! String || code is! String) {
      throw const FormatException('Invalid country name or code');
    }
    return CountryModel(
      id: id,
      name: name,
      code: code,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Country toEntity() => Country(
    id: id,
    name: name,
    code: code,
    isActive: isActive,
  );
}
