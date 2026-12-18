import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Storage implements StorageService {
  final Map<String, Object?> values = {};

  @override
  Future<void> write<T>(StorageKey key, T value) async {
    values[key.toStringKey()] = value;
  }

  @override
  Future<T?> read<T>(StorageKey key) async =>
      values[key.toStringKey()] as T?;

  @override
  Future<void> delete(StorageKey key) async {
    values.remove(key.toStringKey());
  }

  @override
  Future<void> clearAll() async {
    values.clear();
  }

  @override
  Future<bool> containsKey(StorageKey key) async =>
      values.containsKey(key.toStringKey());
}

final class _Remote implements PrintTemplateRemoteSource {
  _Remote({
    this.template,
    this.fail = false,
  });

  final PrintTemplate? template;
  final bool fail;

  @override
  Future<PrintTemplate?> fetch(String id) async {
    if (fail) throw StateError('offline');
    return template?.id == id ? template : null;
  }

  @override
  Future<List<PrintTemplate>> fetchAll() async {
    if (fail) throw StateError('offline');
    final value = template;
    return value == null ? const [] : [value];
  }
}

PrintTemplate _template(String id, String name) => PrintTemplate(
  id: id,
  name: name,
  kind: PrintTemplateKind.label,
  printerRole: PrinterRole.label,
  widthMm: 50,
  heightMm: 30,
  schemaVersion: 1,
  elements: const [PrintStaticTextElement('sample')],
);

void main() {
  test('remote template has precedence over cached template', () async {
    final cache = LocalPrintTemplateCache(_Storage());
    await cache.writeAll([_template('custom', 'cached')]);
    final repository = CompositePrintTemplateRepository(
      cache: cache,
      remote: _Remote(template: _template('custom', 'remote')),
    );
    expect((await repository.getById('custom'))?.name, 'remote');
  });

  test('remote failure falls back to local cache', () async {
    final cache = LocalPrintTemplateCache(_Storage());
    await cache.writeAll([_template('custom', 'cached')]);
    final repository = CompositePrintTemplateRepository(
      cache: cache,
      remote: _Remote(fail: true),
    );
    expect((await repository.getById('custom'))?.name, 'cached');
  });

  test('corrupt cache is ignored and built-ins remain available', () async {
    final storage = _Storage()
      ..values['print.template_cache.v1'] = '{bad';
    final repository = CompositePrintTemplateRepository(
      cache: LocalPrintTemplateCache(storage),
    );
    expect(await repository.getById('builtin.label.50x30'), isNotNull);
    expect(await repository.getById('unknown'), isNull);
  });

  test('remote cannot replace a reserved built-in template id', () async {
    final builtIn = BuiltInPrintTemplates.all.first;
    final repository = CompositePrintTemplateRepository(
      cache: LocalPrintTemplateCache(_Storage()),
      remote: _Remote(
        template: _template(builtIn.id, 'remote replacement'),
      ),
    );
    expect(
      (await repository.getById(builtIn.id))?.name,
      builtIn.name,
    );
  });

  test('built-in A4 template is a 3 by 8 sheet', () {
    final template = BuiltInPrintTemplates.all.singleWhere(
      (item) => item.id == 'builtin.sheet.a4',
    );

    expect(template.kind, PrintTemplateKind.sheet);
    expect(template.widthMm, 210);
    expect(template.heightMm, 297);
    expect(
      template.sheet,
      const PrintSheetLayout(
        columns: 3,
        rows: 8,
        cellWidthMm: 70,
        cellHeightMm: 37,
      ),
    );
  });
}
