import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/catalog_widgets.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String query = '', category = '';
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return SafeArea(
      child: CatalogView(
        builder: (catalog) {
          final categories = catalog.items.map((c) => c.category).toSet();
          final items = catalog.items
              .where(
                (c) =>
                    (category.isEmpty || c.category == category) &&
                    '${c.name} ${c.category} ${c.origin}'
                        .toLowerCase()
                        .contains(query.trim().toLowerCase()),
              )
              .toList();
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                sliver: SliverList.list(
                  children: [
                    Text(
                      s.explore,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 24),
                    CatalogNotice(catalog: catalog),
                    TextField(
                      onChanged: (v) => setState(() => query = v),
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      decoration: InputDecoration(
                        hintText: s.searchHint,
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final c in ['', ...categories])
                          ChoiceChip(
                            label: Text(c.isEmpty ? s.all : c),
                            selected: c == category,
                            onSelected: (_) => setState(() => category = c),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              if (items.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyView(
                    title: s.noResults,
                    body: '',
                    icon: Icons.search_off,
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final large =
                        MediaQuery.textScalerOf(context).scale(16) > 21;
                    return SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            large || constraints.crossAxisExtent < 320 ? 1 : 2,
                        mainAxisExtent:
                            160 +
                            MediaQuery.textScalerOf(context).scale(16) *
                                (large ? 7 : 5),
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: items.length,
                      itemBuilder: (_, i) => CollectionCard(item: items[i]),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
