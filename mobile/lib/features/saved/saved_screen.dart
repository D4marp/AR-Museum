import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/catalog_widgets.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final guest = ref.watch(guestProvider);
    return SafeArea(
      child: DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.saved,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ref.watch(authProvider) == null
                        ? s.localOnly
                        : s.syncedToAccount,
                  ),
                ],
              ),
            ),
            TabBar(
              tabs: [
                Tab(text: s.favorites),
                Tab(text: s.history),
              ],
            ),
            Expanded(
              child: CatalogView(
                builder: (catalog) {
                  final favorites = catalog.items
                      .where((c) => guest.favorites.contains(c.id))
                      .toList();
                  return TabBarView(
                    children: [
                      favorites.isEmpty
                          ? SingleChildScrollView(
                              child: EmptyView(
                                title: s.emptyFavorites,
                                body: s.emptyFavoritesBody,
                              ),
                            )
                          : ListView(
                              children: [
                                for (final c in favorites)
                                  ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 8,
                                    ),
                                    leading: SizedBox.square(
                                      dimension: 56,
                                      child: ArtifactArt(item: c, height: 56),
                                    ),
                                    title: Text(c.name),
                                    subtitle: Text(c.category),
                                    onTap: () => context.push(
                                      '/collection/${c.id}',
                                      extra: c,
                                    ),
                                    trailing: IconButton(
                                      tooltip: s.unsave,
                                      icon: const Icon(Icons.close),
                                      onPressed: () => ref
                                          .read(guestProvider.notifier)
                                          .toggle(c.id),
                                    ),
                                  ),
                              ],
                            ),
                      guest.history.isEmpty
                          ? SingleChildScrollView(
                              child: EmptyView(
                                title: s.emptyHistory,
                                body: s.emptyHistoryBody,
                                icon: Icons.history,
                              ),
                            )
                          : ListView(
                              children: [
                                for (final v in guest.history)
                                  ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 8,
                                    ),
                                    leading: const Icon(Icons.history),
                                    title: Text(
                                      catalog.find(v.collectionId)?.name ??
                                          s.unavailable,
                                    ),
                                    subtitle: Text(
                                      visitLabel(context, v.visitedAt),
                                    ),
                                    onTap: catalog.find(v.collectionId) == null
                                        ? null
                                        : () => context.push(
                                            '/collection/${v.collectionId}',
                                          ),
                                    trailing: IconButton(
                                      tooltip: s.remove,
                                      icon: const Icon(Icons.close),
                                      onPressed: () => ref
                                          .read(guestProvider.notifier)
                                          .removeVisit(v.id),
                                    ),
                                  ),
                              ],
                            ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String visitLabel(BuildContext context, String iso) {
  final at = DateTime.parse(iso).toLocal();
  final l = MaterialLocalizations.of(context);
  final time = l.formatTimeOfDay(
    TimeOfDay.fromDateTime(at),
    alwaysUse24HourFormat: true,
  );
  return '${l.formatMediumDate(at)} · $time';
}
