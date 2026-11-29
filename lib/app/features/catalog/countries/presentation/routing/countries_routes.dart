abstract final class CountriesRoutes {
  static const countries = _Route('/catalog/countries', 'catalog-countries');
}

class _Route {
  const _Route(this.path, this.name);
  final String path;
  final String name;
}
