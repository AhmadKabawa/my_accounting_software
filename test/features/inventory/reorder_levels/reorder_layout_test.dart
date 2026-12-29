import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/data/reorder_repository.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_level.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_query.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_keys.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_page.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';
import 'reorder_fixtures.dart';

class _Access extends Mock implements AccessRepository{}
class _Settings extends Mock implements AppSettingsManager{}
class _Api extends Fake implements IApiClient{}
class _Repository extends ReorderRepository{
  _Repository():super(_Api());
  @override
  Future<Either<Failure,PaginatedResult<ReorderLevel>>> list(ReorderQuery q,ReorderScope scope,{CancelToken? token})async=>
    Right(PaginatedResult(items:[row(warehouse:q.warehouse!)],totalCount:1,currentPage:1,totalPages:1));
  @override
  Future<int?> count(ReorderQuery q,ReorderScope scope)async=>1;
  @override
  Future<Either<Failure,List<ReorderOption>>> options(String table,ReorderScope scope)async=>const Right([(id:1,name:'Option')]);
}
void main(){
  for(final width in [360.0,900.0,1200.0]){
    for(final direction in TextDirection.values){
      for(final dark in [false,true]){
        testWidgets('B9 reorder list $width $direction dark=$dark',(tester)async{
          final previousPlatform=debugDefaultTargetPlatformOverride;
          final previousErrorHandler=FlutterError.onError;
          debugDefaultTargetPlatformOverride=TargetPlatform.windows;
          // Preserve Flutter's usual exception collection, but retain the
          // offending widget and constraints in CI if a layout check fails.
          FlutterError.onError=(details){
            FlutterError.presentError(details);
            previousErrorHandler?.call(details);
          };
          try {
            useTranslations(Locale(direction==TextDirection.rtl?'ar':'en'));
            final api=_Access();
            when(api.getMyAccess).thenAnswer((_)async=>Right(fixtureScope().snapshot!));
            final access=AccessCubit(getMyAccess:GetMyAccessUseCase(api));await access.load();
            final settings=_Settings();
            when(()=>settings.getViewMode(any(),deviceClass:any(named:'deviceClass')))
              .thenAnswer((_)async=>width==360?'cards':'table');
            sl.registerSingleton<AppSettingsManager>(settings);
            addTearDown(()async{await sl.unregister<AppSettingsManager>();await access.close();});
            await pumpScreenMatrix(tester,width:width,direction:direction,dark:dark,
              home:Scaffold(body:ReorderPage(repository:_Repository(),access:access,
                messages:FlashMessages(),launcher:(_,_)async{},contextWarehouse:1)));
            expect(find.byWidgetPredicate((w)=>w is CrudListScreen),findsOneWidget);
            final warehouseLabel = direction == TextDirection.rtl
                ? ReorderKeys.warehouseLevelScope.ar
                : ReorderKeys.warehouseLevelScope.en;
            expect(find.text('$warehouseLabel *'), findsOneWidget);
            final inputs=tester.widgetList<AppTextField>(find.byType(AppTextField))
              .where((f)=>f.labelKey==ReorderKeys.minimum||f.labelKey==ReorderKeys.reorder).toList();
            final copyAction=find.byWidgetPredicate((w)=>w is AppButton&&w.labelKey==ReorderKeys.copy);
            if(width==360){
              expect(inputs,isEmpty);
              expect(copyAction,findsNothing);
            }else{
              expect(inputs,hasLength(2));
              expect(copyAction,findsOneWidget);
              inputs.singleWhere((f)=>f.labelKey==ReorderKeys.minimum).onChanged!('0');
              await tester.pumpAndSettle();
              expect(find.text(direction==TextDirection.rtl?ReorderKeys.dirty.ar:ReorderKeys.dirty.en),findsOneWidget);
              expect(tester.takeException(),isNull);
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          } finally {
            // Widget-test invariants run before addTearDown callbacks.
            FlutterError.onError=previousErrorHandler;
            debugDefaultTargetPlatformOverride=previousPlatform;
          }
        });
      }
    }
  }
}
