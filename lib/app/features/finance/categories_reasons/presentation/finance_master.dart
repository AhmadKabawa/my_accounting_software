import 'package:dartz/dartz.dart' hide State;
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';

enum FinanceMasterKind { expenseCategory, paymentReason }
enum FinanceMasterSort { name, code }
class FinanceMasterRow extends Equatable {
  const FinanceMasterRow({required this.id,required this.kind,required this.name,required this.active,this.code,this.glAccountId,this.glCode,this.appliesTo,this.paymentType});
  final int id; final FinanceMasterKind kind; final String name; final bool active;
  final String? code; final int? glAccountId; final String? glCode; final String? appliesTo; final String? paymentType;
  @override List<Object?> get props=>[id,kind,name,active,code,glAccountId,glCode,appliesTo,paymentType];
}
class FinanceMasterDraft {
  const FinanceMasterDraft({required this.kind,required this.name,this.code,this.glAccountId,this.appliesTo,this.paymentType});
  final FinanceMasterKind kind; final String name; final String? code; final int? glAccountId; final String? appliesTo; final String? paymentType;
  bool get valid {
    if(name.trim().isEmpty)return false;
    if(kind==FinanceMasterKind.expenseCategory)return name.trim().length<=100&&(code?.trim().length??0)<=50;
    const a={'PAYMENT','EXPENSE','ADJUSTMENT'};
    const p={'SUPPLIER_PAYMENT','CUSTOMER_RECEIPT','EMPLOYEE_PAYMENT','OWNER_WITHDRAWAL','OWNER_CONTRIBUTION','REFUND'};
    return name.trim().length<=150&&code!=null&&code!.trim().isNotEmpty&&code!.trim().length<=50&&a.contains(appliesTo)&&(paymentType==null||p.contains(paymentType));
  }
  Map<String,Object?> get json=>{'name':name.trim(),'code':kind==FinanceMasterKind.expenseCategory&&(code?.trim().isEmpty??true)?null:code?.trim(),'gl_account_id':glAccountId,
    if(kind==FinanceMasterKind.paymentReason)'applies_to':appliesTo,if(kind==FinanceMasterKind.paymentReason)'payment_type':paymentType};
}
class FinanceMasterQuery extends Equatable implements PagedQuery<FinanceMasterQuery>{
  const FinanceMasterQuery({this.kind=FinanceMasterKind.expenseCategory,this.search='',this.page=1,this.pageSize=25,this.sort=const SortCriteria.single(FinanceMasterSort.name)});
  final FinanceMasterKind kind; @override final String search; @override final int page; @override final int pageSize; final SortCriteria<FinanceMasterSort> sort;
  FinanceMasterQuery copyWith({FinanceMasterKind? kind,String? search,int? page,int? pageSize,SortCriteria<FinanceMasterSort>? sort})=>FinanceMasterQuery(kind:kind??this.kind,search:search??this.search,page:page??this.page,pageSize:pageSize??this.pageSize,sort:sort??this.sort);
  @override bool get hasActiveFilters=>search.isNotEmpty;
  @override FinanceMasterQuery withSearch(String v)=>copyWith(search:v,page:1);
  @override FinanceMasterQuery withPage(int v)=>copyWith(page:v);
  @override FinanceMasterQuery cleared()=>copyWith(search:'',page:1);
  @override List<Object?> get props=>[kind,search,page,pageSize,sort];
}
class FinanceGlAccount {const FinanceGlAccount(this.id,this.code,this.name);final int id;final String code;final String name;}
abstract interface class FinanceMasterRepository {
  Future<Either<Failure,PaginatedResult<FinanceMasterRow>>> page(FinanceMasterQuery q);
  Future<Either<Failure,List<FinanceGlAccount>>> glAccounts();
  Future<Either<Failure,FinanceMasterRow>> save(FinanceMasterDraft d,{FinanceMasterRow? original});
  Future<Either<Failure,FinanceMasterRow>> setActive(FinanceMasterRow row,bool active);
  Future<Either<Failure,List<FinanceMasterRow>>> paymentReasons({required String appliesTo,String? paymentType});
}
class FinanceMasterRemote {
  FinanceMasterRemote(this.api);final IApiClient api;
  static const categories=AppEndpoint('/rest/v1/expense_categories'),reasons=AppEndpoint('/rest/v1/payment_reasons'),gl=AppEndpoint('/rest/v1/gl_accounts');
  AppEndpoint endpoint(FinanceMasterKind k)=>k==FinanceMasterKind.expenseCategory?categories:reasons;
  String fields(FinanceMasterKind k)=>k==FinanceMasterKind.expenseCategory?'id,name,code,gl_account_id,is_active,gl_account:gl_accounts(id,code,name)':'id,name,code,gl_account_id,is_active,applies_to,payment_type,gl_account:gl_accounts(id,code,name)';
  FinanceMasterRow decode(FinanceMasterKind k,Map<String,Object?> j){final x=j['gl_account'];final g=x is Map<String,Object?>?x:null;return FinanceMasterRow(id:j['id'] as int,kind:k,name:j['name'] as String,active:j['is_active'] as bool,code:j['code'] as String?,glAccountId:j['gl_account_id'] as int?,glCode:g?['code'] as String?,appliesTo:j['applies_to'] as String?,paymentType:j['payment_type'] as String?);}
  Future<ApiResult<PaginatedResult<FinanceMasterRow>>> page(FinanceMasterQuery q){
    final p=PostgrestValue.escapeLike(q.search.trim());final o=q.sort.criteria.map((s)=>'${s.field.name}.${s.ascending?'asc':'desc'}').join(',');
    return api.getPaginated(endpoint(q.kind),fromJson:(j)=>decode(q.kind,j.cast<String,Object?>()),parser:PaginatedParserPresets.supabase,
      queryParameters:{'select':fields(q.kind),'order':'${o.isEmpty?'name.asc':o},id.asc',if(p.isNotEmpty)'or':'(name.ilike."*$p*",code.ilike."*$p*")'},page:q.page,limit:q.pageSize);
  }
  Future<ApiResult<List<FinanceGlAccount>>> glAccounts() async {
    final all = <FinanceGlAccount>[];
    var page = 1;
    while (true) {
      final response = await api.getPaginated<FinanceGlAccount>(
        gl,
        fromJson: (json) {
          final row = Map<String, Object?>.from(json);
          return FinanceGlAccount(
            row['id'] as int,
            row['code'] as String,
            row['name'] as String,
          );
        },
        parser: PaginatedParserPresets.supabase,
        queryParameters: {
          'select': 'id,code,name',
          'is_active': 'eq.true',
          'is_postable': 'eq.true',
          'order': 'code.asc,id.asc',
        },
        page: page,
        limit: 100,
      );
      if (response is ApiFailure<PaginatedResult<FinanceGlAccount>>) {
        return ApiFailure<List<FinanceGlAccount>>(response.exception);
      }
      final rows =
          (response as ApiSuccess<PaginatedResult<FinanceGlAccount>>).data;
      all.addAll(rows.items);
      if (!rows.hasNextPage) {
        return ApiSuccess<List<FinanceGlAccount>>(List.unmodifiable(all));
      }
      page++;
    }
  }
  Future<ApiResult<FinanceMasterRow>> save(FinanceMasterDraft d,FinanceMasterRow? old){
    final options=Options(headers:{'Prefer':'return=representation'});final q={'select':fields(d.kind),if(old!=null)'id':'eq.${old.id}'};
    FinanceMasterRow single(List<Object?> rows)=>PostgrestValue.single(rows,(j)=>decode(d.kind,j),what:'finance master');
    return old==null?api.post(endpoint(d.kind),data:d.json,queryParameters:q,options:options,fromJsonList:single):api.patch(endpoint(d.kind),data:d.json,queryParameters:q,options:options,fromJsonList:single);
  }
  Future<ApiResult<FinanceMasterRow>> active(FinanceMasterRow r,bool a)=>api.patch(endpoint(r.kind),data:{'is_active':a},queryParameters:{'select':fields(r.kind),'id':'eq.${r.id}'},options:Options(headers:{'Prefer':'return=representation'}),fromJsonList:(rows)=>PostgrestValue.single(rows,(j)=>decode(r.kind,j),what:'finance master'));
  Future<ApiResult<List<FinanceMasterRow>>> reasonsFor({required String appliesTo,String? paymentType})=>api.get(reasons,queryParameters:{'select':fields(FinanceMasterKind.paymentReason),'is_active':'eq.true','applies_to':'eq.$appliesTo',if(paymentType!=null)'or':'(payment_type.is.null,payment_type.eq.$paymentType)','order':'name.asc,id.asc'},fromJsonList:(rows)=>rows.map((v)=>decode(FinanceMasterKind.paymentReason,(v as Map).cast<String,Object?>())).toList());
}
class FinanceMasterRepositoryImpl implements FinanceMasterRepository{
  FinanceMasterRepositoryImpl(this.remote);final FinanceMasterRemote remote;
  Future<Either<Failure,T>> read<T>(Future<ApiResult<T>> req)async=>(await req).when(success:(v)=>Right<Failure,T>(v),failure:(e)=>Left<Failure,T>(e is ApiException&&e.errorCode=='23505'?const ValidationFailure(messageKey:FinanceMasterKeys.duplicate):ExceptionMapper.map(e)));
  @override Future<Either<Failure,PaginatedResult<FinanceMasterRow>>> page(FinanceMasterQuery q)=>read(remote.page(q));
  @override Future<Either<Failure,List<FinanceGlAccount>>> glAccounts()=>read(remote.glAccounts());
  @override Future<Either<Failure,FinanceMasterRow>> save(FinanceMasterDraft d,{FinanceMasterRow? original})async{
    if(!d.valid)return const Left(ValidationFailure(messageKey:FinanceMasterKeys.invalid));
    if(d.glAccountId!=null){final g=await glAccounts();if(!g.fold((_)=>false,(v)=>v.any((x)=>x.id==d.glAccountId)))return const Left(ValidationFailure(messageKey:FinanceMasterKeys.invalidGl));}
    return read(remote.save(d,original));
  }
  @override Future<Either<Failure,FinanceMasterRow>> setActive(FinanceMasterRow r,bool a)=>read(remote.active(r,a));
  @override Future<Either<Failure,List<FinanceMasterRow>>> paymentReasons({required String appliesTo,String? paymentType})=>read(remote.reasonsFor(appliesTo:appliesTo,paymentType:paymentType));
}
class FinanceMasterCubit extends PagedListCubit<FinanceMasterRow,FinanceMasterQuery,PagedMutationKind>{
  FinanceMasterCubit(this.repository,this.access,FlashMessages m):super(initialQuery:const FinanceMasterQuery(),flashMessages:m);
  final FinanceMasterRepository repository;final AccessCubit access;
  bool get canManage=>access.state.isReady&&access.canAny([Permissions.finance.manage,Permissions.accounting.manage]);
  @override Future<Either<Failure,PaginatedResult<FinanceMasterRow>>> fetch(FinanceMasterQuery q)=>repository.page(q);
  @override Future<Either<Failure,Unit>> deleteItem(FinanceMasterRow r)async=>const Left(ValidationFailure());
  @override AppKey get deletedMessageKey=>CommonKeys.save;
  @override PagedMutationKind buildMutationEffect(PagedMutationKind k)=>k;
  Future<void> setKind(FinanceMasterKind k)=>applyQueryAndLoad(state.query.copyWith(kind:k,page:1));
  Future<void> setQuery(FinanceMasterQuery q)=>applyQueryAndLoad(q);
  Future<Either<Failure,FinanceMasterRow>> save(FinanceMasterDraft d,{FinanceMasterRow? original})async{
    if(!canManage)return const Left(PermissionFailure());final r=await repository.save(d,original:original);if(!isClosed&&r.isRight())await reloadAfterMutation(original==null?PagedMutationKind.created:PagedMutationKind.updated);return r;
  }
  Future<Either<Failure,Unit>> toggle(FinanceMasterRow r)async{
    if(!canManage)return const Left(PermissionFailure());
    return runMutation(()=>repository.setActive(r,!r.active).then((v)=>v.map((_)=>unit)),kind:PagedMutationKind.statusChanged,successMessage:FinanceMasterKeys.changed,rowId:r.id);
  }
}
class FinanceMasterPage extends StatelessWidget{
  const FinanceMasterPage({super.key,this.createCubit});
  final FinanceMasterCubit Function()? createCubit;
  @override Widget build(BuildContext context)=>Scaffold(body:CrudListScreen<FinanceMasterRow,FinanceMasterQuery,FinanceMasterCubit,PagedMutationKind>(config:config(createCubit??()=>sl<FinanceMasterCubit>())));
}
CrudListConfig<FinanceMasterRow,FinanceMasterQuery,FinanceMasterCubit,PagedMutationKind> config(FinanceMasterCubit Function() createCubit)=>CrudListConfig(
 screenId:'finance.categories-reasons',titleKey:FinanceMasterKeys.title,manageAccess:Permission.anyOf([Permissions.finance.manage,Permissions.accounting.manage]),
 searchHintKey:FinanceMasterKeys.search,addLabelKey:FinanceMasterKeys.add,createCubit:createCubit,rowId:(r)=>r.id,itemLabel:(r)=>r.name,
 sort:CrudSortConfig(options:[FilterBarSortOption(key:'name',label:FinanceMasterKeys.name),FilterBarSortOption(key:'code',label:FinanceMasterKeys.code)],
 current:(q)=>[for(final s in q.sort.criteria)FilterBarSort(s.field.name,s.ascending)],tableKey:(q)=>q.sort.criteria.first.field.name,tableAscending:(q)=>q.sort.criteria.first.ascending,
 apply:(c,s)=>c.setQuery(c.state.query.copyWith(page:1,sort:SortCriteria.of([for(final x in s)SortCriterion(FinanceMasterSort.values.byName(x.key),x.ascending?SortDirection.ascending:SortDirection.descending)]))),
 applyTable:(c,s)=>c.setQuery(c.state.query.copyWith(page:1,sort:SortCriteria.single(FinanceMasterSort.values.byName(s.key),direction:s.ascending?SortDirection.ascending:SortDirection.descending)))),
 filterControls:(s)=>[Wrap(spacing:8,children:[
 AppButton(FinanceMasterKeys.expenseCategories,variant:s.state.query.kind==FinanceMasterKind.expenseCategory?AppButtonVariant.primary:AppButtonVariant.outlined,onPressed:()=>s.cubit.setKind(FinanceMasterKind.expenseCategory)),
 AppButton(FinanceMasterKeys.paymentReasons,variant:s.state.query.kind==FinanceMasterKind.paymentReason?AppButtonVariant.primary:AppButtonVariant.outlined,onPressed:()=>s.cubit.setKind(FinanceMasterKind.paymentReason))])],
 activeFilters:(_)=>const [],breadcrumb:(_)=>const SizedBox.shrink(),onAdd:(ctx)=>edit(ctx,ctx.read<FinanceMasterCubit>()),
 capabilities:const CrudCapabilities(duplicate:false,bulkSelection:false,showRowActions:false),viewModes:const [AppViewMode.cards,AppViewMode.table],onPageSizeChanged:(c,n)=>c.setQuery(c.state.query.copyWith(page:1,pageSize:n)),
 dataSection:(d)=>CrudDataSection<FinanceMasterRow,FinanceMasterQuery,FinanceMasterCubit>(data:d,labels:const CrudLabels(edit:FinanceMasterKeys.edit),icon:AppIcons.cash,emptyTitleKey:FinanceMasterKeys.empty,emptyDescriptionKey:FinanceMasterKeys.emptyDescription,noResultsTitleKey:FinanceMasterKeys.noResults,noResultsDescriptionKey:FinanceMasterKeys.emptyDescription,
 columns:[DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.name,sortKey:'name',priority:DataTableColumnPriority.primary,cellBuilder:(_,r)=>AppText.raw(r.name)),
 DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.code,sortKey:'code',cellBuilder:(_,r)=>AppText.raw(r.code??FinanceMasterKeys.notSet.tr())),
 if(d.query.kind==FinanceMasterKind.paymentReason)DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.appliesTo,cellBuilder:(_,r)=>AppText.raw(r.appliesTo??FinanceMasterKeys.notSet.tr())),
 if(d.query.kind==FinanceMasterKind.paymentReason)DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.paymentType,cellBuilder:(_,r)=>AppText.raw(r.paymentType??FinanceMasterKeys.notSet.tr())),
 DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.glAccount,cellBuilder:(_,r)=>AppText.raw(r.glCode??FinanceMasterKeys.notSet.tr()))],
 cardBuilder:(_,r)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[AppText.raw(r.name),AppText.raw(r.code??FinanceMasterKeys.notSet.tr()),if(r.appliesTo!=null)AppText.raw(r.appliesTo!),if(r.paymentType!=null)AppText.raw(r.paymentType!),AppText.raw(r.glCode??FinanceMasterKeys.notSet.tr()),AppBadge(label:r.active?FinanceMasterKeys.active:FinanceMasterKeys.inactive)]),
 extraRowActions:(ctx,r)=>d.cubit.canManage?[AppRowAction(icon:AppIcons.edit,labelKey:FinanceMasterKeys.edit,onPressed:()=>edit(ctx,d.cubit,r)),AppRowAction(icon:r.active?AppIcons.close:AppIcons.check,labelKey:r.active?FinanceMasterKeys.deactivate:FinanceMasterKeys.activate,onPressed:()=>toggle(ctx,d.cubit,r))]:[]));
