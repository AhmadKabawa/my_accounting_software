/// Validation shared by the variant and model cost editors.
abstract final class CostInputValidator {
  static String? validateCost(String value) {
    final text = value.trim();
    if (text.isEmpty) return 'required';
    if (!RegExp(r'^\d+(?:\.\d{1,4})?$').hasMatch(text)) {
      return 'invalid_cost';
    }
    return null;
  }

  static String? validateReason(String value) {
    final text = value.trim();
    if (text.isEmpty) return 'required';
    if (text.length > 500) return 'reason_too_long';
    return null;
  }
}
