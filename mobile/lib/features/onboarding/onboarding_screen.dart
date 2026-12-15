import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../home/home_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int step = 0;
  Future<void> finish() async {
    await ref.read(preferencesProvider).setBool('onboarding.v1', true);
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    // System back on step two returns to step one instead of leaving the app.
    return PopScope(
      canPop: step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => step = 0);
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: finish, child: Text(s.skip)),
              ),
              const SizedBox(height: 32),
              const DemoHero(),
              const SizedBox(height: 32),
              Text(
                '0${step + 1} / 02',
                style: const TextStyle(letterSpacing: 3),
              ),
              const SizedBox(height: 16),
              Text(
                step == 0 ? s.onboardingTitle : s.onboardingTitleTwo,
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 20),
              Text(
                step == 0 ? s.onboardingBody : s.onboardingBodyTwo,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 40),
              FilledButton(
                onPressed: step == 0 ? () => setState(() => step = 1) : finish,
                child: Text(step == 0 ? s.next : s.start),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
