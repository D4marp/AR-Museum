import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/models/catalog.dart';
import '../../shared/widgets/catalog_widgets.dart';

class DetailScreen extends ConsumerWidget {
  const DetailScreen({super.key, required this.id, this.initial});
  final String id;
  final Collection? initial;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final item = initial ?? ref.watch(catalogProvider).asData?.value.find(id);
    final selected = ref.watch(guestProvider).favorites.contains(id);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: CatalogView(builder: (_) => Center(child: Text(s.unavailable))),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(s.collection),
        actions: [
          IconButton(
            tooltip: selected ? s.unsave : s.save,
            onPressed: () async {
              try {
                await ref.read(guestProvider.notifier).toggle(id);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(s.saveError)));
                }
              }
            },
            icon: Icon(selected ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        children: [
          ArtifactArt(item: item, height: 260),
          const SizedBox(height: 24),
          if (item.isDemo)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                s.demo,
                style: const TextStyle(fontSize: 11, letterSpacing: 1),
              ),
            ),
          Text(
            item.category.toUpperCase(),
            style: const TextStyle(letterSpacing: 2, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(
            item.name,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontFamily: 'Lora', fontSize: 28, letterSpacing: 0),
          ),
          const SizedBox(height: 12),
          Text(item.origin),
          const SizedBox(height: 16),
          Text(item.summary, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: null,
            icon: const Icon(Icons.view_in_ar),
            label: Text(s.exploreAr),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.threed_rotation),
                label: Text(s.view3d),
              ),
              OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.headphones),
                label: Text(s.playAudio),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(s.mediaSoon, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(s.assetsPending, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),
          Text(s.story, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(item.history, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 24),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(s.transcript),
            leading: const Icon(Icons.article_outlined),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(
                  item.transcript,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(s.sources, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text('${item.source}\n${item.attribution}'),
          const SizedBox(height: 16),
          Text(item.code),
        ],
      ),
    );
  }
}
