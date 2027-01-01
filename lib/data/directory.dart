class Category {
  const Category(this.id, this.name, [this.keywords = '', this.requiresTitle = false]);
  final bool requiresTitle;
  final int id;
  final String name;
  final String keywords;

  bool matches(String query) => plain('$name $keywords').contains(plain(query));
}

/// Minúsculas y sin tildes, para comparar búsquedas.
String plain(String text) {
  var out = text.trim().toLowerCase();
  const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n'};
  accents.forEach((from, to) => out = out.replaceAll(from, to));
  return out;
}

class Provider {
  const Provider({
    this.id = '',
    required this.name,
    required this.headline,
    this.bio = '',
    this.comuna = '',
    this.category = '',
    this.address,
  });
  final String id;
  final String name;
  final String headline;
  final String bio;
  final String comuna;
  final String category;
  final String? address;
}

typedef ProviderSearch = Future<List<Provider>> Function(int? categoryId, String query);
