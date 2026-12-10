import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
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
      handlers: {QuickCreateKind.brand: (_, __) async => 42},
      canLaunch: (_) => true,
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
      handlers: {QuickCreateKind.brand: (_, __) async => null},
      canLaunch: (_) => true,
      flashMessages: FlashMessages(),
    );

    expect(await launcher.launch(QuickCreateKind.brand), isNull);
  });

  testWidgets('concurrent creates keep their own persisted IDs', (
    tester,
  ) async {
    late BuildContext appContext;
    final pending = <Completer<int?>>[];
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
        QuickCreateKind.brand: (_, __) {
          final completer = Completer<int?>();
          pending.add(completer);
          return completer.future;
        },
      },
      canLaunch: (_) => true,
    );

    final first = launcher.launch(QuickCreateKind.brand);
    final second = launcher.launch(QuickCreateKind.brand);
    expect(pending, hasLength(2));
    pending[1].complete(2);
    pending[0].complete(1);

    expect(await Future.wait([first, second]), [1, 2]);
  });

  testWidgets('quick-create handlers forward initial names', (tester) async {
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

    final received = <QuickCreateKind, String?>{};
    final handlers = <QuickCreateKind, QuickCreateDialogHandler>{
      for (final kind in QuickCreateKind.values)
        kind: (_, initialName) async {
          received[kind] = initialName;
          return 42;
        },
    };
    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      handlers: handlers,
      canLaunch: (_) => true,
    );

    for (final kind in QuickCreateKind.values) {
      expect(AppQuickCreateLauncher.hasDefaultHandlerFor(kind), isTrue);
      expect(await launcher.launch(kind, initialName: '  New entry  '), 42);
      expect(received[kind], '  New entry  ');
    }
  });

  testWidgets('reports thrown editor errors instead of swallowing them', (tester) async {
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
    final messages = FlashMessages();
    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      handlers: {
        QuickCreateKind.brand: (_, __) async => throw StateError('editor failed'),
      },
      canLaunch: (_) => true,
      flashMessages: messages,
    );

    expect(await launcher.launch(QuickCreateKind.brand), isNull);
    expect(messages.pendingCount, 1);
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

    final messages = FlashMessages();
    final launcher = AppQuickCreateLauncher(
      contextProvider: () => appContext,
      handlers: const {},
      canLaunch: (_) => true,
      flashMessages: messages,
    );

    expect(await launcher.launch(QuickCreateKind.brand), isNull);
    expect(messages.pendingCount, 1);
  });
}
