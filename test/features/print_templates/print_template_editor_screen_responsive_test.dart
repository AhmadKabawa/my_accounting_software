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
import 'package:accounting_software/app/features/print_templates/presentation/print_template_editor_screen.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_preview.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_sheet_settings_panel.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_settings_panel.dart';

import '../../helpers/localized_app.dart';

class _Repository extends Mock implements PrintTemplateRepository {}

class _Settings extends Mock implements AppSettingsManager {}

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'print-editor-test',
      username: 'print-editor-test',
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

void main() {
  late _Repository repository;
  late AccessCubit access;
  late PrintTemplatesListCubit cubit;

  setUp(() async {
    await sl.reset();
    repository = _Repository();
    final settings = _Settings();
    when(
      () => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')),
    ).thenAnswer((_) async => null);
    sl.registerSingleton<AppSettingsManager>(settings);
    when(() => repository.getAllStored(includeInactive: true)).thenAnswer(
      (_) async => const PrintTemplateCollection(
        templates: [],
        isStale: false,
        remoteFailed: false,
      ),
    );
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()));
    await access.load();
    cubit = PrintTemplatesListCubit(
      repository: repository,
      access: access,
      messages: FlashMessages(),
    );
    sl.registerSingleton<PrintTemplateRenderer>(PrintTemplateRenderer());
  });

  tearDown(() async {
    await cubit.close();
    await access.close();
    await sl.reset();
  });

  testWidgets('element commands support undo and redo in the workspace', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1200, 900));
    const locale = Locale('en');
    useTranslations(locale);
    await tester.pumpWidget(
      buildTestApp(
        home: MultiBlocProvider(
          providers: [BlocProvider<AccessCubit>.value(value: access)],
          child: PrintTemplateEditorScreen(templateId: 'new', cubit: cubit),
        ),
        locale: locale,
        direction: TextDirection.ltr,
        theme: AppTheme.light(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('Add field'));
    await tester.pump();
    await tester.tap(find.text('Add field'));
    await tester.pump();
    expect(find.textContaining('Product name'), findsWidgets);
    expect(find.text('Unsaved changes'), findsOneWidget);
    await tester.ensureVisible(find.text('Undo'));
    await tester.pump();
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.text('No elements yet'), findsOneWidget);
    expect(find.text('All changes saved'), findsOneWidget);
    await tester.ensureVisible(find.text('Redo'));
    await tester.pump();
    await tester.tap(find.text('Redo'));
    await tester.pump();
    expect(find.textContaining('Product name'), findsWidgets);
    await tester.ensureVisible(find.text('Sheet'));
    await tester.pump();
    await tester.tap(find.text('Sheet'));
    await tester.pump();
    expect(find.byType(PrintTemplateSheetSettingsPanel), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 800.0, 1440.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets('editor $width $direction $brightness', (tester) async {
          setScreenSize(tester, Size(width, 900));
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          useTranslations(locale);
          await tester.pumpWidget(
            buildTestApp(
              home: MultiBlocProvider(
                providers: [BlocProvider<AccessCubit>.value(value: access)],
                child: PrintTemplateEditorScreen(
                  templateId: 'new',
                  cubit: cubit,
                ),
              ),
              locale: locale,
              direction: direction,
              theme: brightness == Brightness.dark
                  ? AppTheme.dark()
                  : AppTheme.light(),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(PrintTemplateSettingsPanel), findsOneWidget);
          if (width >= 1200) {
            expect(find.byType(PrintTemplatePreview), findsOneWidget);
            expect(
              find.byKey(const ValueKey('print-editor-wide-layout')),
              findsOneWidget,
            );
          } else {
            final tabs = find.byKey(
              const ValueKey('print-editor-stacked-layout'),
            );
            expect(tabs, findsOneWidget);
            final previewTab = find
                .descendant(
                  of: tabs,
                  matching: find.text(
                    direction == TextDirection.rtl ? 'معاينة' : 'Preview',
                  ),
                )
                .first;
            await tester.ensureVisible(previewTab);
            await tester.pump();
            await tester.tap(previewTab);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            expect(find.byType(PrintTemplatePreview), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });
      }
    }
  }
}
