import 'package:flutter/foundation.dart';
import '../domain/reorder_level.dart';

class ReorderDraft extends ChangeNotifier {
  final _edits=<int,LevelEdit>{};
  List<LevelEdit> get edits=>List.unmodifiable(_edits.values);
  LevelEdit? of(int variant)=>_edits[variant];
  bool _busy=false;
  bool get busy=>_busy;
  bool get dirty=>_edits.isNotEmpty;
  bool get valid=>_edits.values.every((e)=>e.valid);
  void setBusy(bool value){_busy=value;notifyListeners();}
  void change(ReorderLevel row,{String? minimum,String? reorder}){
    if(busy)return;
    final edit=_edits[row.variantId]??LevelEdit.fromRow(row);
    if(minimum!=null)edit.minText=minimum;
    if(reorder!=null)edit.reorderText=reorder;
    _store(edit);
    notifyListeners();
  }
  void stage(Iterable<LevelEdit> changes){
    if(busy)return;
    for(final edit in changes){_store(edit);}
    notifyListeners();
  }
  void _store(LevelEdit edit){
    if(edit.changed){_edits[edit.variantId]=edit;}else{_edits.remove(edit.variantId);}
  }
  void removeSaved(Iterable<int> ids){
    for(final id in ids){_edits.remove(id);}
    notifyListeners();
  }
  void discard(){
    if(busy)return;
    _edits.clear();notifyListeners();
  }
}
