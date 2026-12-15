import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_editor_form.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  testWidgets('rule editor renders independent line fields for each selected list', (tester) async {
    useTranslations(const Locale('ar'));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1100);
    addTearDown(tester.view.reset);

    final categoryPicker = LookupPickerCubit.fromItems(
      kind: LookupFieldSpecs.category.kind,
      items: const [],
    );
    final productPicker = LookupPickerCubit.fromItems(
      kind: LookupFieldSpecs.product.kind,
      items: const [],
      selectedIds: const {7},
    );
    final fields = CrudEditorFields(initialValues: {
      'name': '',
      'code': '',
      'priority': '0',
      'notes': '',
      'targetIds_product': '7',
      'targetNames_product': 'حذاء',
      'targetIds_category': '',
      'targetNames_category': '',
      'percentage_1': '30',
      'rounding_1': '1',
      'percentage_2': '15',
      'rounding_2': '0.5',
    });

    await tester.pumpWidget(buildTestApp(
      direction: TextDirection.rtl,
      locale: const Locale('ar'),
      home: Scaffold(
        body: SingleChildScrollView(
          child: Builder(
            builder: (context) => buildPricingRuleEditorForm(
              context: context,
              fields: fields,
              priceLists: const [
                ProductPricingPriceList(
                  id: 1, name: 'مفرق', currencyId: 1, currencyCode: 'USD',
                  currencyName: 'US Dollar', priceType: 'retail',
                  isDefault: true, isActive: true,
                ),
                ProductPricingPriceList(
                  id: 2, name: 'جملة', currencyId: 1, currencyCode: 'USD',
                  currencyName: 'US Dollar', priceType: 'wholesale',
                  isDefault: false, isActive: true,
                ),
              ],
              selectedLists: {1, 2},
              forced: false,
              onForcedChanged: (_) {},
              status: 'draft',
              onStatusChanged: (_) {},
              validFrom: null,
              onValidFromChanged: (_) {},
              validTo: null,
              onValidToChanged: (_) {},
              globalRule: false,
              onGlobalChanged: (_) {},
              targetTypes: const ['product', 'category'],
              onTargetTypesChanged: (_) {},
              targetPickers: {
                'product': productPicker,
                'category': categoryPicker,
              },
              targetSpecs: {
                'product': LookupFieldSpecs.product,
                'category': LookupFieldSpecs.category,
              },
              methodByList: {1: 'markup', 2: 'margin'},
              costBasisByList: {1: 'last_purchase', 2: 'average'},
              setDialogState: (callback) => callback(),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) => widget is AppTextField && identical(widget.controller, fields['name']),
      ),
      findsOneWidget,
    );
    expect(find.text('فئة'), findsOneWidget);
    expect(find.text('منتج'), findsOneWidget);
    expect(find.text('مفرق'), findsOneWidget);
    expect(find.text('جملة'), findsOneWidget);
    expect(find.text('النسبة %'), findsNWidgets(2));
    expect(find.text('مقدار التقريب'), findsNWidgets(2));
    expect(find.text('تأكيد تطبيق القاعدة على كل المنتجات'), findsOneWidget);
    expect(tester.takeException(), isNull);
    fields.dispose();
    await categoryPicker.close();
    await productPicker.close();
  });
}
