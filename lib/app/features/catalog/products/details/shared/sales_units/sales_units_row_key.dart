/// Typed identity for persisted and unsaved sales-unit rows.
sealed class SalesUnitsRowKey {
  const SalesUnitsRowKey();

  String get value;

  static SalesUnitsRowKey? tryParse(String value) {
    if (value.startsWith('id:')) {
      final id = int.tryParse(value.substring(3));
      return id == null || id <= 0 ? null : SavedSalesUnitsRowKey(id);
    }
    if (value.startsWith('draft:')) {
      final draftId = value.substring(6);
      return draftId.isEmpty ? null : DraftSalesUnitsRowKey(draftId);
    }
    // Backward compatibility for selections saved before the key migration.
    if (value.startsWith('temp:')) {
      final draftId = value.substring(5);
      return draftId.isEmpty ? null : DraftSalesUnitsRowKey(draftId);
    }
    return null;
  }

  static SalesUnitsRowKey fromIdentity({int? id, String? draftId}) {
    if (id != null && id > 0) return SavedSalesUnitsRowKey(id);
    if (draftId == null || draftId.isEmpty) {
      throw ArgumentError('A sales-unit row requires an id or draft id.');
    }
    return DraftSalesUnitsRowKey(draftId);
  }
}

final class SavedSalesUnitsRowKey extends SalesUnitsRowKey {
  const SavedSalesUnitsRowKey(this.id);

  final int id;

  @override
  String get value => 'id:$id';

  @override
  bool operator ==(Object other) =>
      other is SavedSalesUnitsRowKey && other.id == id;

  @override
  int get hashCode => Object.hash(SavedSalesUnitsRowKey, id);
}

final class DraftSalesUnitsRowKey extends SalesUnitsRowKey {
  const DraftSalesUnitsRowKey(this.draftId);

  final String draftId;

  @override
  String get value => 'draft:$draftId';

  @override
  bool operator ==(Object other) =>
      other is DraftSalesUnitsRowKey && other.draftId == draftId;

  @override
  int get hashCode => Object.hash(DraftSalesUnitsRowKey, draftId);
}
