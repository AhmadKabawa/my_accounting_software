import 'dart:collection';

import 'package:equatable/equatable.dart';

class QuickCreateDraft extends Equatable {
  QuickCreateDraft({
    required this.name,
    this.code,
    Map<String, Object?>? extras,
  }) : extras = UnmodifiableMapView<String, Object?>(
         Map<String, Object?>.of(extras ?? const {}),
       );

  final String name;
  final String? code;

  /// Additional owner-defined values. The map is shallowly immutable.
  final Map<String, Object?> extras;

  @override
  List<Object?> get props => [name, code, extras];
}

class QuickCreateResult extends Equatable {
  QuickCreateResult({
    required this.id,
    required this.name,
    this.code,
    Map<String, Object?>? extras,
  }) : extras = UnmodifiableMapView<String, Object?>(
         Map<String, Object?>.of(extras ?? const {}),
       );

  final int id;
  final String name;
  final String? code;

  /// Additional persisted values. The map is shallowly immutable.
  final Map<String, Object?> extras;

  @override
  List<Object?> get props => [id, name, code, extras];
}
