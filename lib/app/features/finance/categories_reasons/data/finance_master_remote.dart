import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';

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
