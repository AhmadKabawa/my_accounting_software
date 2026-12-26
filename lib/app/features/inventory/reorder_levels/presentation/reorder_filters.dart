import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart' hide State;
import '../data/reorder_repository.dart';
import '../domain/reorder_query.dart';
import 'reorder_cubit.dart';
import 'reorder_keys.dart';

List<Widget> reorderFilters(ReorderCubit cubit,ReorderQuery q)=>[
  _LookupFilter(cubit:cubit,table:'categories',label:ReorderKeys.category,selected:q.category,
    change:(id)=>cubit.setQuery(cubit.state.query.change(category:id,clearCategory:id==null))),
  _LookupFilter(cubit:cubit,table:'colors',label:ReorderKeys.color,selected:q.color,
    change:(id)=>cubit.setQuery(cubit.state.query.change(color:id,clearColor:id==null))),
  _LookupFilter(cubit:cubit,table:'sizes',label:ReorderKeys.size,selected:q.size,
    change:(id)=>cubit.setQuery(cubit.state.query.change(size:id,clearSize:id==null))),
  Builder(builder:(context)=>CoreEntityPickerField<ReorderStatus>(
    label:ReorderKeys.status.tr(context:context),selected:q.status==null?[]:[q.status!],
    options:[for(final status in ReorderStatus.values)
      AppEntityOption(value:status,label:ReorderKeys.statusKey(status).tr(context:context))],
    onChanged:(v)=>cubit.setQuery(cubit.state.query.change(status:v.firstOrNull,clearStatus:v.isEmpty)))),
];

List<FilterBarFilter> reorderChips(BuildContext context,ReorderCubit c,ReorderQuery q)=>[
  if(q.category!=null) FilterBarFilter(id:'category',label:ReorderKeys.category,value:c.optionLabel('categories',q.category!),
    onRemove:()=>c.setQuery(c.state.query.change(clearCategory:true))),
  if(q.color!=null) FilterBarFilter(id:'color',label:ReorderKeys.color,value:c.optionLabel('colors',q.color!),
    onRemove:()=>c.setQuery(c.state.query.change(clearColor:true))),
  if(q.size!=null) FilterBarFilter(id:'size',label:ReorderKeys.size,value:c.optionLabel('sizes',q.size!),
    onRemove:()=>c.setQuery(c.state.query.change(clearSize:true))),
  if(q.status!=null) FilterBarFilter(id:'status',label:ReorderKeys.status,value:ReorderKeys.statusKey(q.status!).tr(context:context),
    onRemove:()=>c.setQuery(c.state.query.change(clearStatus:true))),
];

class _LookupFilter extends StatefulWidget {
  const _LookupFilter({required this.cubit,required this.table,required this.label,required this.selected,required this.change});
  final ReorderCubit cubit;
  final String table;
  final ReorderKeys label;
  final int? selected;
  final ValueChanged<int?> change;
  @override
  State<_LookupFilter> createState()=>_LookupFilterState();
}
class _LookupFilterState extends State<_LookupFilter> {
  @override
  Widget build(BuildContext context)=>FutureBuilder<Either<Failure,List<ReorderOption>>>(
    future:widget.cubit.options(widget.table),
    builder:(context,snapshot){
      final result=snapshot.data;
      final rows=result?.fold((_)=>const <ReorderOption>[],(r)=>r)??const <ReorderOption>[];
      return CoreEntityPickerField<int>(label:widget.label.tr(context:context),
        options:[for(final row in rows)AppEntityOption(value:row.id,label:row.name)],
        selected:widget.selected==null?[]:[widget.selected!],
        isLoading:snapshot.connectionState==ConnectionState.waiting,
        loadError:result?.fold((f)=>f.messageKey.tr(context:context),(_)=>null),
        onRetry:()=>setState(()=>widget.cubit.retryOptions(widget.table)),
        onChanged:(v)=>widget.change(v.firstOrNull));
    });
}
