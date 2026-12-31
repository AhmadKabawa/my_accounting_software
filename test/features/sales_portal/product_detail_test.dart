import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_catalog_models.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_catalog_repository.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_common.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_product_models.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/localization/portal_keys.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/pages/browse_product.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/widgets/product_card.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/widgets/product_facts.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/widgets/product_gallery.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/widgets/related_products.dart';
import 'package:dartz/dartz.dart' show Left, Right, Either;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/localized_app.dart';

const _front = 'https://fixture.invalid/front';
const _back = 'https://fixture.invalid/back';
const _sand = 'https://fixture.invalid/sand';
const _frame = ValueKey('product-detail-evidence');

PortalProductDetails _product(bool ar, bool customer) => PortalProductDetails(
  id: 8,
  name: ar ? 'قميص قطني بقصّة مريحة' : 'Relaxed cotton tee',
  brand: const PortalRef(id: 1, name: 'RIVA'),
  category: PortalRef(id: 4, name: ar ? 'قمصان' : 'T-shirts'),
  modelCode: 'RV-2026',
  description: ar ? 'قماش قطني خفيف بياقة دائرية وأكمام قصيرة.' : 'Lightweight cotton with a crew neck and short sleeves.',
  seasons: [ar ? 'الصيف' : 'Summer'],
  sports: [],
  genders: [],
  ageGroups: [ar ? 'بالغون' : 'Adults'],
  images: const [PortalImage(url: _front, isPrimary: true, productColorId: 1)],
  colors: [
    PortalColor(productColorId: 1, name: ar ? 'أخضر' : 'Forest', hex: '#175D50', imageUrls: const [_front, _back]),
    PortalColor(productColorId: 2, name: ar ? 'رملي' : 'Sand', hex: '#BB8961', imageUrls: const [_sand]),
  ],
  sizes: const [
    PortalSize(sizeId: 1, name: 'S', sortOrder: 1),
    PortalSize(sizeId: 2, name: 'M', sortOrder: 2),
    PortalSize(sizeId: 3, name: 'L', sortOrder: 3),
  ],
  currency: customer ? null : const CurrencyDisplay(currencyId: 1, decimalPlaces: 2, label: 'USD'),
  variants: [
    for (final id in [1, 2, 3])
      PortalVariant(
        variantId: id,
        productColorId: id == 3 ? 2 : 1,
        sizeId: id,
        sku: 'PRIVATE-$id',
        barcode: '4500000$id',
        price: customer ? null : Money.parse(id == 1 ? '25' : '29', 1),
        selectable: true,
        stock: customer ? const PortalHiddenStock() : const PortalLevelStock(PortalStockLevel.available),
      ),
  ],
  materials: [(name: ar ? 'قطن' : 'Cotton', percentage: '100')],
  fabrics: [],
  care: [(name: ar ? 'غسيل بارد' : 'Cold wash', icon: null, notes: null)],
  otherBranchesEnabled: true,
);

class _Repo extends Fake implements PortalCatalogRepository {
  _Repo(this.ar);
  final bool ar;
  final calls = <(int, PortalAudience, PortalCatalogQuery)>[];
  bool fail = false;
  Completer<void>? delay;

  @override
  Future<Either<Failure, PortalProductDetails>> productDetails(
    int branchId, int productId, {required PortalAudience audience}
  ) async => Right(_product(ar, audience == PortalAudience.customer));

  @override
  Future<Either<Failure, PaginatedResult<PortalProductSummary>>> products(
    int branchId, PortalCatalogQuery query, {required PortalAudience audience}
  ) async {
    calls.add((branchId, audience, query));
    await delay?.future;
    if (fail) return const Left(NetworkFailure());
    return Right(PaginatedResult(
      currentPage: 1, totalCount: 5, totalPages: 1,
      items: [
        for (final id in [8, 9, 9, 10, 11])
          PortalProductSummary(
            productId: id,
            name: ar ? 'قميص $id' : 'Tee $id',
            imageUrl: id.isEven ? _sand : _front,
            colors: const [], variantCount: 1, stock: const PortalHiddenStock(),
          ),
      ],
    ));
  }
}

