import 'package:daily_sentences/domain/catalog/catalog.dart';
import 'package:daily_sentences/presentation/catalog_navigation/catalog_navigation_state.dart';

class CatalogNavigationMapper {
  const CatalogNavigationMapper();

  CatalogNavigationState mapCatalog(Catalog catalog) {
    if (catalog.categories.isEmpty) {
      return const CatalogEmpty();
    }
    return CatalogReady(
      contentVersion: catalog.contentVersion,
      categories: catalog.categories
          .map(
            (category) => CatalogCategoryItem(
              code: category.code,
              sentenceCount: category.sentenceCount,
              packages: category.packages,
            ),
          )
          .toList(growable: false),
    );
  }

  CatalogFailure mapFailure(Object error) {
    return CatalogFailure('Content could not be loaded. ${error.toString()}');
  }
}
