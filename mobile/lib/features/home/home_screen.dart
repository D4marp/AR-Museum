import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/catalog_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    return SafeArea(
      child: CatalogView(
        builder: (catalog) => RefreshIndicator(
          onRefresh: () => ref.refresh(catalogProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      catalog.museum['app_display_name'] ?? 'Museum AR',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: s.profile,
                    onPressed: () => context.go('/profile'),
                    icon: const Icon(Icons.person_outline),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              CatalogNotice(catalog: catalog),
              Text(
                s.heroEyebrow,
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                catalog.museum['hero_title'] ?? '',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(
                catalog.museum['hero_subtitle'] ?? '',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              if (catalog.items.any((c) => c.isDemo))
                const DemoHero()
              else
                const ArtifactArt(height: 200),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => context.push('/scan'),
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(s.scanCollection),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.curatorChoice,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/explore'),
                    child: Text(s.seeAll),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (MediaQuery.textScalerOf(context).scale(16) > 21)
                ...catalog.items
                    .where((c) => c.isFeatured)
                    .map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: CollectionCard(item: c),
                      ),
                    )
              else
                SizedBox(
                  height: 160 + MediaQuery.textScalerOf(context).scale(16) * 5,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final item in catalog.items.where(
                        (c) => c.isFeatured,
                      ))
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: SizedBox(
                            width: 176,
                            child: CollectionCard(item: item),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(s.howTo, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final step in [
                (Icons.qr_code_scanner, s.stepScan, s.stepScanBody),
                (Icons.view_in_ar_outlined, s.stepExplore, s.stepExploreBody),
                (Icons.headphones_outlined, s.stepListen, s.stepListenBody),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(step.$1),
                  title: Text(step.$2),
                  subtitle: Text(step.$3),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DemoHero extends StatelessWidget {
  const DemoHero({super.key});
  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.conceptArt;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Image.asset(
            'assets/demo/img/hero.jpg',
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
            semanticLabel: label,
          ),
          Positioned(
            right: 12,
            top: 12,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 10, color: ink),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
