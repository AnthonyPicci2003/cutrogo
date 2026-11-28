import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import '../../main.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  StreamSubscription<dynamic>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = supabaseOrNull?.auth.onAuthStateChange.listen((_) {
      if (mounted) setState(() {});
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
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Impossibile uscire: $error')));
      }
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Account eliminato.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Eliminazione non riuscita: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = supabaseOrNull?.auth.currentUser;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profilo',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: colors.primary.withValues(alpha: .12),
            child: Icon(
              user == null ? Icons.person_outline : Icons.person,
              size: 34,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            user?.email ?? 'Esplora CutroGo senza account',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 24),
          if (user == null)
            FilledButton.icon(
              onPressed: () => context.push('/auth'),
              icon: const Icon(Icons.login),
              label: const Text('Accedi o registrati'),
            )
          else ...[
            GlassPanel(
              child: ListTile(
                leading: const Icon(Icons.store_mall_directory_outlined),
                title: const Text('Area attività'),
                subtitle: const Text(
                  'Invia una richiesta o gestisci una scheda verificata',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/business-dashboard'),
              ),
            ),
            GlassPanel(
              child: ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Elimina account'),
                onTap: _deleteAccount,
              ),
            ),
            GlassPanel(
              child: ListTile(
                leading: const Icon(Icons.favorite_border),
                title: const Text('I miei preferiti'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/favorites'),
              ),
            ),
            GlassPanel(
              child: ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Esci'),
                onTap: _signOut,
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            'CutroGo raccoglie informazioni pubbliche su attività, eventi e luoghi. '
            'Le richieste delle attività vengono verificate prima di concedere accesso.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
