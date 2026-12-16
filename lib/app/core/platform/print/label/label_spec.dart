import 'label_element.dart';

/// Immutable vertical content definition for one physical label.
final class LabelSpec {
  LabelSpec({required List<LabelElement> elements})
    : elements = List.unmodifiable(elements);

  final List<LabelElement> elements;
}
