import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failures.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_section.dart';

import '../../../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  Widget host({
    ProductTypeSectionSnapshot section = const ProductTypeSectionSnapshot(),
    ProductTypeSectionSnapshot options = const ProductTypeSectionSnapshot(),
    bool canManage = true,
    bool hasLinks = false,
    bool hasOptions = false,
  }) => buildTestApp(
    direction: TextDirection.ltr,
    home: Scaffold(
      body: ProductTypeLinkSection(
        titleKey: ProductTypesKeys.attributes,
        countLabelKey: ProductTypesKeys.attributesCount,
        rows: hasLinks ? const ['linked'] : const <String>[],
        listBuilder: (_) => const AppText.raw('linked rows'),
        sectionState: section,
        optionState: options,
        canManage: canManage,
        hasAvailableOptions: hasOptions,
        noOptionsTitleKey: ProductTypesKeys.noAttributesDefined,
        noOptionsDescriptionKey:
            ProductTypesKeys.noAttributesDefinedDescription,
        noLinksTitleKey: ProductTypesKeys.noAttributes,
        noLinksDescriptionKey: ProductTypesKeys.noAttributesDescription,
        picker: const AppText.raw('picker slot'),
        manageAction: const AppText.raw('manage slot'),
      ),
    ),
  );

  testWidgets('shows section loading and option loading states', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        section: const ProductTypeSectionSnapshot(
          status: ProductTypeSectionStatus.loading,
        ),
        options: const ProductTypeSectionSnapshot(
          status: ProductTypeSectionStatus.loading,
        ),
      ),
    );
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    expect(find.text(ProductTypesKeys.noAttributes.en), findsNothing);
    expect(find.text('picker slot'), findsNothing);
    expect(find.text(ProductTypesKeys.noAttributesDefined.en), findsNothing);
  });

  testWidgets(
    'does not show the picker before the relationship section loads',
    (tester) async {
      await tester.pumpWidget(
        host(
          section: const ProductTypeSectionSnapshot(
            status: ProductTypeSectionStatus.loading,
          ),
          options: const ProductTypeSectionSnapshot(),
          hasOptions: true,
        ),
      );
      expect(find.text('picker slot'), findsNothing);
    },
  );

  testWidgets('shows section and option failures', (tester) async {
    await tester.pumpWidget(
      host(
        section: const ProductTypeSectionSnapshot(
          status: ProductTypeSectionStatus.failed,
          failure: ProductTypeDefaultSizeGroupConflictFailure(),
        ),
        options: const ProductTypeSectionSnapshot(
          status: ProductTypeSectionStatus.failed,
          failure: ProductTypeDefaultSizeGroupConflictFailure(),
        ),
      ),
    );
    expect(find.byType(InlineBanner), findsNWidgets(2));
  });

  testWidgets('shows the no-options empty state without the no-links state', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(options: const ProductTypeSectionSnapshot(), hasOptions: false),
    );
    expect(find.text(ProductTypesKeys.noAttributesDefined.en), findsOneWidget);
    expect(find.text(ProductTypesKeys.noAttributes.en), findsNothing);
    expect(find.text('picker slot'), findsOneWidget);
  });

  testWidgets(
    'does not show an empty state while a section mutation is running',
    (tester) async {
      await tester.pumpWidget(
        host(
          section: const ProductTypeSectionSnapshot(
            processingKeys: {'attribute-add'},
          ),
          options: const ProductTypeSectionSnapshot(),
          hasOptions: true,
        ),
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text(ProductTypesKeys.noAttributes.en), findsNothing);
      expect(find.text(ProductTypesKeys.noAttributesDefined.en), findsNothing);
    },
  );

  testWidgets('shows the no-links empty state when options are available', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(options: const ProductTypeSectionSnapshot(), hasOptions: true),
    );
    expect(find.text(ProductTypesKeys.noAttributes.en), findsOneWidget);
    expect(find.text(ProductTypesKeys.noAttributesDefined.en), findsNothing);
  });

  testWidgets('reader-only mode hides picker and manage controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        canManage: false,
        options: const ProductTypeSectionSnapshot(),
        hasOptions: true,
      ),
    );
    expect(find.text('picker slot'), findsNothing);
    expect(find.text('manage slot'), findsNothing);
  });
}
