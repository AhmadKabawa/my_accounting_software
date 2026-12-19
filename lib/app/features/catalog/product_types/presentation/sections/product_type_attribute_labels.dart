import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';

String attributeDataTypeLabel(BuildContext context, String type) {
  final key = attributeDataTypeKey(type);
  return key?.tr(context: context) ?? type;
}

AppKey? attributeDataTypeKey(String type) => switch (type) {
  'text' => AttributesKeys.text,
  'number' => AttributesKeys.number,
  'boolean' => AttributesKeys.boolean,
  'date' => AttributesKeys.date,
  'json' => AttributesKeys.json,
  'option' => AttributesKeys.option,
  _ => null,
};
