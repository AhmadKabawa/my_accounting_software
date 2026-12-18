import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/presentation/cubit/size_form/size_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/presentation/cubit/size_form/size_form_effect.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/presentation/dialogs/size_editor_dialog.dart';
import '../../../helpers/localized_app.dart';

class _SizeFormCubit extends Mock implements SizeFormCubit {}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('SizeEditorDialog trims initialName into the name field', (
    tester,
  ) async {
    final cubit = _SizeFormCubit();
    when(() => cubit.state).thenReturn(SizeFormStatus.idle);
    when(() => cubit.stream).thenAnswer((_) => const Stream.empty());
    when(
      () => cubit.effectStream,
    ).thenAnswer((_) => const Stream<SizeFormEffect>.empty());
    when(() => cubit.isClosed).thenReturn(false);

    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BlocProvider<SizeFormCubit>.value(
            value: cubit,
            child: const SizeEditorDialog(
              sizeGroupId: 7,
              initialName: '  Extra Large  ',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final name = tester
        .widgetList<TextFormField>(find.byType(TextFormField))
        .first;
    expect(name.controller!.text, 'Extra Large');
    expect(tester.takeException(), isNull);
  });
}
