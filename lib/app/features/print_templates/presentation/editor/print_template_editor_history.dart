import 'package:accounting_software/app/core/platform/print/print.dart';

/// Immutable command history for a single template-editing session.
final class PrintTemplateEditorHistory {
  PrintTemplateEditorHistory(PrintTemplate initial)
    : _initial = initial,
      _current = initial;

  PrintTemplate _initial;
  PrintTemplate _current;
  final List<PrintTemplate> _undo = [];
  final List<PrintTemplate> _redo = [];

  PrintTemplate get value => _current;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  bool get isDirty => _current != _initial;

  void apply(PrintTemplate next) {
    if (next == _current) return;
    _undo.add(_current);
    if (_undo.length > 100) _undo.removeAt(0);
    _current = next;
    _redo.clear();
  }

  bool undo() {
    if (_undo.isEmpty) return false;
    _redo.add(_current);
    _current = _undo.removeLast();
    return true;
  }

  bool redo() {
    if (_redo.isEmpty) return false;
    _undo.add(_current);
    _current = _redo.removeLast();
    return true;
  }

  void insert(PrintTemplateElement element, {int? at}) {
    if (_current.elements.length >= PrintTemplateLimits.maxElements) return;
    final elements = [..._current.elements];
    final index = (at ?? elements.length).clamp(0, elements.length).toInt();
    elements.insert(index, element);
    apply(_current.copyWith(elements: elements));
  }

  void replace(int index, PrintTemplateElement element) {
    if (index < 0 || index >= _current.elements.length) return;
    final elements = [..._current.elements]..[index] = element;
    apply(_current.copyWith(elements: elements));
  }

  void remove(int index) {
    if (index < 0 || index >= _current.elements.length) return;
    final elements = [..._current.elements]..removeAt(index);
    apply(_current.copyWith(elements: elements));
  }

  void duplicate(int index) {
    if (index < 0 ||
        index >= _current.elements.length ||
        _current.elements.length >= PrintTemplateLimits.maxElements) {
      return;
    }
    final elements = [..._current.elements];
    elements.insert(index + 1, elements[index]);
    apply(_current.copyWith(elements: elements));
  }

  void move(int from, int to) {
    if (from < 0 ||
        from >= _current.elements.length ||
        to < 0 ||
        to >= _current.elements.length ||
        from == to) {
      return;
    }
    final elements = [..._current.elements];
    final element = elements.removeAt(from);
    elements.insert(to, element);
    apply(_current.copyWith(elements: elements));
  }

  void markSaved(PrintTemplate saved) {
    _initial = saved;
    _current = saved;
    _undo.clear();
    _redo.clear();
  }
}
