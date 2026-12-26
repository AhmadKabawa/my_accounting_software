import 'pos_models.dart';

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
    return submit(request);
  }

  Future<PosJson> first(PosJson request) async {
    try {
      return await submit(request);
    } catch (_) {
      final existing = await status(request['p_uuid'] as String);
      if (existing['status'] == 'POSTED') return existing;
      rethrow;
    }
  }
}
