import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';
import 'package:accounting_software/app/features/print_templates/presentation/print_templates_management_screen.dart';
import 'package:accounting_software/app/features/print_templates/presentation/print_template_json_import_dialog.dart';

import '../../helpers/localized_app.dart';

class _Repository extends Mock implements PrintTemplateRepository {}

class _Settings extends Mock implements AppSettingsManager {}

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'print-template-screen-test',
      username: 'print-template-screen-test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: {Permissions.printTemplates.manage},
      branches: const [],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

final _template = PrintTemplate(
  id: 'builtin.responsive',
  name: 'Responsive template',
  kind: PrintTemplateKind.label,
  printerRole: PrinterRole.label,
  widthMm: 50,
  heightMm: 30,
  schemaVersion: 1,
  elements: const [],
);

void main() {
  late _Repository repository;
  late AccessCubit access;

  setUp(() async {
    await sl.reset();
    repository = _Repository();
    when(() => repository.getAllStored(includeInactive: true)).thenAnswer(
      (_) async => PrintTemplateCollection(
        templates: [StoredPrintTemplate(template: _template, isBuiltIn: true)],
        isStale: false,
        remoteFailed: false,
      ),
    );
    final settings = _Settings();
    when(
      () => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')),
    ).thenAnswer((_) async => null);
    sl.registerSingleton<AppSettingsManager>(settings);
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()));
    await access.load();
    sl.registerFactory<PrintTemplatesListCubit>(
      () => PrintTemplatesListCubit(
        repository: repository,
        access: access,
        messages: FlashMessages(),
      ),
    );
  });

  tearDown(() async {
    await access.close();
    await sl.reset();
  });

  for (final width in [360.0, 800.0, 1440.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets('template management $width $direction $brightness', (
          tester,
        ) async {
          setScreenSize(tester, Size(width, 900));
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          useTranslations(locale);
          await tester.pumpWidget(
            buildTestApp(
              home: BlocProvider<AccessCubit>.value(
                value: access,
                child: const Scaffold(body: PrintTemplatesManagementScreen()),
              ),
              locale: locale,
              direction: direction,
              theme: brightness == Brightness.dark
                  ? AppTheme.dark()
                  : AppTheme.light(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(_template.name), findsWidgets);
          expect(find.byType(Scaffold), findsOneWidget);
          final menuLabel = direction == TextDirection.rtl
              ? 'المزيد'
              : 'More actions';
          await tester.tap(find.byTooltip(menuLabel).first);
          await tester.pumpAndSettle();
          final importLabel = direction == TextDirection.rtl
              ? 'استيراد JSON'
              : 'Import JSON';
          expect(find.text(importLabel), findsOneWidget);
          await tester.tap(find.text(importLabel));
          await tester.pumpAndSettle();
          expect(find.byType(PrintTemplateJsonImportDialog), findsOneWidget);
          expect(tester.takeException(), isNull);
          Navigator.of(
            tester.element(find.byType(PrintTemplateJsonImportDialog)),
          ).pop();
          await tester.pumpAndSettle();
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        });
      }
    }
  }
}
