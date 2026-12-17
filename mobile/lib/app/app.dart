import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/home/home_screen.dart';
import '../features/explore/explore_screen.dart';
import '../features/collection/detail_screen.dart';
import '../features/scanner/scanner_screen.dart';
import '../features/saved/saved_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import '../shared/models/catalog.dart';
import 'theme.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final seen = ref.read(preferencesProvider).getBool('onboarding.v1') ?? false;
  final router = GoRouter(
    initialLocation: seen ? '/' : '/onboarding',
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            MuseumShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
          GoRoute(path: '/explore', builder: (_, _) => const ExploreScreen()),
          GoRoute(path: '/saved', builder: (_, _) => const SavedScreen()),
          GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
        ],
      ),
      GoRoute(path: '/scan', builder: (_, _) => const ScannerScreen()),
      GoRoute(
        path: '/collection/:id',
        builder: (_, state) => DetailScreen(
          id: state.pathParameters['id']!,
          initial: state.extra is Collection ? state.extra as Collection : null,
        ),
      ),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class MuseumApp extends ConsumerWidget {
  const MuseumApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider).asData?.value;
    final prefs = ref.read(preferencesProvider);
    final paletteKey = 'branding.v1.${ref.read(repositoryProvider).cacheKey}';
    var palette = validatedPalette(catalog?.museum['theme_config']);
    if (palette == null) {
      try {
        palette = validatedPalette(
          jsonDecode(prefs.getString(paletteKey) ?? '{}'),
        );
      } catch (_) {
        /* Local fallback */
      }
    }
    ref.listen(catalogProvider, (_, next) {
      final raw = next.asData?.value.museum['theme_config'];
      if (validatedPalette(raw) != null) {
        prefs.setString(paletteKey, jsonEncode(raw));
      }
    });
    return MaterialApp.router(
      title: catalog?.museum['app_display_name'] as String? ?? 'Museum AR',
      debugShowCheckedModeBanner: false,
      theme: museumTheme(palette),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

class MuseumShell extends StatelessWidget {
  const MuseumShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    const paths = ['/', '/explore', '/scan', '/saved', '/profile'];
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 11)),
        selectedIndex: paths.indexOf(location).clamp(0, 4),
        onDestinationSelected: (i) {
          if (i == 2) {
            context.push('/scan');
          } else {
            context.go(paths[i]);
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: s.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            label: s.explore,
          ),
          NavigationDestination(
            icon: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.qr_code_scanner,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
            label: s.scan,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bookmark_border),
            label: s.favorites,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: s.profile,
          ),
        ],
      ),
    );
  }
}
