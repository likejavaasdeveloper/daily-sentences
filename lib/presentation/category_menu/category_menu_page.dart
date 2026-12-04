import 'package:daily_sentences/application/exercise/navigate_sentences.dart';
import 'package:daily_sentences/presentation/catalog_navigation/catalog_navigation_notifier.dart';
import 'package:daily_sentences/presentation/catalog_navigation/catalog_navigation_state.dart';
import 'package:daily_sentences/presentation/sentence_practice/sentence_practice_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CategoryMenuPage extends StatefulWidget {
  const CategoryMenuPage({super.key});

  @override
  State<CategoryMenuPage> createState() => _CategoryMenuPageState();
}

class _CategoryMenuPageState extends State<CategoryMenuPage> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(context.read<CatalogNavigationNotifier>().load);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatalogNavigationNotifier>().state;
    return Scaffold(
      appBar: AppBar(title: const Text('Daily Sentences')),
      body: switch (state) {
        CatalogLoading() => const Center(child: CircularProgressIndicator()),
        CatalogEmpty() => const Center(
          child: Text('No sentences are available yet.'),
        ),
        CatalogFailure(:final message) => _FailureView(message: message),
        CatalogReady(:final contentVersion, :final categories) => _CategoryList(
          contentVersion: contentVersion,
          categories: categories,
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _FailureView extends StatelessWidget {
  const _FailureView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: context.read<CatalogNavigationNotifier>().load,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.contentVersion, required this.categories});

  final String contentVersion;
  final List<CatalogCategoryItem> categories;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Categories'),
        ...categories.map(
          (category) => ListTile(
            title: Text(category.displayTitle),
            subtitle: Text('${category.sentenceCount} sentences'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SentencePracticePage(
                  selection: SentenceSelection(
                    contentVersion: contentVersion,
                    category: category.code,
                    packages: category.packages,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
