import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';

class ProductColorPartDraft {
  ProductColorPartDraft({String? name, required this.components})
      : nameController = TextEditingController(text: name ?? '');

  final TextEditingController nameController;
  final List<ProductColorComponentDraft> components;

  void dispose() {
    nameController.dispose();
    for (final component in components) {
      component.dispose();
    }
  }
}

class ProductColorComponentDraft {
  ProductColorComponentDraft({
    this.reference,
    this.original,
    this.isPrimary = false,
    int percentage = 100,
  }) : percentageController = TextEditingController(text: '$percentage');

  factory ProductColorComponentDraft.fromComponent(
    ProductColorComponent component,
    List<ProductColorReference> references,
  ) {
    ProductColorReference? reference;
    for (final item in references) {
      if (item.id == component.colorId) {
        reference = item;
        break;
      }
    }
    reference ??= ProductColorReference(
      id: component.colorId,
      name: component.colorName,
      isActive: component.isActive,
      hex: component.hex,
    );
    return ProductColorComponentDraft(
      reference: reference,
      original: component,
      isPrimary: component.isPrimary,
      percentage: component.percentage,
    );
  }

  ProductColorReference? reference;
  ProductColorComponent? original;
  bool isPrimary;
  final TextEditingController percentageController;

  void dispose() => percentageController.dispose();
}
