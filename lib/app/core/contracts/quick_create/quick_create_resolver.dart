import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';

class QuickCreateResolver {
  final Map<String, QuickCreateContract> _contracts = {};

  void register(String key, QuickCreateContract contract) {
    if (key.trim().isEmpty) {
      throw ArgumentError.value(key, 'key', 'Must not be empty');
    }
    if (_contracts.containsKey(key)) {
      throw StateError('Quick-create contract already registered: $key');
    }
    _contracts[key] = contract;
  }

  QuickCreateContract resolve(String key) {
    final contract = _contracts[key];
    if (contract == null) {
      throw StateError('No quick-create contract registered for: $key');
    }
    return contract;
  }
}
