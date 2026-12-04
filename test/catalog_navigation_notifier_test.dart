import 'package:daily_sentences/application/catalog/catalog_repository.dart';
import 'package:daily_sentences/application/catalog/load_catalog.dart';
import 'package:daily_sentences/domain/catalog/catalog.dart';
import 'package:daily_sentences/presentation/catalog_navigation/catalog_navigation_mapper.dart';
import 'package:daily_sentences/presentation/catalog_navigation/catalog_navigation_notifier.dart';
import 'package:daily_sentences/presentation/catalog_navigation/catalog_navigation_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps an empty catalog to the empty state', () async {
    final notifier = _notifier([
      const Catalog(schemaVersion: 2, contentVersion: 'a', categories: []),
    ]);

    await notifier.load();

    expect(notifier.state, isA<CatalogEmpty>());
  });

  test('maps only catalog categories and counts', () async {
    final notifier = _notifier([
      Catalog(
        schemaVersion: 2,
        contentVersion: 'a',
        categories: [
          const CatalogCategory(
            code: 'greetings',
            sentenceCount: 2,
            packages: [],
          ),
          const CatalogCategory(
            code: 'travel',
            sentenceCount: 1,
            packages: [
              PackageReference(
                path: 'sentences/value.json',
                sentenceCount: 1,
                checksum: 'value',
              ),
            ],
          ),
        ],
      ),
    ]);

    await notifier.load();

    final state = notifier.state as CatalogReady;
    expect(state.categories.map((item) => item.code), ['greetings', 'travel']);
    expect(state.categories.last.packages.single.path, 'sentences/value.json');
    notifier.selectCategory('travel');
    expect((notifier.state as CatalogReady).selectedCategory, 'travel');
  });

  test('exposes failure and retries the same use case', () async {
    final notifier = _notifier([
      StateError('network unavailable'),
      const Catalog(schemaVersion: 2, contentVersion: 'a', categories: []),
    ]);

    await notifier.load();
    expect(notifier.state, isA<CatalogFailure>());
    await notifier.load();
    expect(notifier.state, isA<CatalogEmpty>());
  });
}

CatalogNavigationNotifier _notifier(List<Object> results) {
  return CatalogNavigationNotifier(
    loadCatalog: LoadCatalog(_FakeCatalogRepository(results)),
    mapper: const CatalogNavigationMapper(),
  );
}

class _FakeCatalogRepository implements CatalogRepository {
  _FakeCatalogRepository(this._results);

  final List<Object> _results;

  @override
  Future<Catalog> loadCatalog() async {
    final result = _results.removeAt(0);
    if (result is Catalog) {
      return result;
    }
    throw result;
  }
}
