import '../entities/product_color.dart';

enum ProductColorIssueCode {
  emptyName,
  emptyParts,
  unnamedPart,
  duplicatePartName,
  emptyComponents,
  missingReferenceColor,
  invalidPercentage,
  percentagesDoNotTotalOneHundred,
  duplicateComponent,
  inactiveColor,
  multiplePrimaryComponents,
}

class ProductColorIssue {
  const ProductColorIssue(this.code, {this.partIndex, this.componentIndex});

  final ProductColorIssueCode code;
  final int? partIndex;
  final int? componentIndex;
}

class ProductColorValidator {
  const ProductColorValidator();

  List<ProductColorIssue> validate(ProductColor color) {
    final issues = <ProductColorIssue>[];
    if (color.name.trim().isEmpty) {
      issues.add(const ProductColorIssue(ProductColorIssueCode.emptyName));
    }
    if (color.parts.isEmpty) {
      issues.add(const ProductColorIssue(ProductColorIssueCode.emptyParts));
      return issues;
    }

    final hasMultipleParts = color.parts.length > 1;
    final names = <String>{};
    var primaryCount = 0;

    for (var partIndex = 0; partIndex < color.parts.length; partIndex++) {
      final part = color.parts[partIndex];
      final partName = part.partName?.trim();
      if (hasMultipleParts && (partName == null || partName.isEmpty)) {
        issues.add(
          ProductColorIssue(
            ProductColorIssueCode.unnamedPart,
            partIndex: partIndex,
          ),
        );
      } else if (partName != null &&
          partName.isNotEmpty &&
          !names.add(partName.toLowerCase())) {
        issues.add(
          ProductColorIssue(
            ProductColorIssueCode.duplicatePartName,
            partIndex: partIndex,
          ),
        );
      }
      if (part.components.isEmpty) {
        issues.add(
          ProductColorIssue(
            ProductColorIssueCode.emptyComponents,
            partIndex: partIndex,
          ),
        );
        continue;
      }

      var total = 0;
      final componentIds = <int>{};
      for (
        var componentIndex = 0;
        componentIndex < part.components.length;
        componentIndex++
      ) {
        final component = part.components[componentIndex];
        total += component.percentage;
        if (component.colorId <= 0) {
          issues.add(
            ProductColorIssue(
              ProductColorIssueCode.missingReferenceColor,
              partIndex: partIndex,
              componentIndex: componentIndex,
            ),
          );
        }
        if (component.percentage < 1 || component.percentage > 100) {
          issues.add(
            ProductColorIssue(
              ProductColorIssueCode.invalidPercentage,
              partIndex: partIndex,
              componentIndex: componentIndex,
            ),
          );
        }
        if (!componentIds.add(component.colorId)) {
          issues.add(
            ProductColorIssue(
              ProductColorIssueCode.duplicateComponent,
              partIndex: partIndex,
              componentIndex: componentIndex,
            ),
          );
        }
        if (!component.isActive && !component.preservesInactiveLink) {
          issues.add(
            ProductColorIssue(
              ProductColorIssueCode.inactiveColor,
              partIndex: partIndex,
              componentIndex: componentIndex,
            ),
          );
        }
        if (component.isPrimary) primaryCount++;
      }
      if (total != 100) {
        issues.add(
          ProductColorIssue(
            ProductColorIssueCode.percentagesDoNotTotalOneHundred,
            partIndex: partIndex,
          ),
        );
      }
    }

    if (primaryCount > 1) {
      issues.add(
        const ProductColorIssue(
          ProductColorIssueCode.multiplePrimaryComponents,
        ),
      );
    }
    return List.unmodifiable(issues);
  }
}
