import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import '../../../helpers/localized_app.dart';

class _TestCubit extends Cubit<int> {\n  _TestCubit() : super(0);\n}\n\nvoid main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('delete flow uses the entity confirmation title', (tester) async {
    final flows = CrudFlowsConfig<String, _TestCubit>(
      showEditor: (_, {item, duplicate = false}) async => false,
      onSaved: (_, {required isNew}) async {},
      itemLabel: (item) => item,
      labels: const CrudLabels(
        edit: TemplateKeys.save,
        delete: TemplateKeys.save,
        deleteConfirmationTitle: TemplateKeys.defaultError,
        deleteConfirmationMessage: TemplateKeys.save,
      ),
      delete: (_, item) async => const Right<Failure, Unit>(unit),
    );

    await tester.pumpWidget(
      buildTestApp(
        home: BlocProvider<Cubit<int>>(
          create: (_) => _TestCubit(),
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => flows.deleteItem(context, 'EU system'),
                child: const Text('Delete record'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Delete record'));
    await tester.pumpAndSettle();

    final dialog = tester.widget<ConfirmDialogContent>(
      find.byType(ConfirmDialogContent),
    );
    expect(dialog.titleKey, TemplateKeys.defaultError);
  });
}
