import 'package:equatable/equatable.dart';

class SystemSettingsQuery extends Equatable {
  const SystemSettingsQuery({this.scopeType, this.branchId, this.userId});

  final String? scopeType;
  final int? branchId;
  final String? userId;

  @override
  List<Object?> get props => [scopeType, branchId, userId];
}
