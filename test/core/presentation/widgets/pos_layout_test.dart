import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';

void main() {
  testWidgets('landscape width 600 uses two panes even with short height',(tester)async{
    tester.view.physicalSize=const Size(600,400);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home:PosLayout(header:Text('shift'),
      cart:Text('cart'),summary:Text('pay'),catalog:Text('catalog'),mobileCatalogAction:Text('search'))));
    expect(find.text('catalog'),findsOneWidget);
    expect(find.text('pay'),findsOneWidget);
    expect(find.text('search'),findsNothing);
    expect(tester.takeException(),isNull);
  });

  for(final width in [360.0,600.0,900.0,1200.0]) {
    for(final direction in TextDirection.values) {
      testWidgets('POS layout $width $direction keeps summary visible',(tester)async {
        tester.view.physicalSize=Size(width,840);
        tester.view.devicePixelRatio=1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(home:Directionality(textDirection:direction,
          child:PosLayout(header:const Text('shift'),cart:ListView.builder(itemCount:100,
            itemBuilder:(_,i)=>Text('line $i')),summary:const Text('payment'),
            catalog:const Text('catalog'),mobileCatalogAction:const Text('search')))));
        expect(find.text('payment'),findsOneWidget);
        expect(find.text('shift'),findsOneWidget);
        expect(find.text('catalog'),width<600?findsNothing:findsOneWidget);
        expect(find.text('search'),width<600?findsOneWidget:findsNothing);
        expect(tester.takeException(),isNull);
        await tester.drag(find.byType(ListView),const Offset(0,-600));
        await tester.pumpAndSettle();
        expect(find.text('payment'),findsOneWidget);
      });
    }
  }
}
