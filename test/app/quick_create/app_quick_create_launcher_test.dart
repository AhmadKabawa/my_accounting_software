import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/quick_create/app_quick_create_launcher.dart';

void main() {
  testWidgets('returns the ID produced by the full editor', (tester) async {
    late BuildContext appContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            appContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      handlers: {QuickCreateKind.brand: (_) async => 42},
    );

    expect(await launcher.launch(QuickCreateKind.brand), 42);
  });

  testWidgets('returns null when the editor is cancelled', (tester) async {
    late BuildContext appContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            appContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      handlers: {QuickCreateKind.brand: (_) async => null},
    );

    expect(await launcher.launch(QuickCreateKind.brand), isNull);
  });

  testWidgets('concurrent creates keep their own persisted IDs', (tester) async {
    late BuildContext appContext;
    var nextId = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            appContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      handlers: {
        QuickCreateKind.brand: (_) async {
          final id = nextId++;
          await Future<void>.delayed(Duration.zero);
          return id;
        },
      },
    );

    final results = await Future.wait([
      launcher.launch(QuickCreateKind.brand),
      launcher.launch(QuickCreateKind.brand),
    ]);

    expect(results, [1, 2]);
  });

  testWidgets('fails closed when no handler is registered', (tester) async {
    late BuildContext appContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            appContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      handlers: const {},
    );

    expect(await launcher.launch(QuickCreateKind.brand), isNull);
  });
}
