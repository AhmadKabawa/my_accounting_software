import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import '../domain/count_catalog.dart';
import '../domain/count_summary.dart';
import '../domain/stock_adjustment.dart';
import 'count_editor_cubit.dart';
import 'count_keys.dart';

class CountSummaryBar extends StatelessWidget{
  const CountSummaryBar({super.key,required this.draft,required this.catalog});
  final CountDraft draft;
  final CountCatalog catalog;
  @override
  Widget build(BuildContext context){
    final summary=countSummary(draft.lines.values,catalog);
    String unit(int? id)=>catalog.variants.values.where((v)=>v.unitId==id).firstOrNull?.unit??
      CountKeys.unitUnknown.tr(context:context);
    return StickySummaryBar(items:[
      StickySummaryItem(label:CountKeys.itemCount,value:AppText.raw(draft.lines.length.toString())),
      StickySummaryItem(label:CountKeys.uncounted,value:AppText.raw(draft.uncounted.toString())),
      for(final entry in summary.entries)...[
        StickySummaryItem(label:CountKeys.gain,value:AppText.raw('${entry.value.gain} ${unit(entry.key)}')),
        StickySummaryItem(label:CountKeys.shortage,value:AppText.raw('${entry.value.loss} ${unit(entry.key)}')),
        StickySummaryItem(label:CountKeys.net,value:AppText.raw('${entry.value.gain-entry.value.loss} ${unit(entry.key)}')),
      ],
    ]);
  }
}

