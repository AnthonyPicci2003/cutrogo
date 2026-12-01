import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../main.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _businessName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isRegister = false;
  String _accountType = 'personal';
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _businessName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final client = supabaseOrNull;
    if (client == null) {
      _showMessage('Configura Supabase prima di accedere.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (_isRegister) {
        final response = await client.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {
            'display_name': _name.text.trim(),
            'account_type': _accountType,
            'business_name': _accountType == 'business'
                ? _businessName.text.trim()
                : null,
          },
          emailRedirectTo: 'it.cutrogo.mobile://login-callback/',
        );
        if (response.session == null) {
          _showMessage(
            'Registrazione inviata. Controlla la tua email per confermare l’account.',
          );
        } else {
          if (mounted) context.go('/profile');
        }
      } else {
        await client.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (mounted) context.go('/profile');
      }
    } catch (error) {
      debugPrint('CutroGo authentication failed: ${error.runtimeType}');
      _showMessage('Autenticazione non riuscita. Controlla i dati e riprova.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      _showMessage('Inserisci prima l’indirizzo email del tuo account.');
      return;
    }
    final client = supabaseOrNull;
    if (client == null) {
      _showMessage('Configura Supabase prima di recuperare la password.');
      return;
    }
    setState(() => _busy = true);
    try {
      await client.auth.resetPasswordForEmail(
        email,
        redirectTo: 'it.cutrogo.mobile://login-callback/',
      );
      _showMessage(
        'Se l’indirizzo è registrato, riceverai le istruzioni via email.',
      );
    } catch (error) {
      debugPrint('CutroGo password reset failed: ${error.runtimeType}');
      _showMessage(
        'Impossibile inviare il recupero password. Riprova più tardi.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Icon(
                      Icons.account_circle_outlined,
                      size: 36,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isRegister ? 'Crea il tuo account' : 'Bentornato',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      letterSpacing: -.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (_isRegister) ...[
                    const Text(
                      'Entrambi gli account includono tutte le funzioni dell’app. L’account attività aggiunge lo spazio per richiedere e gestire le proprie schede.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _accountType,
                      decoration: const InputDecoration(
                        labelText: 'Tipo di account',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'personal',
                          child: Text('Personale'),
                        ),
                        DropdownMenuItem(
                          value: 'business',
                          child: Text('Attività o associazione'),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _accountType = value ?? 'personal'),
                    ),
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Il tuo nome',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Inserisci il tuo nome.'
                          : null,
                    ),
                    if (_accountType == 'business') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _businessName,
                        decoration: const InputDecoration(
                          labelText: 'Nome attività o associazione',
                        ),
                        validator: (value) =>
                            _accountType == 'business' &&
                                (value == null || value.trim().isEmpty)
                            ? 'Inserisci il nome dell’attività o associazione.'
                            : null,
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      return email.contains('@')
                          ? null
                          : 'Inserisci un’email valida.';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: (value) => (value?.length ?? 0) >= 8
                        ? null
                        : 'Usa almeno 8 caratteri.',
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isRegister ? 'Registrati' : 'Accedi'),
                  ),
                  if (!_isRegister)
                    TextButton(
                      onPressed: _busy ? null : _resetPassword,
                      child: const Text('Password dimenticata?'),
                    ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _isRegister = !_isRegister),
                    child: Text(
                      _isRegister
                          ? 'Hai già un account? Accedi'
                          : 'Non hai un account? Registrati',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
