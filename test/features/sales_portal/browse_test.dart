import 'dart:async';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/pages/settings_page.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/cubit/portal_settings_cubit.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/dialogs/portal_pin_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'portal_settings_cubit_test.dart' show Fixture, policy;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_grid.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/localization/portal_keys.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/pages/catalog_page.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/pages/product_details_page.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/routing/sales_portal_routes.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/widgets/catalog_filters.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/widgets/product_card.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/widgets/scan_panel.dart';
import 'package:accounting_software/app/routing/route_guards.dart';
import 'package:accounting_software/app/shell/destinations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';

const _frame = ValueKey('portal-evidence');

Future<void> _capture(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  if (Platform.environment['CI'] != 'true') return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_frame));
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      final directory = Directory('sales-portal-evidence')..createSync(recursive: true);
      await File('${directory.path}/$name.png').writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } finally {
      image.dispose();
    }
  });
}

class _Branch extends Fake implements AccessCubit {
  _Branch(this.manager);
  final bool manager;

  @override
  bool canOperate(Permission permission) => manager && permission == PortalRoutes.settings;

  @override
  AccessState get state => AccessState(
    status: AccessStatus.ready,
    selectedBranchId: 7,
    snapshot: AccessSnapshot.fromJson({
      'user_id': 'staff', 'username': 'seller', 'email': null,
      'is_super_admin': false, 'roles': [],
      'permissions': ['sales_portal.access', if (manager) 'sales_portal.settings'],
      'warehouses': [], 'pos_terminals': [],
      'branches': [
        {'branch_id': 7, 'code': 'A', 'name': 'Shop', 'can_view': true, 'can_operate': manager},
      ],
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('IBMPlexSansArabic');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load(
        'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-$weight.ttf',
      ));
    }
    await font.load();
    final root = Platform.environment['FLUTTER_ROOT'];
    final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')
        ..addFont(icons.readAsBytes().then(ByteData.sublistView))).load();
    }
  });
  setUp(() => useTranslations(const Locale('ar')));

  test('only a permitted, selected branch can open a protected portal route', () {
    AccessState access(List<String> codes, {int branch = 3}) => AccessState(
      status: AccessStatus.ready,
      selectedBranchId: branch,
      snapshot: AccessSnapshot.fromJson({
        'user_id': 'staff', 'username': 'seller', 'email': null,
        'is_super_admin': false, 'roles': [], 'permissions': codes,
        'warehouses': [], 'pos_terminals': [],
        'branches': [
          {'branch_id': 3, 'code': 'A', 'name': 'Shop', 'can_view': true, 'can_operate': true},
        ],
      }),
    );
    final codes = [
      PortalRoutes.access.value, PortalRoutes.order.value,
      PortalRoutes.otherBranches.value, PortalRoutes.settings.value,
      'parties.quick_add',
    ];
    expect(access(codes).snapshot!.permissions, hasLength(codes.length));
    expect(PortalRoutes.onlyPortal(access(codes)), isTrue);
    expect(PortalRoutes.onlyPortal(access([...codes, 'sales.create'])), isFalse);
    expect(PortalRoutes.canRead(access(codes, branch: 9)), isFalse);
    expect(PortalRoutes.canRead(access(['sales.create'])), isFalse);
    expect(PortalRoutes.canRead(const AccessState()), isFalse);
    expect(protectedRoutes, containsAll([PortalRoutes.catalog.path, PortalRoutes.product.path]));
    expect(appDestinations.singleWhere((d) => d.permission == PortalRoutes.access).branchIndex, 12);
    expect(PortalRoutes.productFor(27), '/sales-portal/products/27');
    expect(const Permission('sales.*').covers(PortalRoutes.access), isFalse);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0, 1366.0]) {
    for (final rtl in [true, false]) {
      for (final dark in [true, false]) {
        final tag = '$width-rtl$rtl-dark$dark';
        testWidgets('branch policy and PIN $tag', (tester) async {
          final locale = Locale(rtl ? 'ar' : 'en');
          useTranslations(locale);
          setScreenSize(tester, Size(width, 840));
          final repo = Fixture()..current = policy(7, editable: !dark);
          final c = PortalSettingsCubit(repo, 7);
          addTearDown(c.close);
          await c.read();
          Future<void> show(Widget child) async {
            await tester.pumpWidget(buildTestApp(
              locale: locale,
              direction: rtl ? TextDirection.rtl : TextDirection.ltr,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              textScale: dark ? 1.25 : 1,
              home: Scaffold(body: RepaintBoundary(key: _frame, child: child)),
            ));
            await tester.pumpAndSettle();
          }
          await show(BlocProvider.value(
            value: c,
            child: PortalSettingsPage(access: _Branch(!dark)),
          ));
          expect(find.text('Shop'), findsOneWidget);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await _capture(tester, 'policy-$tag');
          var accepted = false;
          await show(Builder(builder: (context) => AppButton(
            PortalKeys.leaveView,
            onPressed: () async {
              accepted = await portalPinDialog(
                context, entering: false, accept: (_) => false,
              ) == true;
            },
          )));
          await tester.tap(find.byType(AppButton).first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
          await tester.enterText(find.byType(TextField), '1234');
          await tester.pumpAndSettle();
          await tester.tap(find.byWidgetPredicate(
            (widget) => widget is AppButton && widget.labelKey == PortalKeys.leaveView,
          ).last);
          await tester.pumpAndSettle();
          expect(find.text(rtl ? PortalKeys.pinError.ar : PortalKeys.pinError.en), findsWidgets);
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(accepted, isFalse);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
  for (final width in [360.0, 600.0, 900.0, 1200.0, 1366.0]) {
    testWidgets('browse, select and scan at $width', (tester) async {
      setScreenSize(tester, Size(width, 840));
      Future<void> show(Widget child) async {
        await tester.pumpWidget(buildTestApp(
          locale: const Locale('ar'),
          home: Scaffold(body: RepaintBoundary(key: _frame, child: child)),
        ));
        await tester.pumpAndSettle();
      }
      await show(CatalogLayout(
        filtersOpen: false,
        close: () {},
        filters: CatalogFilters(
          facets: const {}, selected: const {}, change: (_, _) {},
          onAvailable: (_) {},
        ),
        catalog: AppDataGrid<int>(
          rows: List.generate(12, (i) => i),
          rowId: (n) => n,
          gridColumns: portalColumns,
          gridItemBuilder: (_, n) => PortalProductCard(
            name: 'حقيبة سفر $n',
            colors: const ['أزرق', 'أسود'],
            stock: const PortalStockBadge.level(PortalKeys.available),
          ),
        ),
      ));
      expect(find.text('حقيبة سفر 0'), findsOneWidget);
      await _capture(tester, 'catalog-$width');
      int? selected;
      await show(PortalProductPage(
        name: 'حقيبة سفر',
        onBack: () {},
        colors: const [AppChipOption(value: 1, label: 'أزرق')],
        sizes: const [
          AppChipOption(value: 1, label: 'M'),
          AppChipOption(value: 2, label: 'XL', enabled: false),
        ],
        onColor: (_) {},
        onSize: (value) => selected = value,
      ));
      await _capture(tester, 'detail-$width');
      await tester.ensureVisible(find.text('XL'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('XL'), warnIfMissed: false);
      expect(selected, isNull);
      await tester.ensureVisible(find.text('M'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('M'));
      expect(selected, 1);

      final lookup = Completer<String?>();
      final requests = <String>[];
      String? match;
      await show(PortalScanPanel<String>(
        service: FakeScanService(),
        lookup: (value) {
          requests.add(value);
          return lookup.future;
        },
        onFound: (value) => match = value,
        errorLabel: (_) => PortalKeys.unavailable,
      ));
      await _capture(tester, 'scan-$width');
      await tester.enterText(find.byType(TextField), ' ٠٠١٢٣ ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(requests, ['00123']);
      await show(const SizedBox.shrink());
      lookup.complete('late');
      await tester.pump();
      expect(match, isNull);
    });
  }
}
