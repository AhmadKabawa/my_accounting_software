import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'pos_models.dart';

class PosCheckoutRejected implements Exception {
  const PosCheckoutRejected(this.failure);
  final Failure failure;
}

/// No new checkout can be constructed while an unresolved request exists.
/// Status is always checked before retrying the original immutable request.
class PosCheckoutRecovery {
  const PosCheckoutRecovery({required this.status,required this.submit});
  final Future<PosJson> Function(String) status;
  final Future<PosJson> Function(PosJson) submit;

  Future<PosJson> retry(PosJson request) async {
    final existing = await status(request['p_uuid'] as String);
    if (existing['status'] == 'POSTED') return existing;
    if (existing['status'] != 'NOT_FOUND') throw StateError('Unknown checkout status');
    return _submitChecked(request);
  }

  Future<PosJson> first(PosJson request) => _submitChecked(request);

  Future<PosJson> _submitChecked(PosJson request) async {
    try {
      return await submit(request);
    } catch (error) {
      final existing = await status(request['p_uuid'] as String);
      if (existing['status'] == 'POSTED') return existing;
      if (existing['status']=='NOT_FOUND' && error is Failure &&
          error.messageKey is ErpErrorKeys) {
        throw PosCheckoutRejected(error);
      }
      rethrow;
    }
  }
}
