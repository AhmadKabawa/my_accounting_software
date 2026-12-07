import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/country_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/dialogs/country_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/cubit/gender_form/gender_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/cubit/gender_form/gender_form_effect.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/dialogs/gender_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/cubit/unit_form/unit_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/cubit/unit_form/unit_form_effect.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/dialogs/unit_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/cubit/age_group_form/age_group_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/cubit/age_group_form/age_group_form_effect.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/dialogs/age_group_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/cubit/seasons_form/season_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/dialogs/seasons_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/cubit/collections_form/collection_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/dialogs/collections_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/cubit/materials_form/material_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/dialogs/materials_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/cubit/fabric_types_form/fabric_type_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/dialogs/fabric_types_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/cubit/care_instruction_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/dialogs/care_instruction_editor_dialog.dart';
import 'package:dartz/dartz.dart';
import '../../helpers/localized_app.dart';

class _CountryCubit extends Mock implements CountryFormCubit {}

class _GenderCubit extends Mock implements GenderFormCubit {}

class _UnitCubit extends Mock implements UnitFormCubit {}

class _AgeGroupCubit extends Mock implements AgeGroupFormCubit {}

class _SeasonCubit extends Mock implements SeasonFormCubit {}

class _CollectionCubit extends Mock implements CollectionFormCubit {}

class _MaterialCubit extends Mock implements MaterialFormCubit {}

class _FabricTypeCubit extends Mock implements FabricTypeFormCubit {}

class _CareInstructionCubit extends Mock implements CareInstructionFormCubit {}

Future<void> _pump(WidgetTester tester, Widget child) async {
  setScreenSize(tester, const Size(1100, 900));
  await tester.pumpWidget(buildTestApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

void _stubCubit<S, E>(
  dynamic cubit,
  S state,
  Stream<S> stream,
  Stream<E> effectStream,
) {
  when(() => cubit.state).thenReturn(state);
  when(() => cubit.stream).thenAnswer((_) => stream);
  when(() => cubit.effectStream).thenAnswer((_) => effectStream);
  when(() => cubit.isClosed).thenReturn(false);
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets(
    'CountryFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _CountryCubit();
      _stubCubit(
        cubit,
        const CountryFormIdle(),
        const Stream<CountryFormState>.empty(),
        const Stream<CountryFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<CountryFormCubit>.value(
          value: cubit,
          child: CountryEditorDialog(initialName: '  South Africa  '),
        ),
      );
      final name = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(name.controller!.text, 'South Africa');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GenderFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _GenderCubit();
      _stubCubit(
        cubit,
        GenderFormStatus.idle,
        const Stream<GenderFormStatus>.empty(),
        const Stream<GenderFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<GenderFormCubit>.value(
          value: cubit,
          child: GenderEditorDialog(initialName: '  Unisex  '),
        ),
      );
      final name = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(name.controller!.text, 'Unisex');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'UnitFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _UnitCubit();
      _stubCubit(
        cubit,
        UnitFormStatus.idle,
        const Stream<UnitFormStatus>.empty(),
        const Stream<UnitFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<UnitFormCubit>.value(
          value: cubit,
          child: UnitEditorDialog(initialName: '  Kilogram  '),
        ),
      );
      final name = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(name.controller!.text, 'Kilogram');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AgeGroupFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _AgeGroupCubit();
      _stubCubit(
        cubit,
        AgeGroupFormStatus.idle,
        const Stream<AgeGroupFormStatus>.empty(),
        const Stream<AgeGroupFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<AgeGroupFormCubit>.value(
          value: cubit,
          child: AgeGroupEditorDialog(initialName: '  Adults  '),
        ),
      );
      final name = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(name.controller!.text, 'Adults');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SeasonFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _SeasonCubit();
      _stubCubit(
        cubit,
        const SeasonFormIdle(),
        const Stream<SeasonFormState>.empty(),
        const Stream<SeasonFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<SeasonFormCubit>.value(
          value: cubit,
          child: SeasonEditorDialog(initialName: '  Summer  '),
        ),
      );
      expect(
        tester.widgetList<TextFormField>(find.byType(TextFormField)).any(
          (field) => field.controller?.text == 'Summer',
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CollectionFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _CollectionCubit();
      _stubCubit(
        cubit,
        const CollectionFormIdle(),
        const Stream<CollectionFormState>.empty(),
        const Stream<CollectionFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<CollectionFormCubit>.value(
          value: cubit,
          child: CollectionEditorDialog(
            initialName: '  Essentials  ',
            imageUploader: (_) async => Right(''),
          ),
        ),
      );
      expect(
        tester.widgetList<TextFormField>(find.byType(TextFormField)).any(
          (field) => field.controller?.text == 'Essentials',
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MaterialFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _MaterialCubit();
      _stubCubit(
        cubit,
        const MaterialFormIdle(),
        const Stream<MaterialFormState>.empty(),
        const Stream<MaterialFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<MaterialFormCubit>.value(
          value: cubit,
          child: MaterialEditorDialog(initialName: '  Cotton  '),
        ),
      );
      final name = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(name.controller!.text, 'Cotton');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'FabricTypeFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _FabricTypeCubit();
      _stubCubit(
        cubit,
        const FabricTypeFormIdle(),
        const Stream<FabricTypeFormState>.empty(),
        const Stream<FabricTypeFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<FabricTypeFormCubit>.value(
          value: cubit,
          child: FabricTypeEditorDialog(initialName: '  Woven  '),
        ),
      );
      final name = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(name.controller!.text, 'Woven');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CareInstructionFormCubit trims initialName into the name field',
    (tester) async {
      final cubit = _CareInstructionCubit();
      _stubCubit(
        cubit,
        const CareInstructionFormIdle(),
        const Stream<CareInstructionFormState>.empty(),
        const Stream<CareInstructionFormEffect>.empty(),
      );
      await _pump(
        tester,
        BlocProvider<CareInstructionFormCubit>.value(
          value: cubit,
          child: CareInstructionEditorDialog(initialName: '  Hand wash  '),
        ),
      );
      final name = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(name.controller!.text, 'Hand wash');
      expect(tester.takeException(), isNull);
    },
  );
}
