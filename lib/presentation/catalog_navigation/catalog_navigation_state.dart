import 'package:daily_sentences/domain/catalog/catalog.dart';

class CatalogNavigationState {
  const CatalogNavigationState();
}

class CatalogLoading extends CatalogNavigationState {
  const CatalogLoading();
}

class CatalogEmpty extends CatalogNavigationState {
  const CatalogEmpty();
}

class CatalogReady extends CatalogNavigationState {
  const CatalogReady({
    required this.contentVersion,
    required this.categories,
    this.selectedCategory,
  });

  final String contentVersion;
  final List<CatalogCategoryItem> categories;
  final String? selectedCategory;

  CatalogReady selectCategory(String category) {
    return CatalogReady(
      contentVersion: contentVersion,
      categories: categories,
      selectedCategory: category,
    );
  }
}

class CatalogFailure extends CatalogNavigationState {
  const CatalogFailure(this.message);

  final String message;
}

class CatalogCategoryItem {
  const CatalogCategoryItem({
    required this.code,
    required this.sentenceCount,
    required this.packages,
  });

  final String code;
  final int sentenceCount;
  final List<PackageReference> packages;

  String get displayTitle => code
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}
