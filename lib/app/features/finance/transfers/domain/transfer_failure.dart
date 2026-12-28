import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';

/// Commit outcome not confirmed: do not automatically repeat a write.
class TransferWritePending extends Failure {
  const TransferWritePending(this.id) : super(messageKey: ErrorKeys.timeout);
  final int? id;
  @override
  List<Object?> get props => [...super.props, id];
}