Future<void> edit(BuildContext ctx,FinanceMasterCubit c,[FinanceMasterRow? r])async{if(!c.canManage)return;await showAppFormDialog<FinanceMasterRow>(ctx,(_)=>FinanceMasterEditor(cubit:c,original:r));}
Future<void> toggle(BuildContext ctx,FinanceMasterCubit c,FinanceMasterRow r) async { await showConfirmDialog(ctx,titleKey:r.active?FinanceMasterKeys.deactivate:FinanceMasterKeys.activate,messageKey:FinanceMasterKeys.confirmStatus,severity:ConfirmDialogSeverity.warning,onConfirm:()async=>(await c.toggle(r)).fold((f)=>f.messageKey,(_)=>null)); }
class FinanceMasterEditor extends StatefulWidget{const FinanceMasterEditor({super.key,required this.cubit,this.original});final FinanceMasterCubit cubit;final FinanceMasterRow? original;@override State<FinanceMasterEditor> createState()=>_FinanceMasterEditorState();}
class _FinanceMasterEditorState extends State<FinanceMasterEditor>{
 late final TextEditingController name,code;late final Future<Either<Failure,List<FinanceGlAccount>>> gl;String? applies,payment;int? glId;bool busy=false,dirty=false;AppKey? error;
 static const av=['PAYMENT','EXPENSE','ADJUSTMENT'];static const pv=['SUPPLIER_PAYMENT','CUSTOMER_RECEIPT','EMPLOYEE_PAYMENT','OWNER_WITHDRAWAL','OWNER_CONTRIBUTION','REFUND'];
 @override void initState(){super.initState();final r=widget.original;name=TextEditingController(text:r?.name??'');code=TextEditingController(text:r?.code??'');applies=r?.appliesTo;payment=r?.paymentType;glId=r?.glAccountId;gl=widget.cubit.repository.glAccounts();}
 @override void dispose(){name.dispose();code.dispose();super.dispose();}
 void changed(){setState((){dirty=true;error=null;});}
 Future<void> save()async{final d=FinanceMasterDraft(kind:widget.cubit.state.query.kind,name:name.text,code:code.text,glAccountId:glId,appliesTo:applies,paymentType:payment);if(!d.valid){setState(()=>error=FinanceMasterKeys.invalid);return;}setState(()=>busy=true);final r=await widget.cubit.save(d,original:widget.original);if(!mounted)return;r.fold((f)=>setState((){busy=false;error=f.messageKey;}),(v)=>Navigator.of(context).pop(v));}
 @override Widget build(BuildContext context)=>AppFormDialog(titleKey:widget.original==null?FinanceMasterKeys.add:FinanceMasterKeys.edit,isEditing:widget.original!=null,dirty:dirty,busy:busy,saveEnabled:!busy&&widget.cubit.canManage,errorKey:error,onSave:save,child:Form(onChanged:changed,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 AppTextField(controller:name,labelKey:FinanceMasterKeys.name,enabled:!busy),AppTextField(controller:code,labelKey:FinanceMasterKeys.code,enabled:!busy),
 if(widget.cubit.state.query.kind==FinanceMasterKind.paymentReason)...[
 DropdownButtonFormField<String>(value:applies,decoration:InputDecoration(labelText:FinanceMasterKeys.appliesTo.tr()),items:[for(final v in av)DropdownMenuItem(value:v,child:Text(v))],onChanged:busy?null:(v){applies=v;changed();}),
 DropdownButtonFormField<String>(value:payment,decoration:InputDecoration(labelText:FinanceMasterKeys.paymentTypeOptional.tr()),items:[DropdownMenuItem<String>(value:null,child:Text(FinanceMasterKeys.notSet.tr())),for(final v in pv)DropdownMenuItem(value:v,child:Text(v))],onChanged:busy?null:(v){payment=v;changed();})],
 FutureBuilder<Either<Failure,List<FinanceGlAccount>>>(future:gl,builder:(ctx,s){final list=s.data?.fold((_)=>const <FinanceGlAccount>[],(v)=>v)??const <FinanceGlAccount>[];return DropdownButtonFormField<int?>(value:list.any((x)=>x.id==glId)?glId:null,decoration:InputDecoration(labelText:FinanceMasterKeys.glAccountActivePostable.tr()),items:[DropdownMenuItem<int?>(value:null,child:Text(FinanceMasterKeys.notSet.tr())),for(final x in list)DropdownMenuItem<int?>(value:x.id,child:Text('${x.code} — ${x.name}'))],onChanged:busy||!s.hasData?null:(v){glId=v;changed();});})
 ])));
}
class PaymentReasonPicker{
 const PaymentReasonPicker(this.repository);final FinanceMasterRepository repository;
 Future<Either<Failure,List<FinanceMasterRow>>> load({required String appliesTo,String? paymentType})=>repository.paymentReasons(appliesTo:appliesTo,paymentType:paymentType);
}
