import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'architecture_limits.dart';

const _agents = 'AGENTS.md';
const _index = 'docs/README.md';

// Keep tool-specific procedures as pointers, not competing policies.
final _forbiddenToolRules = <RegExp>[
  RegExp(r'\bListPageTemplate\b'),
  RegExp(r'\{name\}'),
  RegExp(r'\b\d+\s*(?:lines?|سطر)', caseSensitive: false),
  RegExp(r'(?:line limit|حد الأسطر)\s*[:=≤<>]*\s*\d+',
      caseSensitive: false),
  RegExp(r'(?:≤|<=|<|>=|≥)\s*\d+'),
];

Iterable<File> _toolGuidance() sync* {
  for (final name in [
    'CLAUDE.md',
    'GEMINI.md',
    '.cursorrules',
    '.windsurfrules',
    '.github/copilot-instructions.md',
  ]) {
    final file = File(name);
    if (file.existsSync()) yield file;
  }
  for (final name in [
    '.claude',
    '.agents',
    '.cursor',
    '.windsurf',
    '.gemini',
    '.github/instructions',
  ]) {
    final directory = Directory(name);
    if (!directory.existsSync()) continue;
    yield* directory.listSync(recursive: true).whereType<File>().where(
      (file) => file.path.endsWith('.md') || file.path.endsWith('.mdc'),
    );
  }
}

final _link = RegExp(r'\[[^\]\n]+\]\(([^\s)]+)\)');

List<String> _brokenLinks(File file) {
  final findings = <String>[];
  for (final match in _link.allMatches(file.readAsStringSync())) {
    final raw = match[1]!;
    final uri = Uri.tryParse(raw);
    if (uri == null) {
      findings.add(raw);
      continue;
    }
    if (uri.hasScheme || uri.hasAuthority || uri.path.isEmpty) continue;
    final target = FileSystemEntity.typeSync(
      file.absolute.parent.uri.resolveUri(Uri(path: uri.path)).toFilePath(),
    );
    if (target == FileSystemEntityType.notFound) findings.add(raw);
  }
  return findings;
}

void main() {
  test('AGENTS mirrors the constants used by the actual size gates', () {
    final agents = File(_agents).readAsStringSync();
    expect(agents, contains('presentation ≤$maxPresentationLines سطر'));
    expect(agents, contains('list config ≤$maxListConfigLines سطر'));
    expect(agents, contains('<$maxGuidanceLinesExclusive سطر'));
    expect(agents, contains('AGENTS <$maxAgentsLinesExclusive سطر'));
    expect(File(_agents).readAsLinesSync().length,
        lessThan(maxAgentsLinesExclusive));
  });

  test('tool guidance does not duplicate or contradict central rules', () {
    final files = _toolGuidance().toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      final source = file.readAsStringSync();
      expect(source, contains('AGENTS.md'), reason: file.path);
      for (final rule in _forbiddenToolRules) {
        expect(rule.hasMatch(source), isFalse,
            reason: '${file.path}: duplicated rule ${rule.pattern}');
      }
      expect(file.readAsLinesSync().length,
          lessThan(maxGuidanceLinesExclusive), reason: file.path);
    }
  });

  test('each conditional reading row links to an existing reference', () {
    final source = File(_agents).readAsStringSync();
    final section = source
        .split('### اقرأ عند الحاجة')
        .last
        .split('## عند تعارض مصدرين')
        .first;
    final rows = section.split('\n').where(
      (line) => line.startsWith('|') && line.contains(']('),
    );
    expect(rows, isNotEmpty, reason: 'Missing conditional reading table');
    for (final row in rows) {
      final match = _link.firstMatch(row);
      expect(match, isNotNull, reason: row);
      final uri = Uri.parse(match![1]!);
      expect(uri.hasScheme, isFalse, reason: row);
      expect(
        FileSystemEntity.typeSync(uri.path),
        isNot(FileSystemEntityType.notFound),
        reason: row,
      );
    }
  });

  test('guidance links point to existing paths', () {
    for (final file in [File(_agents), File(_index), ..._toolGuidance()]) {
      expect(file.existsSync(), isTrue, reason: file.path);
      expect(_brokenLinks(file), isEmpty, reason: file.path);
    }
    expect(File(_index).readAsLinesSync().length,
        lessThan(maxGuidanceLinesExclusive));
  });
}
