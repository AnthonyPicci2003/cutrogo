import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profilo',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: const Color(0xFFE2F2EF),
            child: Icon(
              user == null ? Icons.person_outline : Icons.person,
              size: 34,
              color: const Color(0xFF087E75),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            user?.email ?? 'Esplora Cutro senza account',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 24),
          if (user == null)
            FilledButton.icon(
              onPressed: () => context.push('/auth'),
              icon: const Icon(Icons.login),
              label: const Text('Accedi o registrati'),
            )
          else ...[
            Card(
              color: Colors.white,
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
            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Elimina account'),
                onTap: _deleteAccount,
              ),
            ),
            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.favorite_border),
                title: const Text('I miei preferiti'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/favorites'),
              ),
            ),
            Card(
              color: Colors.white,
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
