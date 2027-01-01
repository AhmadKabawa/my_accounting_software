part of 'pos_catalog.dart';

extension _CatalogActions on _PosCatalogState {
  Future<void> _savePrefs() async {
    try {
      await prefs.save();
    } catch (e) {
      c.report(e);
    }
  }

  void _favorite(int id) {
    _updatePrefs(() {
      if (!prefs.favorites.remove(id)) prefs.favorites.add(id);
    });
    if (favoritesOnly) _load();
    _savePrefs();
  }

  void _pin(int id) {
    _updatePrefs(() {
      if (!prefs.pins.remove(id)) prefs.pins.add(id);
    });
    _savePrefs();
  }

  void _moveFirst(int id) {
    _updatePrefs(() {
      prefs.pins.remove(id);
      prefs.pins.insert(0, id);
    });
    _savePrefs();
  }

}
