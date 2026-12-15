import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(s.about, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(
            ref.watch(catalogProvider).asData?.value.museum['about'] ??
                'Museum AR · 0.1.0',
          ),
          const SizedBox(height: 32),
          Text(s.privacy, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(s.privacyBody),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: () async {
              await ref
                  .read(preferencesProvider)
                  .remove(ref.read(repositoryProvider).cacheKey);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(s.cacheCleared)));
              }
            },
            icon: const Icon(Icons.cleaning_services_outlined),
            label: Text(s.clearCache),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'Museum AR',
              applicationVersion: '0.1.0',
            ),
            icon: const Icon(Icons.description_outlined),
            label: Text(s.licenses),
          ),
        ],
      ),
    );
  }
}
