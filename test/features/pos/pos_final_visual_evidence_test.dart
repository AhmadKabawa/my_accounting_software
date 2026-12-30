import 'dart:io';
import 'dart:ui' as ui;

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/scan_keys.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_double_sidebar.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_cart.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_line_editor.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_payment.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_sale.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_open.dart';
import 'package:accounting_software/app/features/pos/presentation/routing/pos_routes.dart';
import 'package:accounting_software/app/shell/app_shell.dart';
import 'package:accounting_software/app/shell/destinations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

// Exercise the real barcode and camera controls without requiring hardware.
class _CameraScanner extends FakeScanService implements LiveCameraScanService {
  _CameraScanner() : super(camera: true);

  @override
  Widget buildPreview({
    required ValueChanged<String> onCode,
    required Widget error,
  }) => error;
}

Widget _sale(PosController c, {ScanService? scan}) => BlocBuilder<PosController, int>(
  bloc: c,
  builder: (_, _) => PosSale(
    controller: c,
    scanService: scan ?? FakeScanService(),
    onExit: () {},
    onClose: () {},
  ),
);

final _invoice = find.byKey(const ValueKey('pos.invoice.open'));

Widget _workspace(PosController c, bool dark) {
  SharedPreferences.setMockInitialValues({});
  final scan = _CameraScanner();
  final router = GoRouter(
    initialLocation: PosRoutes.sale.path,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(
          navigationShell: shell,
          supportsCollapsibleSidebar: true,
          destinations: [
            AppDestination(
              item: appDestinations
                  .firstWhere((d) => d.branchRootChild == PosRoutes.home.path)
                  .item,
              branchIndex: 0,
            ),
          ],
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: PosRoutes.sale.path,
                builder: (_, _) => _sale(c, scan: scan),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  return RepaintBoundary(
    key: _key,
    child: BlocProvider.value(
      value: c.access,
      child: buildTestApp(
        router: router,
        locale: _locale,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
}

Size _screen(double width) => Size(width, switch (width) {
  1366.0 => 768.0,
  1920.0 => 1080.0,
  _ => 850.0,
});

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
      setScreenSize(tester, _screen(width));
      await tester.pumpWidget(_app(_sale(c), dark: false, scale: 1.3));
      await tester.pumpAndSettle();
      if (width < 900) {
        expect(_invoice.hitTestable(), findsOneWidget);
        await tester.tap(_invoice);
        await tester.pumpAndSettle();
      }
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

  for (final width in [390.0, 800.0, 1366.0, 1920.0]) {
    for (final dark in [false, true]) {
      testWidgets('capture Arabic POS $width dark=$dark', (tester) async {
        final c = cashierController(
          lineCount: 5,
          secondCurrency: true,
          options: true,
          hasHeldDraft: true,
          checkout: CashierCheckoutHarness(total: '125.00'),
        );
        final name = '${width.toInt()}-${dark ? 'dark' : 'light'}';
        setScreenSize(tester, _screen(width));
        await tester.pumpWidget(_workspace(c, dark));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byTooltip(ScanKeys.barcodeOn.ar), findsOneWidget);
        expect(find.byTooltip(ScanKeys.openCamera.ar), findsOneWidget);
        expect(find.text(ScanKeys.openCamera.ar), findsNothing);
        for (final name in ['camera', 'barcode']) {
          final icon = find.byKey(ValueKey('scan.$name'));
          expect(icon.hitTestable(), findsOneWidget);
          expect(
            find.ancestor(of: icon, matching: find.byType(TextField)),
            findsOneWidget,
          );
        }
        final tile = find.descendant(
          of: find.byKey(const ValueKey('pos.products')),
          matching: find.text('Item 10'),
        );
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pos.size.L')), findsOneWidget);
        if (width >= 1366) {
          final rail = tester.widget<AppDoubleSidebar>(
            find.byType(AppDoubleSidebar),
          );
          expect(rail.collapsed, isTrue);
          final products = find.byKey(const ValueKey('pos.products'));
          final categories = find.byKey(const ValueKey('pos.category.search'));
          final productX = tester.getCenter(products).dx;
          expect(tester.getCenter(categories).dx, greaterThan(productX));
          expect(
            productX,
            greaterThan(tester.getCenter(find.byType(PosCart)).dx),
          );
          final add = _button(PosKeys.addItem).first;
          await tester.ensureVisible(add);
          await tester.pumpAndSettle();
          expect(add.hitTestable(), findsOneWidget);
        } else {
          await _capture(tester, 'catalog-$name');
          await tester.tap(_invoice);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(_button(PosKeys.pay).hitTestable(), findsOneWidget);
        expect(_button(PosKeys.cashCustomer), findsOneWidget);
        expect(_button(PosKeys.quickCash).hitTestable(), findsOneWidget);
        expect(
          tester.getRect(_button(PosKeys.quickCash)).bottom,
          lessThanOrEqualTo(tester.getRect(_button(PosKeys.pay)).top),
        );
        await _capture(tester, 'sale-$name');

        await tester.tap(find.byKey(const ValueKey('pos.quantity.0')));
        await tester.pumpAndSettle();
        expect(find.byType(PosLineEditor), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _capture(tester, 'quantity-$name');

        await tester.tap(_button(PosKeys.pay));
        await tester.pumpAndSettle();
        final form = tester.widget<PosPayment>(find.byType(PosPayment));
        expect(form.onDismiss != null, width >= 1366);
        expect(_button(PosKeys.finish).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _capture(tester, 'checkout-$name');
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