class CountLines extends StatefulWidget {
  const CountLines({super.key,required this.draft,required this.catalog,this.editor});
  final CountDraft draft;
  final CountCatalog catalog;
  final CountEditorCubit? editor;
  @override
  State<CountLines> createState()=>_CountLinesState();
}
class _CountLinesState extends State<CountLines>{
  CountFilter _filter=CountFilter.all;
  CountSort _sort=CountSort.difference;
  final _search=TextEditingController();
  final _expanded=<int>{};
  List<int> _order=[];
  int? _lastHighlight;
  bool _resort=true;
  @override
  void dispose(){_search.dispose();super.dispose();}
  @override
  Widget build(BuildContext context){
    final editor=widget.editor;
    final all=widget.draft.lines.values;
    final groups=<int,List<CountLine>>{};
    final fresh=editor?.highlighted;
    if(fresh!=null && fresh!=_lastHighlight){
      _lastHighlight=fresh;
      _expanded.add(widget.catalog.variants[fresh]?.product??fresh);
    }
    for(final l in all){
      final v=widget.catalog.variants[l.variantId];
      if(!l.matches(_filter))continue;
      final product=v?.product??l.variantId;
      final name=widget.catalog.products[product]??'';
      if(!('$name ${v?.label??l.variantId}').toLowerCase().contains(_search.text.trim().toLowerCase()))continue;
      (groups[product]??=[]).add(l);
    }
    if(_resort){
      _order=groups.keys.toList();
      _order.sort((a,b){
        if(_sort==CountSort.difference){
          final ad=groups[a]!.any((l)=>l.matches(CountFilter.difference));
          final bd=groups[b]!.any((l)=>l.matches(CountFilter.difference));
          if(ad!=bd)return ad?-1:1;
        }
        if(_sort==CountSort.recent)return groups.keys.toList().indexOf(b).compareTo(groups.keys.toList().indexOf(a));
        return (widget.catalog.products[a]??'').compareTo(widget.catalog.products[b]??'');
      });
      _resort=false;
    }
    _order=[..._order.where(groups.containsKey),...groups.keys.where((id)=>!_order.contains(id))];
    String label(AppKey k)=>k.tr(context:context);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,spacing:context.ui.spacing.sm,children:[
      AppTextField(controller:_search,labelKey:CountKeys.lineSearch,onChanged:(_)=>setState(()=>_resort=true)),
      CoreEntityPickerField<CountFilter>(label:label(CountKeys.difference),selected:[_filter],clearable:false,
        options:[for(final f in CountFilter.values)
          if(f!=CountFilter.missingCost || editor?.attemptedCost==true)
          AppEntityOption(value:f,label:label(CountKeys.filterKey(f)))],
        onChanged:(v)=>setState((){_filter=v.firstOrNull??CountFilter.all;_resort=true;})),
      CoreEntityPickerField<CountSort>(label:label(CountKeys.type),selected:[_sort],clearable:false,
        options:[AppEntityOption(value:CountSort.difference,label:label(CountKeys.difference)),
          AppEntityOption(value:CountSort.product,label:label(CountKeys.product)),
          AppEntityOption(value:CountSort.recent,label:label(CountKeys.recent))],
        onChanged:(v)=>setState((){_sort=v.firstOrNull??CountSort.difference;_resort=true;})),
      if(groups.isEmpty) const AppText(CountKeys.noResults),
      for(final product in _order)
        _CountGroup(key:ValueKey(product),name:widget.catalog.products[product]??product.toString(),
          lines:groups[product]!,catalog:widget.catalog,editor:editor,
          expanded:_expanded.contains(product),
          onToggle:()=>setState(()=>_expanded.contains(product)?_expanded.remove(product):_expanded.add(product)),
          onCommitted:()=>setState(()=>_resort=true)),
    ]);
  }
}
class _CountGroup extends StatefulWidget{
  const _CountGroup({super.key,required this.name,required this.lines,required this.catalog,
    required this.expanded,required this.onToggle,required this.onCommitted,this.editor});
  final String name;
  final List<CountLine> lines;
  final CountCatalog catalog;
  final CountEditorCubit? editor;
  final bool expanded;
  final VoidCallback onToggle,onCommitted;
  @override
  State<_CountGroup> createState()=>_CountGroupState();
}
class _CountGroupState extends State<_CountGroup>{
  int? _color,_size;
  @override
  Widget build(BuildContext context){
    final variants=widget.lines.map((l)=>widget.catalog.variants[l.variantId]).whereType<CountVariant>();
    final colors={for(final v in variants)if(v.colorId!=null)v.colorId!:v.color??''};
    final sizes={for(final v in variants)if(v.sizeId!=null)v.sizeId!:v.size??''};
    final identity=AppText.raw('${widget.name} (${widget.lines.length})');
    return AppCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,spacing:context.ui.spacing.sm,children:[
      if(sl.isRegistered<ProductLineDocumentAdapter>())
        sl<ProductLineDocumentAdapter>().stockCountLine(identity:identity,expanded:widget.expanded,onToggle:widget.onToggle)
      else AppCard(onTap:widget.onToggle,child:identity),
      if(widget.expanded)...[
        if(colors.isNotEmpty) CoreEntityPickerField<int>(label:CountKeys.noColor.tr(context:context),
          selected:_color==null?[]:[_color!],options:[for(final e in colors.entries)AppEntityOption(value:e.key,label:e.value)],
          onChanged:(v)=>setState(()=>_color=v.firstOrNull)),
        if(sizes.isNotEmpty) CoreEntityPickerField<int>(label:CountKeys.noSize.tr(context:context),
          selected:_size==null?[]:[_size!],options:[for(final e in sizes.entries)AppEntityOption(value:e.key,label:e.value)],
          onChanged:(v)=>setState(()=>_size=v.firstOrNull)),
        for(final line in widget.lines)
          if((_color==null || widget.catalog.variants[line.variantId]?.colorId==_color) &&
             (_size==null || widget.catalog.variants[line.variantId]?.sizeId==_size))
            CountLineCard(key:ValueKey(line.variantId),line:line,variant:widget.catalog.variants[line.variantId],
              editor:widget.editor,onCommitted:widget.onCommitted),
      ],
    ]));
  }
}

