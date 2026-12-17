import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/catalog_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final session = ref.watch(authProvider);
    final theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(s.profile, style: theme.textTheme.headlineMedium),
          if (session == null) ...[
            const SizedBox(height: 24),
            if (authAvailable)
              FilledButton.icon(
                key: const Key('profile-sign-in'),
                onPressed: () => context.push('/login'),
                icon: const Icon(Icons.login),
                label: Text(s.signIn),
              ),
            EmptyView(
              title: s.guest,
              body: s.guestBody,
              icon: Icons.person_outline,
            ),
          ] else ...[
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(
                        (session.displayName.isNotEmpty
                                ? session.displayName
                                : session.email)
                            .characters
                            .first
                            .toUpperCase(),
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (session.displayName.isNotEmpty)
                            Text(
                              session.displayName,
                              style: theme.textTheme.titleMedium,
                            ),
                          Text(session.email),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(s.accountSynced),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('profile-sign-out'),
              onPressed: () => ref.read(authProvider.notifier).signOut(),
              icon: const Icon(Icons.logout),
              label: Text(s.signOut),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
            label: Text(s.settings),
          ),
        ],
      ),
    );
  }
}
