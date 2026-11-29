import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/message_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import '../../../../helpers/localized_app.dart';

Future<void> _closeToast(WidgetTester tester) async {
  await tester.tap(find.byTooltip(MessageKeys.close.en).last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('same text for different record identities is shown twice', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                MessageViewWidgets.showMessage(
                  context,
                  message: 'Saved',
                  type: MessageType.success,
                  dedupeKey: 'record-1',
                );
                MessageViewWidgets.showMessage(
                  context,
                  message: 'Saved',
                  type: MessageType.success,
                  dedupeKey: 'record-2',
                );
              },
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('show'));
    await tester.pump();

    expect(find.text('Saved'), findsNWidgets(2));
    expect(find.byType(SnackBar), findsNothing);
    await _closeToast(tester);
    await _closeToast(tester);
  });

  testWidgets('toast action invokes undo callback', (tester) async {
    var undone = false;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => MessageViewWidgets.showMessage(
                context,
                message: 'Status changed',
                type: MessageType.success,
                actionKey: CommonKeys.undo,
                onAction: () => undone = true,
                dedupeKey: 'status-1',
              ),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('show'));
    await tester.pump();
    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is AppButton && widget.labelKey == CommonKeys.undo,
      ),
    );
    await tester.pumpAndSettle();

    expect(undone, isTrue);
    expect(find.text('Status changed'), findsNothing);
  });

  testWidgets('error toast action invokes callback and closes the toast', (
    tester,
  ) async {
    var retried = false;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => MessageViewWidgets.showMessage(
                context,
                message: 'Cannot save',
                type: MessageType.error,
                actionKey: CommonKeys.retry,
                onAction: () => retried = true,
              ),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('show'));
    await tester.pump();
    await tester.tap(find.text(CommonKeys.retry.en));
    await tester.pumpAndSettle();

    expect(retried, isTrue);
    expect(find.text('Cannot save'), findsNothing);
  });

  testWidgets('at most three toasts are visible; the oldest is replaced', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (value) {
              context = value;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    for (var index = 1; index <= 4; index++) {
      MessageViewWidgets.showMessage(
        context,
        message: 'Toast $index',
        type: MessageType.error,
      );
    }
    await tester.pumpAndSettle();

    expect(find.text('Toast 1'), findsNothing);
    expect(find.text('Toast 2'), findsOneWidget);
    expect(find.text('Toast 3'), findsOneWidget);
    expect(find.text('Toast 4'), findsOneWidget);
  });

  testWidgets('error toast remains until the user closes it', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => MessageViewWidgets.showMessage(
                context,
                message: 'Cannot save',
                type: MessageType.error,
              ),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('show'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));

    expect(find.text('Cannot save'), findsOneWidget);
    await _closeToast(tester);
  });

  testWidgets('success toast expires after three seconds', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => MessageViewWidgets.showMessage(
                context,
                message: 'Saved',
                type: MessageType.success,
              ),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('show'));
    await tester.pump();
    expect(find.text('Saved'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Saved'), findsNothing);
  });
  testWidgets('desktop toast aligns to the directional end in RTL', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.rtl,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => MessageViewWidgets.showMessage(
                context,
                message: 'RTL toast',
                type: MessageType.success,
              ),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('show'));
    await tester.pump();

    final position = tester.getTopLeft(find.text('RTL toast'));
    expect(position.dx, lessThan(640));
    expect(position.dy, greaterThan(0));
    await _closeToast(tester);
  });
}