class CountLineCard extends StatefulWidget{
  const CountLineCard({super.key,required this.line,required this.variant,this.editor,required this.onCommitted});
  final CountLine line;
  final CountVariant? variant;
  final CountEditorCubit? editor;
  final VoidCallback onCommitted;
  @override
  State<CountLineCard> createState()=>_CountLineCardState();
}
class _CountLineCardState extends State<CountLineCard>{
  late final _count=TextEditingController(text:widget.line.counted?.toString()??'');
  late final _notes=TextEditingController(text:widget.line.notes);
  late final _cost=TextEditingController(text:widget.line.overrideCost?.toString()??'');
  final _focus=FocusNode();
  @override
  void initState(){super.initState();_focus.addListener(_focusChanged);}
  void _focusChanged(){if(!_focus.hasFocus)widget.onCommitted();}
  @override
  void didUpdateWidget(covariant CountLineCard oldWidget){
    super.didUpdateWidget(oldWidget);
    if(!_focus.hasFocus && _count.text!=(widget.line.counted?.toString()??''))_count.text=widget.line.counted?.toString()??'';
  }
  @override
  void dispose(){_focus.removeListener(_focusChanged);_focus.dispose();_count.dispose();_notes.dispose();_cost.dispose();super.dispose();}
  void _quantity(String text){
    final value=Decimal.tryParse(text);
    widget.line.counted=value!=null && value>=Decimal.zero && value.scale<=4?value:null;
    widget.editor?.changed();
  }
  @override
  Widget build(BuildContext context){
    final l=widget.line;
    final editor=widget.editor;
    final editable=editor!=null && !editor.busy;
    final type=l.difference==null?CountKeys.uncounted:l.difference!>Decimal.zero?CountKeys.gain:
      l.difference!<Decimal.zero?CountKeys.shortage:CountKeys.matching;
    return AppCard(selected:editor?.highlighted==l.variantId,child:Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,spacing:context.ui.spacing.sm,children:[
        AppText.raw(widget.variant?.label??l.variantId.toString()),
        Wrap(spacing:context.ui.spacing.md,children:[
          AppText.raw('${CountKeys.expected.tr(context:context)}: ${l.expected}'),
          if(l.previousExpected!=null)AppText.raw('${l.previousExpected} → ${l.expected}'),
          if(editor==null)AppText.raw('${CountKeys.counted.tr(context:context)}: ${l.counted??"—"}'),
          AppBadge(label:type,tone:type==CountKeys.gain?AppBadgeTone.success:type==CountKeys.shortage?AppBadgeTone.error:AppBadgeTone.neutral),
          AppText.raw(l.difference==null?'—':l.difference!>Decimal.zero?'+${l.difference}':'${l.difference}'),
        ]),
        if(editor!=null)...[
          Row(children:[
            Expanded(child:AppTextField(controller:_count,labelKey:CountKeys.counted,focusNode:_focus,
              enabled:editable,keyboardType:const TextInputType.numberWithOptions(decimal:true),
              onChanged:_quantity,onSubmitted:(){widget.onCommitted();FocusScope.of(context).nextFocus();})),
            AppIconButton(const AppIconData.material(Icons.remove),tooltipKey:CountKeys.shortage,onPressed:editable?(){
              final value=(l.counted??Decimal.zero)-Decimal.one;
              _count.text=(value<Decimal.zero?Decimal.zero:value).toString();_quantity(_count.text);
            }:null),
            AppIconButton(AppIcons.add,tooltipKey:CountKeys.gain,onPressed:editable?(){
              _count.text=((l.counted??Decimal.zero)+Decimal.one).toString();_quantity(_count.text);
            }:null),
            AppIconButton(AppIcons.delete,tooltipKey:CountKeys.delete,onPressed:editable?(){
              editor.draft.lines.remove(l.variantId);editor.changed();
            }:null),
          ]),
          AppTextField(controller:_notes,labelKey:CountKeys.notes,enabled:editable,onChanged:(v){l.notes=v;editor.changed();}),
          if(l.missingCost)...[
            if(editor.scope.canCosts && editor.baseCurrency!=null)...[
              AppText.raw(editor.baseCurrency!),
              AppTextField(controller:_cost,labelKey:CountKeys.unitCost,enabled:editable,
                keyboardType:const TextInputType.numberWithOptions(decimal:true),onChanged:(v){
                  final cost=Decimal.tryParse(v);
                  l.overrideCost=cost!=null && cost>=Decimal.zero && cost.scale<=4?cost:null;editor.changed();
                }),
            ]else const AppText(CountKeys.needCostPermission),
          ],
        ]else if(l.notes.isNotEmpty)AppText.raw(l.notes),
      ]));
  }
}
