import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';

/// Screen 2: Sign in / sign up with email or Google, plus password reset (#2).
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e, st) {
      debugPrint('Auth error: $e\n$st');
      setState(() => _error = AuthService.messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final auth = AuthService.instance;
    _run(() => _creating
        ? auth.signUp(_email.text, _password.text)
        : auth.signIn(_email.text, _password.text));
  }

  void _reset() {
    if (_email.text.trim().isEmpty) {
      setState(() => _error = 'Enter your email first, then tap Forgot password.');
      return;
    }
    _run(() async {
      await AuthService.instance.sendPasswordReset(_email.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email sent.')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.cream, Palette.peach],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    // Brand header
                    Container(
                      width: 84,
                      height: 84,
                      decoration: const BoxDecoration(color: Palette.deep, shape: BoxShape.circle),
                      child: const Icon(Icons.spa, size: 44, color: Palette.cream),
                    ),
                    const SizedBox(height: 16),
                    Text('Mental Zen',
                        style: text.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Palette.deep,
                        )),
                    const SizedBox(height: 6),
                    Text('Your private space to check in and reflect',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 28),

                    // Form card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(_creating ? 'Create your account' : 'Welcome back',
                                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  prefixIcon: Icon(Icons.mail_outline),
                                ),
                                validator: (v) =>
                                    (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _password,
                                obscureText: true,
                                autofillHints: const [AutofillHints.password],
                                decoration: const InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: Icon(Icons.lock_outline),
                                ),
                                validator: (v) =>
                                    (v == null || v.length < 6) ? 'At least 6 characters' : null,
                              ),
                              if (!_creating)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _busy ? null : _reset,
                                    child: const Text('Forgot password?'),
                                  ),
                                ),
                              if (_error != null)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Text(_error!, style: TextStyle(color: scheme.error)),
                                ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: _busy ? null : _submit,
                                child: _busy
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : Text(_creating ? 'Create account' : 'Sign in'),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Expanded(child: Divider()),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Text('or', style: TextStyle(color: scheme.onSurfaceVariant)),
                                  ),
                                  const Expanded(child: Divider()),
                                ],
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _busy ? null : () => _run(AuthService.instance.signInWithGoogle),
                                icon: const Icon(Icons.login),
                                label: const Text('Continue with Google'),
                                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => setState(() {
                        _creating = !_creating;
                        _error = null;
                      }),
                      child: Text(_creating ? 'Have an account? Sign in' : 'New here? Create an account'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'A self reflection tool, not a medical service. In crisis? Call or text 988.',
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
