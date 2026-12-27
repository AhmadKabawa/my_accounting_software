import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'architecture_limits.dart';

const _agents = 'AGENTS.md';
const _index = 'docs/README.md';
const _skillsRoot = '.agents/skills';
const _compatibilitySkillsRoot = '.claude/skills';
const _externalSkillsPolicy = 'docs/design/EXTERNAL_SKILLS_POLICY.md';
// The upstream layout text retains its existing narrow exemption; the
// advisory UI UX skill is still checked as ordinary project guidance.
const _vendoredTextFolders = {'flutter-fix-layout-issues'};
const _externalSkillFolders = {'flutter-fix-layout-issues', 'ui-ux-pro-max'};

// Keep tool-specific procedures as pointers, not competing policies.
final _forbiddenToolRules = <RegExp>[
  RegExp(r'\bListPageTemplate\b'),
  RegExp(r'\{name\}'),
  RegExp(r'\b\d+\s*(?:lines?|سطر)', caseSensitive: false),
  RegExp(r'(?:line limit|حد الأسطر)\s*[:=≤<>]*\s*\d+', caseSensitive: false),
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
    yield* directory.listSync(recursive: true).whereType<File>().where((file) {
      final path = file.path.replaceAll('\\', '/');
      // Vendored Markdown preserves upstream wording, size, and link targets.
      // Its project override and license are checked separately below.
      return (path.endsWith('.md') || path.endsWith('.mdc')) &&
          !_vendoredTextFolders.any(
            (name) => path.startsWith('$_skillsRoot/$name/'),
          );
    });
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
    expect(
      File(_agents).readAsLinesSync().length,
      lessThan(maxAgentsLinesExclusive),
    );
  });

  test('tool guidance does not duplicate or contradict central rules', () {
    final files = _toolGuidance().toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      final source = file.readAsStringSync();
      expect(source, contains('AGENTS.md'), reason: file.path);
      for (final rule in _forbiddenToolRules) {
        expect(
          rule.hasMatch(source),
          isFalse,
          reason: '${file.path}: duplicated rule ${rule.pattern}',
        );
      }
      expect(
        file.readAsLinesSync().length,
        lessThan(maxGuidanceLinesExclusive),
        reason: file.path,
      );
    }
  });

  test('each conditional reading row links to an existing reference', () {
    final source = File(_agents).readAsStringSync();
    final section = source
        .split('### اقرأ عند الحاجة')
        .last
        .split('## عند تعارض مصدرين')
        .first;
    final rows = section
        .split('\n')
        .where((line) => line.startsWith('|') && line.contains(']('));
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
    expect(
      File(_index).readAsLinesSync().length,
      lessThan(maxGuidanceLinesExclusive),
    );
  });

  test('vendored skills have a policy entry, license and project override', () {
    final policy = File(_externalSkillsPolicy).readAsStringSync();
    for (final name in _externalSkillFolders) {
      final directory = '$_skillsRoot/$name';
      expect(policy, contains('](../../$directory/SKILL.md)'), reason: name);
      expect(File('$directory/LICENSE').existsSync(), isTrue, reason: name);
      expect(
        File('$directory/SKILL.md').readAsStringSync(),
        contains(_agents),
        reason: name,
      );
    }
  });

  test('every skill has matching frontmatter and an AGENTS project link', () {
    const heading = '## مهارات المشروع';
    final agents = File(_agents).readAsStringSync();
    expect(agents, contains(heading));
    final projectSkills = agents.split(heading).last.split('\n## ').first;
    final frontmatter = RegExp(r'^---\r?\n([\s\S]*?)\r?\n---(?:\r?\n|$)');
    final nameField = RegExp(r'^name:\s*([a-z0-9-]+)\s*$', multiLine: true);

    final directories = Directory(
      _skillsRoot,
    ).listSync().whereType<Directory>();
    expect(directories, isNotEmpty);
    for (final directory in directories) {
      final name = directory.uri.pathSegments.lastWhere(
        (part) => part.isNotEmpty,
      );
      final path = '$_skillsRoot/$name/SKILL.md';
      final source = File(path);
      expect(source.existsSync(), isTrue, reason: path);
      final header = frontmatter.firstMatch(source.readAsStringSync());
      expect(header, isNotNull, reason: path);
      expect(nameField.firstMatch(header![1]!)?[1], name, reason: path);
      expect(projectSkills, contains(']($path)'), reason: path);
    }
  });

  test('Claude discovery pointers link to the canonical skill and AGENTS', () {
    final directory = Directory(_compatibilitySkillsRoot);
    expect(directory.existsSync(), isTrue);
    final pointers = directory.listSync().whereType<Directory>().toList();
    expect(pointers, isNotEmpty);
    for (final pointer in pointers) {
      final name = pointer.uri.pathSegments.lastWhere(
        (part) => part.isNotEmpty,
      );
      final path = '${pointer.path}/SKILL.md';
      final source = File(path).readAsStringSync();
      final canonicalPath = '$_skillsRoot/$name/SKILL.md';
      expect(File(canonicalPath).existsSync(), isTrue, reason: path);
      final header = RegExp(
        r'^---\r?\n([\s\S]*?)\r?\n---(?:\r?\n|$)',
      ).firstMatch(source);
      expect(header, isNotNull, reason: path);
      final match = header!;
      expect(
        RegExp(
          r'^name:\s*([a-z0-9-]+)\s*$',
          multiLine: true,
        ).firstMatch(match[1]!)?[1],
        name,
        reason: path,
      );
      final body = source.substring(match.end).trim();
      expect(
        body,
        '# Canonical project skill\n\n'
        'Read [AGENTS.md](../../../AGENTS.md), then the complete '
        '[canonical skill](../../../$canonicalPath).\n'
        'This file is a discovery/compatibility pointer only; '
        'do not duplicate or maintain skill instructions here.',
        reason: path,
      );
    }
  });

  test('build-screen links to verification by capability', () {
    final coordinator = File('$_skillsRoot/build-screen/SKILL.md');
    final links = _link.allMatches(coordinator.readAsStringSync());
    expect(
      links.map((link) => link[1]),
      contains('../../../docs/ui/verification_by_capability.md'),
    );
  });
}
