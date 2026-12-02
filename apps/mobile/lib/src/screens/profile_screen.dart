import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/app_theme.dart';
import '../../main.dart';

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
    final controller = TextEditingController();
    final businessName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Richiedi account attività'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 160,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nome attività o associazione',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Invia richiesta'),
          ),
        ],
      ),
    );
    controller.dispose();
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
    final name = TextEditingController(
      text: (metadata['display_name'] ?? metadata['full_name'] ?? '')
          .toString(),
    );
    final phone = TextEditingController(
      text: (metadata['phone'] ?? user.phone ?? '').toString(),
    );
    final city = TextEditingController(
      text: (metadata['city'] ?? 'Cutro, KR').toString(),
    );
    final updated = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifica profilo'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome completo'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telefono'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: city,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Città'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Salva'),
          ),
        ],
      ),
    );

    try {
      if (updated == true) {
        await supabaseOrNull!.auth.updateUser(
          UserAttributes(
            data: {
              'display_name': name.text.trim(),
              'phone': phone.text.trim(),
              'city': city.text.trim(),
            },
          ),
        );
        if (mounted) {
          setState(() {});
          _showMessage('Profilo aggiornato.');
        }
      }
    } catch (error) {
      debugPrint('CutroGo profile update failed: ${error.runtimeType}');
      _showMessage('Profilo non aggiornato. Riprova.');
    } finally {
      name.dispose();
      phone.dispose();
      city.dispose();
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

  @override
  Widget build(BuildContext context) {
    final user = supabaseOrNull?.auth.currentUser;
    final colors = Theme.of(context).colorScheme;
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final displayName =
        (metadata['display_name'] ?? metadata['full_name'] ?? 'Esplora CutroGo')
            .toString();
    final username =
        (metadata['username'] ?? user?.email?.split('@').first ?? 'ospite')
            .toString();
    final phone = (metadata['phone'] ?? user?.phone ?? '').toString();
    final city = (metadata['city'] ?? 'Cutro, KR').toString();
    final avatarUrl = metadata['avatar_url']?.toString();

    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const Text('Il mio profilo')),
      body: RefreshIndicator(
        onRefresh: _refreshProfile,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.primary, width: 3),
                ),
                child: CircleAvatar(
                  radius: 37,
                  backgroundColor: colors.primary.withValues(alpha: .1),
                  backgroundImage: avatarUrl == null || avatarUrl.isEmpty
                      ? null
                      : NetworkImage(avatarUrl),
                  onBackgroundImageError: avatarUrl == null ? null : (_, _) {},
                  child: avatarUrl == null || avatarUrl.isEmpty
                      ? Text(
                          _initials(displayName),
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              displayName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '@$username',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            AppPanel(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _ProfileInfoRow(
                    icon: Icons.mail_outline,
                    value: user?.email ?? 'Email non disponibile',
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
            const SizedBox(height: 24),
            if (user == null)
              FilledButton(
                onPressed: () => context.push('/auth'),
                child: const Text('Accedi o registrati'),
              )
            else ...[
              FilledButton(
                onPressed: () => _editProfile(user),
                child: const Text('Modifica profilo'),
              ),
              const SizedBox(height: 10),
              if (_accountTypeLoaded && _isBusinessAccount)
                OutlinedButton(
                  onPressed: () => context.push('/business-dashboard'),
                  child: const Text('Le mie attività'),
                ),
              if (_accountTypeLoaded && !_isBusinessAccount) ...[
                const SizedBox(height: 10),
                if (_accountRequestStatus == 'pending')
                  const Text(
                    'Richiesta per account attività in revisione.',
                    textAlign: TextAlign.center,
                  )
                else ...[
                  OutlinedButton(
                    onPressed: _accountRequestSubmitting
                        ? null
                        : _requestBusinessAccountTypeChange,
                    child: Text(
                      _accountRequestStatus == 'rejected'
                          ? 'Invia una nuova richiesta account attività'
                          : 'Richiedi account attività o associazione',
                    ),
                  ),
                  if (_accountRequestStatus == 'rejected' &&
                      (_accountRequestNote?.isNotEmpty ?? false))
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Ultima richiesta respinta: $_accountRequestNote',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ],
              if (_isAdmin) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => context.push('/section-badges'),
                  child: const Text('Personalizza i badge'),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => context.push('/favorites'),
                child: const Text('I miei preferiti'),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: _signOut,
                style: TextButton.styleFrom(foregroundColor: colors.error),
                child: const Text('Esci dall’account'),
              ),
              Center(
                child: TextButton(
                  onPressed: _deleteAccount,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onSurfaceVariant,
                  ),
                  child: const Text('Elimina account'),
                ),
              ),
            ],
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
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(child: Text(value, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
