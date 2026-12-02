import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../main.dart';
import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({this.startWithRegistration = false, super.key});

  final bool startWithRegistration;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _businessName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _isRegister = false;
  bool _showPassword = false;
  String _accountType = 'personal';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _isRegister = widget.startWithRegistration;
  }

  @override
  void dispose() {
    _name.dispose();
    _businessName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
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
      appBar: AppBar(title: Text(_isRegister ? 'Crea account' : 'Accedi')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Icon(
                      Icons.location_city_rounded,
                      size: 40,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    _isRegister ? 'Crea il tuo account' : 'Entra in CutroGo',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.displayMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _isRegister
                        ? 'Unisciti alla comunità di Cutro'
                        : 'Accedi o crea un account per salvare i tuoi preferiti',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  if (_isRegister) ...[
                    AppPanel(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Text(
                              'Tipo di account',
                              style: AppTextStyles.headlineSmall,
                            ),
                          ),
                          RadioGroup<String>(
                            groupValue: _accountType,
                            onChanged: (value) => setState(
                              () => _accountType = value ?? 'personal',
                            ),
                            child: Column(
                              children: [
                                RadioListTile<String>(
                                  value: 'personal',
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                  ),
                                  title: const Text('Account personale'),
                                  subtitle: const Text(
                                    'Esplora Cutro, salva i tuoi preferiti',
                                  ),
                                ),
                                RadioListTile<String>(
                                  value: 'business',
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                  ),
                                  title: const Text('Attività o associazione'),
                                  subtitle: const Text(
                                    'Gestisci la scheda della tua attività',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Nome'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Inserisci il tuo nome.'
                          : null,
                    ),
                    if (_accountType == 'business') ...[
                      const SizedBox(height: AppSpacing.md),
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
                    const SizedBox(height: AppSpacing.md),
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
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _password,
                    obscureText: !_showPassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        tooltip: _showPassword
                            ? 'Nascondi password'
                            : 'Mostra password',
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    validator: (value) => (value?.length ?? 0) >= 8
                        ? null
                        : 'Usa almeno 8 caratteri.',
                  ),
                  if (_isRegister) ...[
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _confirmPassword,
                      obscureText: !_showPassword,
                      decoration: const InputDecoration(
                        labelText: 'Conferma password',
                      ),
                      validator: (value) => value == _password.text
                          ? null
                          : 'Le password non coincidono.',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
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
                          : 'Non hai un account? Crea un account',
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
