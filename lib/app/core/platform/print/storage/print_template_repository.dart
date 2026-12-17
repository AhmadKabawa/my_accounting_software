import '../template/print_template.dart';

abstract interface class PrintTemplateRemoteSource {
  /// Implemented with the shared template backend in the background-integration delivery.
  Future<PrintTemplate?> fetch(String id);
  Future<List<PrintTemplate>> fetchAll();
}

abstract interface class PrintTemplateRepository {
  Future<PrintTemplate?> getById(String id);
  Future<List<PrintTemplate>> getAll();
}