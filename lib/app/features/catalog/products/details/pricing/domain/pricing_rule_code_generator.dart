String pricingRuleCodeFromName(String name) {
  const transliteration = <String, String>{
    'ا': 'A',
    'أ': 'A',
    'إ': 'I',
    'آ': 'A',
    'ب': 'B',
    'ت': 'T',
    'ث': 'TH',
    'ج': 'J',
    'ح': 'H',
    'خ': 'KH',
    'د': 'D',
    'ذ': 'DH',
    'ر': 'R',
    'ز': 'Z',
    'س': 'S',
    'ش': 'SH',
    'ص': 'S',
    'ض': 'D',
    'ط': 'T',
    'ظ': 'Z',
    'ع': 'A',
    'غ': 'GH',
    'ف': 'F',
    'ق': 'Q',
    'ك': 'K',
    'ل': 'L',
    'م': 'M',
    'ن': 'N',
    'ه': 'H',
    'و': 'W',
    'ي': 'Y',
    'ى': 'A',
    'ة': 'H',
  };
  final latin = name
      .toUpperCase()
      .split('')
      .map((character) => transliteration[character] ?? character)
      .join();
  final code = latin
      .replaceAll(RegExp(r'[^A-Z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return code.isEmpty ? 'RULE' : code;
}
