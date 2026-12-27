part of 'pos_cashier_test_fixture.dart';

class _Storage implements StorageService {
  final values = <String, Object?>{};

  @override
  Future<void> clearAll() async {
    values.clear();
  }

  @override
  Future<bool> containsKey(StorageKey key) async =>
      values.containsKey(key.value);

  @override
  Future<void> delete(StorageKey key) async {
    values.remove(key.value);
  }

  @override
  Future<T?> read<T>(StorageKey key) async => values[key.value] as T?;

  @override
  Future<void> write<T>(StorageKey key, T value) async {
    values[key.value] = value;
  }
}
