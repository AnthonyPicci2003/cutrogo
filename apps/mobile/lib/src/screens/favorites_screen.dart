import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import '../../main.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<Map<String, dynamic>>> _items;
  StreamSubscription<dynamic>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _items = _load();
    _authSubscription = supabaseOrNull?.auth.onAuthStateChange.listen((_) {
      if (mounted) setState(() => _items = _load());
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return [];

    final businesses = await client
        .from('favorite_businesses')
        .select('business:businesses!inner(id,name,short_description,status)')
        .eq('user_id', user.id)
        .eq('business.status', 'published');
    final events = await client
        .from('favorite_events')
        .select('event:events!inner(id,title,summary,status)')
        .eq('user_id', user.id)
        .eq('event.status', 'published');
    final places = await client
        .from('favorite_places')
        .select('place:places!inner(id,name,description,status)')
        .eq('user_id', user.id)
        .eq('place.status', 'published');

    return [
      ...businesses.map((row) => {'kind': 'businesses', ...row['business']}),
      ...events.map((row) => {'kind': 'events', ...row['event']}),
      ...places.map((row) => {'kind': 'places', ...row['place']}),
    ];
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _items = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    final client = supabaseOrNull;
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(title: const Text('I miei preferiti')),
      body: client?.auth.currentUser == null
          ? const Center(
              child: Text('Accedi per visualizzare i tuoi preferiti.'),
            )
          : FutureBuilder<List<Map<String, dynamic>>>(
              future: _items,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Impossibile caricare i preferiti. Controlla la connessione e riprova.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Riprova'),
                        ),
                      ],
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data!;
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 180),
                            Center(
                              child: Text(
                                'Non hai ancora salvato preferiti pubblicati.',
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: items
                              .map(
                                (item) => AppPanel(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: Icon(
                                      Icons.favorite,
                                      color: primary,
                                    ),
                                    title: Text(
                                      (item['name'] ?? item['title'] ?? '')
                                          .toString(),
                                    ),
                                    subtitle: Text(
                                      (item['short_description'] ??
                                              item['summary'] ??
                                              item['description'] ??
                                              '')
                                          .toString(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: () async {
                                      await context.push(
                                        '/detail/${item['kind']}/${item['id']}',
                                      );
                                      if (mounted) _refresh();
                                    },
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                );
              },
            ),
    );
  }
}
