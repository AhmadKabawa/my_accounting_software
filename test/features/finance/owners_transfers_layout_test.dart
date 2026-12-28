import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_page.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_editor.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_screen.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_page.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_editor_screen.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_editor_cubit.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/screen_matrix.dart';
import 'owners_transfers_fixtures.dart';

class _Settings extends Mock implements AppSettingsManager {}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        for (final screen in ['O1', 'O2', 'O3', 'O4', 'T1', 'T2', 'T3']) {
          testWidgets('$screen $width $direction dark=$dark', (tester) async {
            useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
            final access = await fixtureAccess();
            final owners = FixtureOwners();
            final transfers = FixtureTransfers();
            final settings = _Settings();
            when(() => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')))
                .thenAnswer((_) async => width == 360 ? 'cards' : 'table');
            sl.registerSingleton<AppSettingsManager>(settings);
            sl.registerSingleton<OwnerRepository>(owners);
            sl.registerSingleton<TransferRepository>(transfers);
            final ownerPayment = OwnerPaymentCubit(FixtureOwnerPayments(), access, fixtureOwner);
            final transferEditor = TransferEditorCubit(transfers, access, fixtureTransfer);
            addTearDown(() async {
              await ownerPayment.close();
              await transferEditor.close();
              await access.close();
              await sl.reset();
            });
            final Widget page = switch (screen) {
              'O1' => OwnerListPage(createCubit: () => OwnerListCubit(owners, access, FlashMessages())),
              'O2' => OwnerEditor(repository: owners, access: access, original: fixtureOwner),
              'O3' => const OwnerListPage(id: 7),
              'O4' => OwnerPaymentEditor(cubit: ownerPayment, kind: OwnerMovementKind.contribution),
              'T1' => TransferListPage(createCubit: () => TransferListCubit(transfers, access, FlashMessages())),
              'T2' => TransferEditor(cubit: transferEditor, original: fixtureTransfer),
              _ => const TransferListPage(id: 15),
            };
            await pumpScreenMatrix(tester, width: width, direction: direction, dark: dark,
              home: BlocProvider<AccessCubit>.value(value: access, child: Scaffold(body: page)));
            if (screen == 'O1' || screen == 'T1') {
              expect(find.byWidgetPredicate((w) => w is CrudListScreen), findsOneWidget);
            } else if (screen == 'O3' || screen == 'T3') {
              expect(find.byType(DetailPageTemplate), findsOneWidget);
            } else {
              expect(find.byType(EntityEditor), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          });
        }
      }
    }
  }
}
