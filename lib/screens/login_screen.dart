import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backend.dart';
import '../models/account.dart';
import '../state/providers.dart';
import '../widgets/page_frame.dart';

/// Sign in, or create an account. After a sign-in the router leaves this
/// screen by itself.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final auth = ref.read(authRepositoryProvider);
    try {
      if (_register) {
        final signedIn = await auth.signUp(
          email: _email.text,
          password: _password.text,
        );
        if (!signedIn && mounted) {
          setState(() {
            _register = false;
            _info = 'Account created. Confirm your email address, then sign in.';
          });
        }
      } else {
        await auth.signIn(email: _email.text, password: _password.text);
      }
    } on BackendException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('BuildCheck'),
        actions: [
          IconButton(
            tooltip: 'About and privacy',
            icon: const Icon(Icons.info_outline),
            onPressed: () => context.go('/about'),
          ),
        ],
      ),
      body: PageFrame(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                _register ? 'Create an account' : 'Sign in',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Your account keeps your saved comparisons on every device.',
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: validateEmail,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                decoration: InputDecoration(
                  labelText: 'Password',
                  helperText: _register
                      ? 'At least $minPasswordLength characters.'
                      : null,
                  border: const OutlineInputBorder(),
                ),
                obscureText: true,
                autofillHints: [
                  _register ? AutofillHints.newPassword : AutofillHints.password,
                ],
                onFieldSubmitted: (_) => _submit(),
                validator: _register
                    ? validatePassword
                    : (v) => (v ?? '').isEmpty ? 'Enter your password.' : null,
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              if (_info != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_info!),
                ),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_register ? 'Create account' : 'Sign in'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _register = !_register;
                          _error = null;
                          _info = null;
                        }),
                child: Text(
                  _register
                      ? 'I already have an account'
                      : 'No account yet? Create one',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
