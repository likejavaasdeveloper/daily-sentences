class Catalog {
  const Catalog({
    required this.schemaVersion,
    required this.contentVersion,
    required this.categories,
  });

  final int schemaVersion;
  final String contentVersion;
  final List<CatalogCategory> categories;
}

class CatalogCategory {
  const CatalogCategory({
    required this.code,
    required this.sentenceCount,
    required this.packages,
  });

  final String code;
  final int sentenceCount;
  final List<PackageReference> packages;
}

class PackageReference {
  const PackageReference({
    required this.path,
    required this.sentenceCount,
    required this.checksum,
  });
  final String path;
  final int sentenceCount;
  final String checksum;
}
