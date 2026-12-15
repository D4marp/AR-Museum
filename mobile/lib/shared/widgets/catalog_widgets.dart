import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../models/catalog.dart';

class CatalogView extends ConsumerWidget {
  const CatalogView({super.key, required this.builder});
  final Widget Function(Catalog catalog) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    return ref
        .watch(catalogProvider)
        .when(
          data: builder,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 48),
                  const SizedBox(height: 20),
                  Text(s.loadError, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref.invalidate(catalogProvider),
                    child: Text(s.retry),
                  ),
                ],
              ),
            ),
          ),
        );
  }
}

class CatalogNotice extends StatelessWidget {
  const CatalogNotice({super.key, required this.catalog});
  final Catalog catalog;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (catalog.items.any((e) => e.isDemo))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              s.demo,
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (catalog.offline)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                const Icon(Icons.cloud_off, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(s.offline)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Illustrations for demo records only. Official records use `thumbnail_url`.
const demoArt = {
  'MUSEUM-001': 'assets/demo/img/textile.jpg',
  'MUSEUM-002': 'assets/demo/img/boat.jpg',
  'MUSEUM-010': 'assets/demo/img/vessel.jpg',
};

class ArtifactArt extends StatelessWidget {
  const ArtifactArt({super.key, this.item, this.height = 180});
  final Collection? item;
  final double height;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Semantics(
      label: s.artPlaceholder,
      child: Container(
        height: height,
        width: double.infinity,
        color: scheme.surface,
        alignment: Alignment.center,
        child: Icon(
          switch (item?.category) {
            'Tekstil' => Icons.texture,
            'Arsitektur' => Icons.holiday_village_outlined,
            'Seni' => Icons.music_note_outlined,
            _ => Icons.museum_outlined,
          },
          size: height * .3,
          color: scheme.primary.withValues(alpha: .55),
        ),
      ),
    );
    final url = Uri.tryParse(item?.thumbnail ?? '');
    final asset = item != null && item!.isDemo ? demoArt[item!.code] : null;
    final Widget image;
    if (url?.scheme == 'https') {
      image = Image.network(
        url.toString(),
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else if (asset != null) {
      image = Semantics(
        image: true,
        label: s.conceptArt,
        child: Image.asset(
          asset,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => placeholder,
        ),
      );
    } else {
      image = placeholder;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(height < 80 ? 12 : 20),
      child: image,
    );
  }
}

class CollectionCard extends StatelessWidget {
  const CollectionCard({super.key, required this.item});
  final Collection item;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: item.name,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        // Drop search focus so the keyboard does not reopen on return.
        FocusManager.instance.primaryFocus?.unfocus();
        context.push('/collection/${item.id}', extra: item);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ArtifactArt(item: item, height: 140),
          const SizedBox(height: 10),
          Text(
            item.category.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: 10, letterSpacing: 1.2),
          ),
          const SizedBox(height: 2),
          Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    ),
  );
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    required this.body,
    this.icon = Icons.bookmark_border,
  });
  final String title, body;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 54, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Text(body, textAlign: TextAlign.center),
      ],
    ),
  );
}