// Test-only, in-memory images. No HTTP, real catalog or customer data.
void _photos() {
  for (final url in [_front, _back, _sand]) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final color = url == _sand ? const Color(0xffbb8961) : const Color(0xff175d50);
    final shape = Path()
      ..moveTo(144, 64)..lineTo(195, 46)
      ..quadraticBezierTo(240, url == _back ? 65 : 106, 285, 46)
      ..lineTo(336, 64)..lineTo(433, 153)..lineTo(381, 216)
      ..lineTo(340, 183)..lineTo(350, 421)
      ..quadraticBezierTo(240, 440, 130, 421)
      ..lineTo(140, 183)..lineTo(99, 216)..lineTo(47, 153)..close();
    canvas.drawShadow(shape, const Color(0x55000000), 9, false);
    canvas.drawPath(shape, Paint()..shader = LinearGradient(
      colors: [color, Color.lerp(color, Colors.white, .18)!, color],
    ).createShader(const Rect.fromLTWH(60, 40, 350, 380)));
    if (url != _back) {
      canvas.drawCircle(const Offset(296, 150), 10, Paint()..color = Colors.white);
    }
    final picture = recorder.endRecording();
    final info = ImageInfo(image: picture.toImageSync(480, 480));
    picture.dispose();
    final key = NetworkImage(url);
    imageCache.putIfAbsent(key, () => OneFrameImageStreamCompleter(SynchronousFuture(info)));
    addTearDown(() => imageCache.evict(key));
  }
}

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
    await (FontLoader('IBMPlexMono')
      ..addFont(rootBundle.load('assets/fonts/IBM_Plex_Mono/IBMPlexMono-Regular.ttf'))).load();
    final root = Platform.environment['FLUTTER_ROOT'];
    final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')
        ..addFont(icons.readAsBytes().then(ByteData.sublistView))).load();
    }
  });

  test('category links keep scope and skip current, duplicate and absent category', () async {
    final repo = _Repo(false);
    Future<List<PortalProductSummary>?> fetch(int? id) => categoryLinks(
      repository: repo, branch: 7, audience: PortalAudience.customer,
      product: 8, category: id,
    );
    expect(await fetch(null), isEmpty);
    expect(repo.calls, isEmpty);
    expect((await fetch(4))!.map((p) => p.productId), [9, 10, 11]);
    final (branch, audience, query) = repo.calls.single;
    expect(branch, 7);
    expect(audience, PortalAudience.customer);
    expect(query.categoryIds, {4});
    expect(query.sort, PortalSort.newest);
    expect(query.limit, 5);
    repo.fail = true;
    expect(await fetch(4), isNull);
  });

  test('image fallback and prices follow the selected color and audience', () {
    final p = _product(false, false);
    expect(productPhotos(p, 1), [_front, _back]);
    expect(productPhotos(p, 2), [_sand]);
    final range = selectionPrice(p, p.variants);
    expect(range!.minimum, Money.parse('25', 1));
    expect(range.maximum, Money.parse('29', 1));
    expect(selectionPrice(_product(false, true), p.variants), isNull);
  });

  testWidgets('a late staff response cannot populate the customer view', (tester) async {
    _photos();
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(1200, 900));
    final staff = _Repo(false)..delay = Completer<void>();
    final customer = _Repo(false)..fail = true;
    Widget show(bool locked) => buildTestApp(
      locale: const Locale('en'),
      home: Scaffold(body: BrowseProduct(
        repository: locked ? customer : staff,
        branch: locked ? 9 : 7, productId: 8, variantId: 2,
        audience: locked ? PortalAudience.customer : PortalAudience.staff,
        allowBranches: !locked,
      )),
    );
    await tester.pumpWidget(show(false));
    await tester.pumpAndSettle();
    expect(staff.calls, hasLength(1));
    await tester.pumpWidget(show(true));
    await tester.pumpAndSettle();
    staff.delay!.complete();
    await tester.pumpAndSettle();
    expect(customer.calls.single.$1, 9);
    expect(customer.calls.single.$2, PortalAudience.customer);
    expect(find.byType(PortalProductCard), findsNothing);
    expect(find.byType(PortalPrice), findsNothing);
    expect(find.text('PRIVATE-2'), findsNothing);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0, 1366.0]) {
    for (final ar in [true, false]) {
      final tag = 's2-$width-${ar ? 'ar' : 'en'}';
      testWidgets(tag, (tester) async {
        _photos();
        final locale = Locale(ar ? 'ar' : 'en');
        useTranslations(locale);
        final repo = _Repo(ar);
        setScreenSize(tester, Size(width, 900));
        await tester.pumpWidget(buildTestApp(
          locale: locale,
          direction: ar ? TextDirection.rtl : TextDirection.ltr,
          textScale: ar ? 1 : 1.25,
          theme: ar ? AppTheme.light() : AppTheme.dark(),
          home: Scaffold(body: RepaintBoundary(
            key: _frame,
            child: Material(child: BrowseProduct(
              repository: repo, branch: 7, productId: 8,
              variantId: 2, audience: PortalAudience.staff,
              allowBranches: true, onCustomer: () {},
            )),
          )),
        ));
        await _capture(tester, tag);
        expect(find.text('PRIVATE-2'), findsOneWidget);
        expect(find.byType(ProductGallery), findsOneWidget);
        final gallery = tester.getRect(find.byType(ProductGallery));
        final size = tester.getRect(find.text('M'));
        if (width == 360) expect(size.top, greaterThan(gallery.bottom));
        if (width >= 600) {
          expect(size.right <= gallery.left || size.left >= gallery.right, isTrue);
        }
        final next = find.byWidgetPredicate(
          (w) => w is AppCard && w.semanticsLabel != null && !w.selected,
        ).first;
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, closeTo(1, .001));
        final zoom = find.byWidgetPredicate(
          (w) => w is AppIconButton && w.tooltipKey == PortalKeys.zoomPhoto,
        );
        await tester.ensureVisible(zoom);
        await tester.tap(zoom);
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsOneWidget);
        final sand = find.text(ar ? 'رملي' : 'Sand');
        await tester.ensureVisible(sand);
        await tester.tap(sand);
        await tester.pumpAndSettle();
        expect(find.text('PRIVATE-2'), findsNothing);
        expect(find.byType(InteractiveViewer), findsNothing);
        expect(tester.widget<ProductGallery>(find.byType(ProductGallery)).urls, [_sand]);
        expect(repo.calls, hasLength(1));
        await tester.ensureVisible(find.byType(RelatedProducts));
        await _capture(tester, '$tag-related');
        expect(find.byType(PortalProductCard), findsNWidgets(3));
      });
    }
  }
}
