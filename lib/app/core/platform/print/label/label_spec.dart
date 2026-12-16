import 'package:equatable/equatable.dart';

import 'label_element.dart';

/// Immutable vertical content definition for one physical label.
final class LabelSpec extends Equatable {
  LabelSpec({required List<LabelElement> elements})
    : elements = List.unmodifiable(elements);

  final List<LabelElement> elements;

  @override
  List<Object?> get props => [elements];
}
