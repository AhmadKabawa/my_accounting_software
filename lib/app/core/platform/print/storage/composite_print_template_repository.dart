import '../template/print_template.dart';
import 'built_in_print_templates.dart';
import 'local_print_template_cache.dart';
import 'print_template_repository.dart';

final class CompositePrintTemplateRepository implements PrintTemplateRepository {
  CompositePrintTemplateRepository({
    required this.cache,
    this.remote,
    List<PrintTemplate>? builtIns,
  }) : builtIns = List.unmodifiable(builtIns ?? BuiltInPrintTemplates.all);

  final LocalPrintTemplateCache cache;
  final PrintTemplateRemoteSource? remote;
  final List<PrintTemplate> builtIns;

  @override
  Future<PrintTemplate?> getById(String id) async {
    final builtIn = _builtIn(id);
    if (builtIn != null) return builtIn;
    final source = remote;
    if (source != null) {
      try {
        final found = await source.fetch(id);
        if (found != null) {
          await _cacheRemote(found);
          return found;
        }
      } on Object {
        // Remote failures fall through to the local cache.
      }
    }
    for (final template in await cache.readAll()) {
      if (template.id == id) return template;
    }
    return null;
  }

  @override
  Future<List<PrintTemplate>> getAll() async {
    final result = <String, PrintTemplate>{};
    final source = remote;
    if (source != null) {
      try {
        final fetched = await source.fetchAll();
        for (final template in fetched) {
          if (_builtIn(template.id) == null) result[template.id] = template;
        }
        try {
          await cache.writeAll(fetched.where((item) => _builtIn(item.id) == null));
        } on Object {
          // A read-only or unavailable cache must not hide remote templates.
        }
      } on Object {
        // Keep local data available when the remote service is offline.
      }
    }
    for (final template in await cache.readAll()) {
      if (_builtIn(template.id) == null) result.putIfAbsent(template.id, () => template);
    }
    for (final template in builtIns) {
      result[template.id] = template;
    }
    return List.unmodifiable(result.values);
  }

  PrintTemplate? _builtIn(String id) {
    for (final template in builtIns) {
      if (template.id == id) return template;
    }
    return null;
  }

  Future<void> _cacheRemote(PrintTemplate template) async {
    if (_builtIn(template.id) != null) return;
    try {
      final current = await cache.readAll();
      final updated = <String, PrintTemplate>{for (final item in current) item.id: item};
      updated[template.id] = template;
      await cache.writeAll(updated.values);
    } on Object {
      // Caching is best-effort; the remote result remains usable.
    }
  }
}