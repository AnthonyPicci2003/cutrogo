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
  bool _savingPreferences = false;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAdminRole());
    _authSubscription = supabaseOrNull?.auth.onAuthStateChange.listen((_) {
      if (mounted) setState(() {});
      unawaited(_loadAdminRole());
    });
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
      _showMessage('Impossibile uscire: $error');
    }
  }

  Future<void> _loadAdminRole() async {
    final client = supabaseOrNull;
    if (client?.auth.currentUser == null) return;
    try {
      final isAdmin = await client!.rpc('has_admin_role') as bool;
      if (mounted) setState(() => _isAdmin = isAdmin);
    } catch (error) {
      _showMessage('Ruolo amministratore non verificato: $error');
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
        if (mounted) _showMessage('Profilo aggiornato.');
      }
    } catch (error) {
      _showMessage('Aggiornamento non riuscito: $error');
    } finally {
      name.dispose();
      phone.dispose();
      city.dispose();
    }
  }

  Future<void> _setNotifications(bool enabled) async {
    final client = supabaseOrNull;
    if (client == null || _savingPreferences) return;
    setState(() => _savingPreferences = true);
    try {
      await client.auth.updateUser(
        UserAttributes(data: {'notifications_enabled': enabled}),
      );
      if (mounted) _showMessage('Preferenza notifiche salvata.');
    } catch (error) {
      _showMessage('Impossibile salvare la preferenza: $error');
    } finally {
      if (mounted) setState(() => _savingPreferences = false);
    }
  }

  Future<void> _showPreferences(User? user) async {
    if (user == null) {
      context.push('/auth');
      return;
    }
    final enabled = user.userMetadata?['notifications_enabled'] == true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Preferenze notifiche'),
        content: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: enabled,
          title: const Text('Aggiornamenti CutroGo'),
          subtitle: const Text(
            'Salva la preferenza per le comunicazioni future.',
          ),
          onChanged: _savingPreferences
              ? null
              : (value) {
                  Navigator.pop(context);
                  _setNotifications(value);
                },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Chiudi'),
          ),
        ],
      ),
    );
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
      _showMessage('Eliminazione non riuscita: $error');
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
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Il mio profilo'),
        actions: [
          IconButton(
            tooltip: 'Preferenze notifiche',
            onPressed: () => _showPreferences(user),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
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
                  value: phone.isEmpty ? 'Aggiungi numero di telefono' : phone,
                ),
                Divider(height: 1, color: colors.outlineVariant),
                _ProfileInfoRow(icon: Icons.location_on_outlined, value: city),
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
            OutlinedButton(
              onPressed: () => context.push('/business-dashboard'),
              child: const Text('Le mie attività'),
            ),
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
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => _showPreferences(user),
              child: const Text('Preferenze notifiche'),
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
