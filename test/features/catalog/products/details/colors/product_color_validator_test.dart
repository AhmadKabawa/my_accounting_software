import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_validator.dart';

ProductColorComponent component(
  int id, {
  int percentage = 100,
  bool primary = true,
  bool active = true,
  int? previousId,
}) => ProductColorComponent(
  colorId: id,
  colorName: 'Color $id',
  percentage: percentage,
  isPrimary: primary,
  sortOrder: 0,
  isActive: active,
  persistedColorId: previousId,
);

void main() {
  const validator = ProductColorValidator();

  test('accepts a simple color with one 100 percent reference', () {
    final color = ProductColor(
      tempId: 'tmp-a',
      name: 'Navy',
      sortOrder: 0,
      parts: [
        ProductColorPart(components: [component(1)]),
      ],
    );
    expect(validator.validate(color), isEmpty);
  });

  test('accepts compound parts with independent totals and one primary', () {
    final color = ProductColor(
      tempId: 'tmp-b',
      name: 'Two tone',
      sortOrder: 1,
      parts: [
        ProductColorPart(
          partName: 'Body',
          components: [
            component(1, percentage: 60),
            component(2, percentage: 40, primary: false),
          ],
        ),
        ProductColorPart(
          partName: 'Sleeve',
          components: [component(3, primary: false)],
        ),
      ],
    );
    expect(validator.validate(color), isEmpty);
  });

  test('supports uniform, per-part, and mixed part compositions', () {
    final uniform = ProductColor(
      name: 'Striped',
      sortOrder: 0,
      parts: [
        ProductColorPart(
          components: [
            component(1, percentage: 70),
            component(2, percentage: 30, primary: false),
          ],
        ),
      ],
    );
    final mixed = ProductColor(
      name: 'Mixed',
      sortOrder: 1,
      parts: [
        ProductColorPart(
          partName: 'Body',
          components: [
            component(1, percentage: 50),
            component(2, percentage: 50, primary: false),
          ],
        ),
        ProductColorPart(
          partName: 'Sleeve',
          components: [component(3, primary: false)],
        ),
      ],
    );
    expect(validator.validate(uniform), isEmpty);
    expect(validator.validate(mixed), isEmpty);
  });

  test('rejects multiple primary components across all parts', () {
    final color = ProductColor(
      name: 'Invalid primary',
      sortOrder: 0,
      parts: [
        ProductColorPart(partName: 'Body', components: [component(1)]),
        ProductColorPart(partName: 'Sleeve', components: [component(2)]),
      ],
    );
    expect(
      validator.validate(color).map((issue) => issue.code),
      contains(ProductColorIssueCode.multiplePrimaryComponents),
    );
  });

  test('rejects zero, over-100 and non-total percentages', () {
    final color = ProductColor(
      name: 'Invalid',
      sortOrder: 0,
      parts: [
        ProductColorPart(
          components: [
            component(1, percentage: 0),
            component(2, percentage: 101, primary: false),
          ],
        ),
      ],
    );
    final codes = validator.validate(color).map((issue) => issue.code);
    expect(codes, contains(ProductColorIssueCode.invalidPercentage));
    expect(
      codes,
      contains(ProductColorIssueCode.percentagesDoNotTotalOneHundred),
    );
  });

  test('rejects duplicate components and duplicate or missing part names', () {
    final color = ProductColor(
      name: 'Invalid',
      sortOrder: 0,
      parts: [
        ProductColorPart(
          partName: 'Body',
          components: [
            component(1, percentage: 50),
            component(1, percentage: 50, primary: false),
          ],
        ),
        ProductColorPart(partName: 'body', components: [component(2)]),
      ],
    );
    final codes = validator.validate(color).map((issue) => issue.code);
    expect(codes, contains(ProductColorIssueCode.duplicateComponent));
    expect(codes, contains(ProductColorIssueCode.duplicatePartName));
  });

  test('requires a selected reference color for each component', () {
    final color = ProductColor(
      name: 'Missing reference',
      sortOrder: 0,
      parts: [
        ProductColorPart(components: [component(0)]),
      ],
    );
    expect(
      validator.validate(color).map((issue) => issue.code),
      contains(ProductColorIssueCode.missingReferenceColor),
    );
  });

  test(
    'preserves a historical inactive link but rejects a new inactive link',
    () {
      ProductColor make(int? previousId) => ProductColor(
        name: 'Historical',
        sortOrder: 0,
        parts: [
          ProductColorPart(
            components: [component(8, active: false, previousId: previousId)],
          ),
        ],
      );
      expect(
        validator
            .validate(make(8))
            .where(
              (issue) => issue.code == ProductColorIssueCode.inactiveColor,
            ),
        isEmpty,
      );
      expect(
        validator.validate(make(null)).map((issue) => issue.code),
        contains(ProductColorIssueCode.inactiveColor),
      );
    },
  );
}
