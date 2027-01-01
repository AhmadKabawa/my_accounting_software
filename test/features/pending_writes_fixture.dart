import 'package:accounting_software/app/core/storage/pending_write.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

class MemoryWrites implements StorageService {
  final entries = <String, Object?>{};
  String? actor = 'user.1';
  PendingWrites open() => PendingWrites(this, () => actor);
  @override
  Future<T?> read<T>(StorageKey key) async => entries[key.toStringKey()] as T?;
  @override
  Future<void> write<T>(StorageKey key, T value) async { entries[key.toStringKey()] = value; }
  @override
  Future<void> delete(StorageKey key) async { entries.remove(key.toStringKey()); }
  @override
  Future<void> clearAll() async => entries.clear();
  @override
  Future<bool> containsKey(StorageKey key) async => entries.containsKey(key.toStringKey());
}
