import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/app_theme.dart';
import '../../main.dart';
import '../widgets/business_account_request_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  StreamSubscription<dynamic>? _authSubscription;
  bool _isAdmin = false;
  bool _isBusinessAccount = false;
  bool _accountTypeLoaded = false;
  bool _accountRequestSubmitting = false;
  String? _accountRequestStatus;
  String? _accountRequestNote;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAdminRole());
    unawaited(_loadAccountType());
    _authSubscription = supabaseOrNull?.auth.onAuthStateChange.listen((_) {
      unawaited(_refreshProfile());
    });
  }

  Future<void> _refreshProfile() async {
    if (mounted) setState(() {});
    await Future.wait([_loadAdminRole(), _loadAccountType()]);
    if (mounted) setState(() {});
  }

  Future<void> _loadAccountType() async {
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      if (mounted) {
        setState(() {
          _isBusinessAccount = false;
          _accountRequestStatus = null;
          _accountRequestNote = null;
          _accountTypeLoaded = true;
        });
      }
      return;
    }
    try {
      final row = await client
          .from('profiles')
          .select('account_type')
          .eq('id', user.id)
          .maybeSingle();
      final request = await client
          .from('account_type_change_requests')
          .select('status,review_note')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (mounted) {
        setState(() {
          _isBusinessAccount = row?['account_type'] == 'business';
          _accountRequestStatus = request?['status']?.toString();
          _accountRequestNote = request?['review_note']?.toString();
          _accountTypeLoaded = true;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isBusinessAccount = false;
          _accountTypeLoaded = true;
        });
        _showMessage('Impossibile verificare il tipo di account.');
        debugPrint('CutroGo account type load failed: ${error.runtimeType}');
      }
    }
  }

  Future<void> _requestBusinessAccountTypeChange() async {
    final businessName = await showDialog<String>(
      context: context,
      builder: (_) => const BusinessAccountRequestDialog(),
    );
    if (businessName == null) return;
    if (businessName.isEmpty) {
      _showMessage('Inserisci il nome dell’attività o associazione.');
      return;
    }

    final client = supabaseOrNull;
    if (client == null) return;
    setState(() => _accountRequestSubmitting = true);
    try {
      await client.rpc(
        'request_business_account_type_change',
        params: {'requested_business_name': businessName},
      );
      await _loadAccountType();
      if (mounted) _showMessage('Richiesta inviata per la verifica.');
    } catch (error) {
      debugPrint('CutroGo account type request failed: ${error.runtimeType}');
      _showMessage('Richiesta non inviata. Riprova più tardi.');
    } finally {
      if (mounted) setState(() => _accountRequestSubmitting = false);
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _signOut() async {
    try {
      await supabaseOrNull?.auth.signOut();
      if (mounted) setState(() {});
    } catch (error) {
      debugPrint('CutroGo sign out failed: ${error.runtimeType}');
      _showMessage('Impossibile uscire dall’account. Riprova.');
    }
  }

  Future<void> _loadAdminRole() async {
    final client = supabaseOrNull;
    if (client?.auth.currentUser == null) {
      if (mounted) setState(() => _isAdmin = false);
      return;
    }
    try {
      final isAdmin = await client!.rpc('has_admin_role') as bool;
      if (mounted) setState(() => _isAdmin = isAdmin);
    } catch (error) {
      debugPrint('CutroGo admin role check failed: ${error.runtimeType}');
      _showMessage('Impossibile verificare i permessi amministrativi.');
    }
  }

  Future<void> _editProfile(User user) async {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final profile = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _ProfileEditDialog(
        name: (metadata['display_name'] ?? metadata['full_name'] ?? '')
            .toString(),
        phone: (metadata['phone'] ?? user.phone ?? '').toString(),
        city: (metadata['city'] ?? 'Cutro, KR').toString(),
      ),
    );
    if (profile == null) return;

    try {
      await supabaseOrNull!.auth.updateUser(UserAttributes(data: profile));
      if (mounted) {
        setState(() {});
        _showMessage('Profilo aggiornato.');
      }
    } catch (error) {
      debugPrint('CutroGo profile update failed: ${error.runtimeType}');
      _showMessage('Profilo non aggiornato. Riprova.');
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminare l’account?'),
        content: const Text(
          'L’eliminazione è permanente. I dati del profilo e i preferiti saranno rimossi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Elimina account'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final client = supabaseOrNull;
    if (client == null) return;
    try {
      final response = await client.functions.invoke('delete-account');
      if (response.status < 200 || response.status >= 300) {
        throw StateError(
          'Il servizio ha risposto con stato ${response.status}.',
        );
      }
      await client.auth.signOut();
      if (mounted) {
        context.go('/home');
        _showMessage('Account eliminato.');
      }
    } catch (error) {
      debugPrint('CutroGo account deletion failed: ${error.runtimeType}');
      _showMessage('Eliminazione account non riuscita. Riprova più tardi.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _chooseTheme() async {
    final themeController = AppThemeController.of(context);
    var selected = themeController.themeMode;
    var saved = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xxl,
              AppSpacing.sm,
              AppSpacing.xxl,
              AppSpacing.xxl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Tema', style: AppTextStyles.headlineLarge),
                const SizedBox(height: AppSpacing.md),
                RadioGroup<ThemeMode>(
                  groupValue: selected,
                  onChanged: (value) {
                    if (value == null) return;
                    setSheetState(() => selected = value);
                    themeController.onPreviewChanged(value);
                  },
                  child: Column(
                    children: [
                      RadioListTile<ThemeMode>(
                        value: ThemeMode.system,
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.brightness_auto_outlined),
                        title: const Text('Automatico'),
                        subtitle: const Text(
                          'Usa l’impostazione del dispositivo',
                        ),
                      ),
                      RadioListTile<ThemeMode>(
                        value: ThemeMode.light,
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.light_mode_outlined),
                        title: const Text('Chiaro'),
                        subtitle: const Text('Sempre tema chiaro'),
                      ),
                      RadioListTile<ThemeMode>(
                        value: ThemeMode.dark,
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.dark_mode_outlined),
                        title: const Text('Scuro'),
                        subtitle: const Text('Sempre tema scuro'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: () async {
                    try {
                      saved = true;
                      await themeController.onSave(selected);
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    } catch (error) {
                      debugPrint(
                        'CutroGo theme preference save failed: ${error.runtimeType}',
                      );
                      if (sheetContext.mounted) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Preferenza salvata sul dispositivo, ma non sincronizzata con il profilo.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Salva'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!saved) themeController.onPreviewChanged(themeController.themeMode);
  }

  @override
  Widget build(BuildContext context) {
    final user = supabaseOrNull?.auth.currentUser;
    final colors = Theme.of(context).colorScheme;
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final displayName =
        (metadata['display_name'] ??
                metadata['full_name'] ??
                (user == null ? 'Benvenuto su CutroGo' : 'Il tuo profilo'))
            .toString();
    final username =
        (metadata['username'] ?? user?.email?.split('@').first ?? 'ospite')
            .toString();
    final phone = (metadata['phone'] ?? user?.phone ?? '').toString();
    final city = (metadata['city'] ?? 'Cutro, KR').toString();
    final avatarUrl = metadata['avatar_url']?.toString();

    return Scaffold(
      appBar: AppBar(title: const Text('Profilo')),
      body: RefreshIndicator(
        onRefresh: _refreshProfile,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            AppPanel(
              tint: colors.primary.withValues(alpha: .12),
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.primary.withValues(alpha: .55),
                        width: 2,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 31,
                      backgroundColor: colors.primary.withValues(alpha: .12),
                      backgroundImage: avatarUrl == null || avatarUrl.isEmpty
                          ? null
                          : NetworkImage(avatarUrl),
                      onBackgroundImageError: avatarUrl == null
                          ? null
                          : (_, _) {},
                      child: avatarUrl == null || avatarUrl.isEmpty
                          ? Text(
                              _initials(displayName),
                              style: AppTextStyles.headlineLarge.copyWith(
                                color: colors.primary,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user == null ? 'IL TUO SPAZIO' : 'BENTORNATO',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: colors.primary,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headlineLarge,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user == null ? 'Esplora come ospite' : '@$username',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            if (user != null) ...[
              Text(
                'I tuoi dati',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              AppPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  children: [
                    _ProfileInfoRow(
                      icon: Icons.mail_outline,
                      value: user.email ?? 'Email non disponibile',
                    ),
                    Divider(height: 1, color: colors.outlineVariant),
                    _ProfileInfoRow(
                      icon: Icons.phone_outlined,
                      value: phone.isEmpty
                          ? 'Aggiungi numero di telefono'
                          : phone,
                    ),
                    Divider(height: 1, color: colors.outlineVariant),
                    _ProfileInfoRow(
                      icon: Icons.location_on_outlined,
                      value: city,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xxl),
            Text('Preferenze', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            AppPanel(
              child: ListTile(
                leading: Icon(switch (AppThemeController.of(
                  context,
                ).themeMode) {
                  ThemeMode.system => Icons.brightness_auto_outlined,
                  ThemeMode.light => Icons.light_mode_outlined,
                  ThemeMode.dark => Icons.dark_mode_outlined,
                }, color: colors.primary),
                title: const Text('Tema'),
                subtitle: Text(switch (AppThemeController.of(
                  context,
                ).themeMode) {
                  ThemeMode.system => 'Automatico',
                  ThemeMode.light => 'Chiaro',
                  ThemeMode.dark => 'Scuro',
                }),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _chooseTheme,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              user == null ? 'Continua con CutroGo' : 'Account e strumenti',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (user == null)
              Column(
                children: [
                  FilledButton(
                    onPressed: () => context.push('/auth'),
                    child: const Text('Accedi'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton(
                    onPressed: () => context.push('/auth?mode=register'),
                    child: const Text('Crea account'),
                  ),
                ],
              )
            else ...[
              FilledButton.icon(
                onPressed: () => _editProfile(user),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Modifica profilo'),
              ),
              const SizedBox(height: 12),
              if (_accountTypeLoaded && _isBusinessAccount)
                OutlinedButton.icon(
                  onPressed: () => context.push('/business-dashboard'),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Le mie attività'),
                ),
              if (_accountTypeLoaded && !_isBusinessAccount) ...[
                const SizedBox(height: 12),
                if (_accountRequestStatus == 'pending')
                  AppPanel(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.hourglass_top_rounded,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Richiesta per account attività in revisione.',
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  OutlinedButton.icon(
                    onPressed: _accountRequestSubmitting
                        ? null
                        : _requestBusinessAccountTypeChange,
                    icon: _accountRequestSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.storefront_outlined),
                    label: Text(
                      _accountRequestStatus == 'rejected'
                          ? 'Invia una nuova richiesta account attività'
                          : 'Richiedi account attività o associazione',
                    ),
                  ),
                  if (_accountRequestStatus == 'rejected' &&
                      (_accountRequestNote?.isNotEmpty ?? false))
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Ultima richiesta respinta: $_accountRequestNote',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ],
              if (_isAdmin) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.push('/section-badges'),
                  icon: const Icon(Icons.tune_rounded),
                  label: const Text('Personalizza i badge'),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.push('/favorites'),
                icon: const Icon(Icons.favorite_border_rounded),
                label: const Text('I miei preferiti'),
              ),
              const SizedBox(height: 24),
              AppPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.logout_rounded, color: colors.error),
                      title: Text(
                        'Esci dall’account',
                        style: TextStyle(color: colors.error),
                      ),
                      onTap: _signOut,
                    ),
                    Divider(height: 1, color: colors.outlineVariant),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.onSurfaceVariant,
                      ),
                      title: Text(
                        'Elimina account',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      onTap: _deleteAccount,
                    ),
                  ],
                ),
              ),
            ],
            if (user == null)
              Center(
                child: TextButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('Continua a esplorare'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _initials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    final initials = parts.take(2).map((part) => part[0].toUpperCase()).join();
    return initials.isEmpty ? 'C' : initials;
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Icon(icon, size: 20, color: colors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileEditDialog extends StatefulWidget {
  const _ProfileEditDialog({
    required this.name,
    required this.phone,
    required this.city,
  });

  final String name;
  final String phone;
  final String city;

  @override
  State<_ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<_ProfileEditDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _phone = TextEditingController(text: widget.phone);
  late final _city = TextEditingController(text: widget.city);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifica profilo'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome completo'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Telefono'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _city,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Città'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop({
            'display_name': _name.text.trim(),
            'phone': _phone.text.trim(),
            'city': _city.text.trim(),
          }),
          child: const Text('Salva'),
        ),
      ],
    );
  }
}
