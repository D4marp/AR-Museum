import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';

const demoEmail = 'demo@museum-ar.test';
const demoPassword = 'Demo-Museum-2026';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _register = false, _busy = false, _hidden = true;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  String _text(AppLocalizations s, AuthProblem p) => switch (p) {
    AuthProblem.badCredentials => s.authBadCredentials,
    AuthProblem.emailTaken => s.authEmailTaken,
    AuthProblem.weakPassword => s.authWeakPassword,
    AuthProblem.needsConfirmation => s.authNeedsConfirmation,
    AuthProblem.offline => s.authOffline,
    AuthProblem.demoAccount => s.authDemoProtected,
    AuthProblem.unknown => s.authUnknown,
  };

  Future<void> _submit() async {
    final s = AppLocalizations.of(context)!;
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final auth = ref.read(authProvider.notifier);
    try {
      var signedIn = true;
      if (_register) {
        signedIn = await auth.signUp(_email.text, _password.text, _name.text);
      } else {
        await auth.signIn(_email.text, _password.text);
      }
      if (signedIn) await ref.read(guestProvider.notifier).adoptGuest();
      if (!mounted) return;
      if (signedIn) {
        context.canPop() ? context.pop() : context.go('/profile');
        return;
      }
      setState(() {
        _register = false;
        _message = s.authNeedsConfirmation;
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => _message = _text(s, e.problem));
    } catch (_) {
      if (mounted) setState(() => _message = s.authUnknown);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _forgot() async {
    final s = AppLocalizations.of(context)!;
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _message = s.resetNeedsEmail);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await ref.read(authProvider.notifier).requestPasswordReset(email);
      if (mounted) setState(() => _message = s.resetSent);
    } on AuthException catch (e) {
      if (mounted) setState(() => _message = _text(s, e.problem));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_register ? s.signUp : s.signIn)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.account_circle_outlined,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                _register ? s.signUp : s.signIn,
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(s.accountSynced, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              if (!authAvailable)
                Text(
                  s.authUnavailable,
                  style: TextStyle(color: theme.colorScheme.error),
                )
              else ...[
                if (_register) ...[
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: s.displayName),
                    maxLength: 80,
                  ),
                  const SizedBox(height: 8),
                ],
                TextFormField(
                  key: const Key('login-email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: s.email),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return s.fieldRequired;
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
                        ? null
                        : s.fieldEmail;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('login-password'),
                  controller: _password,
                  obscureText: _hidden,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _busy ? null : _submit(),
                  decoration: InputDecoration(
                    labelText: s.password,
                    suffixIcon: IconButton(
                      tooltip: s.showPassword,
                      icon: Icon(
                        _hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _hidden = !_hidden),
                    ),
                  ),
                  validator: (v) {
                    if ((v ?? '').isEmpty) return s.fieldRequired;
                    return _register && v!.length < 8 ? s.fieldPassword : null;
                  },
                ),
                if (_message != null) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color:
                            _message == s.authNeedsConfirmation ||
                                _message == s.resetSent
                            ? theme.colorScheme.primary
                            : theme.colorScheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('login-submit'),
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_register ? s.signUp : s.signIn),
                ),
                if (!_register)
                  TextButton(
                    key: const Key('login-forgot'),
                    onPressed: _busy ? null : _forgot,
                    child: Text(s.forgotPassword),
                  ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _register = !_register;
                          _message = null;
                        }),
                  child: Text(_register ? s.haveAccount : s.noAccount),
                ),
                const Divider(height: 32),
                OutlinedButton.icon(
                  key: const Key('login-demo'),
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _register = false;
                          _email.text = demoEmail;
                          _password.text = demoPassword;
                          _message = null;
                        }),
                  icon: const Icon(Icons.badge_outlined),
                  label: Text(s.useDemo),
                ),
                const SizedBox(height: 8),
                Text(
                  s.demoHint,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
