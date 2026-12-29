import 'dart:io';
import 'package:decimal/decimal.dart';
import 'dart:ui' as ui;

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_cart.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_sale.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_open.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

const _key = ValueKey('pos-final-visual');
const _locale = Locale('ar');

Finder _button(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);

Future<void> _capture(WidgetTester tester, String name) async {
  if (Platform.environment['CI'] != 'true') return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_key));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('pos-frontend-evidence')
        ..createSync(recursive: true);
      await File('${dir.path}/$name.png').writeAsBytes(
        data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } finally {
      image.dispose();
    }
  });
}

Widget _app(Widget body, {required bool dark, double scale = 1}) {
  final app =
      buildTestApp(
            locale: _locale,
            direction: TextDirection.rtl,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            textScale: scale,
            home: body,
          )
          as MaterialApp;
  return RepaintBoundary(
    key: _key,
    child: MaterialApp(
      locale: app.locale,
      theme: app.theme,
      supportedLocales: app.supportedLocales,
      localizationsDelegates: app.localizationsDelegates,
      builder: app.builder,
      home: app.home,
      debugShowCheckedModeBanner: false,
    ),
  );
}

Widget _sale(PosController c) => BlocBuilder<PosController, int>(
  bloc: c,
  builder: (_, _) => PosSale(
    controller: c,
    scanService: FakeScanService(),
    onExit: () {},
    onClose: () {},
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    registerFallbackValue(const Permission('test'));
    final sans = FontLoader('IBMPlexSansArabic');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      sans.addFont(
        rootBundle.load(
          'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-$weight.ttf',
        ),
      );
    }
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null) {
      final font = File(
        '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
      if (font.existsSync()) {
        final icons = FontLoader('MaterialIcons');
        icons.addFont(font.readAsBytes().then(ByteData.sublistView));
        await icons.load();
      }
    }
    await sans.load();
    await (FontLoader('IBMPlexMono')..addFont(
          rootBundle.load('assets/fonts/IBM_Plex_Mono/IBMPlexMono-Regular.ttf'),
        ))
        .load();
  });
  setUp(() => useTranslations(_locale));

  for (final width in [360.0, 600.0, 900.0, 1366.0, 1920.0]) {
    testWidgets('sale remains usable at enlarged text and width $width', (
      tester,
    ) async {
      final c = cashierController(
        lineCount: 5,
        secondCurrency: true,
        options: true,
      );
      setScreenSize(tester, Size(width, width == 1366 ? 768 : 850));
      await tester.pumpWidget(_app(_sale(c), dark: false, scale: 1.3));
      await tester.pumpAndSettle();
      expect(_button(PosKeys.pay), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (width == 1366) {
        final cart = tester.getRect(find.byType(PosCart));
        for (var id = 10; id < 15; id++) {
          final line = find.descendant(
            of: find.byType(PosCart),
            matching: find.text('Item $id'),
          );
          expect(line, findsOneWidget);
          expect(cart.contains(tester.getCenter(line)), isTrue);
        }
        expect(
          tester.getRect(_button(PosKeys.pay)).bottom,
          lessThanOrEqualTo(768),
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('100 lines keep latest scan and payment visible', (tester) async {
    final c = cashierController(lineCount: 100, discountAccess: true);
    setScreenSize(tester, const Size(360, 800));
    await tester.pumpWidget(_app(_sale(c), dark: false, scale: 1.3));
    await tester.pumpAndSettle();
    expect(find.text('Item 109'), findsOneWidget);
    expect(find.text('Item 10'), findsNothing);
    expect(_button(PosKeys.pay).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final width in [390.0, 800.0, 1366.0]) {
    for (final dark in [false, true]) {
      testWidgets('capture Arabic POS $width dark=$dark', (tester) async {
        final c = cashierController(
          lineCount: 5,
          secondCurrency: true,
          options: true,
          discountAccess: true,
          salesAccess: true,
        );
        final lines = [...c.basket!.lines];
        lines.last = lines.last.change(discount: Decimal.parse('2.5'));
        c.basket = c.basket!.change(lines: lines);
        final name = '${width.toInt()}-${dark ? 'dark' : 'light'}';
        setScreenSize(tester, Size(width, width == 1366 ? 768 : 850));
        await tester.pumpWidget(_app(_sale(c), dark: dark));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await _capture(tester, 'sale-$name');
        if (width >= 900) {
          await tester.tap(find.byKey(const ValueKey('pos.choose.10')));
          await tester.pumpAndSettle();
          await _capture(tester, 'options-$name');
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
        if (width < 900) {
          await tester.tap(_button(PosKeys.search));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await _capture(tester, 'catalog-$name');
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: PosShiftOpen(controller: c, onClose: (_) {}),
            ),
            dark: dark,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await _capture(tester, 'shift-$name');
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: PosPayment(
                controller: c,
                accounts: const [
                  PosPaymentAccount(
                    accountId: 20,
                    currencyId: 3,
                    accountName: 'الصندوق',
                    accountType: 'CASH',
                  ),
                  PosPaymentAccount(
                    accountId: 21,
                    currencyId: 3,
                    accountName: 'جهاز البطاقات',
                    accountType: 'BANK',
                  ),
                ],
                draft: const {
                  'currency_id': 3,
                  'total_amount': '25',
                  'tax': '0',
                  'rounding_amount': '0',
                },
              ),
            ),
            dark: dark,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await _capture(tester, 'payment-$name');
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
