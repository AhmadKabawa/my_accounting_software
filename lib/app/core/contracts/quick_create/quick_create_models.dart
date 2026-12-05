import 'package:equatable/equatable.dart';

class QuickCreateDraft extends Equatable {
  const QuickCreateDraft({required this.name, this.code});

  final String name;
  final String? code;

  @override
  List<Object?> get props => [name, code];
}

class QuickCreateResult extends Equatable {
  const QuickCreateResult({required this.id, required this.name, this.code});

  final int id;
  final String name;
  final String? code;

  @override
  List<Object?> get props => [id, name, code];
}
