import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import '../../main.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  Future<List<Map<String, dynamic>>> _load() async {
    final client = supabaseOrNull!;
    final userId = client.auth.currentUser!.id;
    final businesses = await client
        .from('favorite_businesses')
        .select('business:businesses(id,name,short_description)')
        .eq('user_id', userId);
    final events = await client
        .from('favorite_events')
        .select('event:events(id,title,summary)')
        .eq('user_id', userId);
    final places = await client
        .from('favorite_places')
        .select('place:places(id,name,description)')
        .eq('user_id', userId);
    return [
      ...businesses.map((row) => {'kind': 'businesses', ...?row['business']}),
      ...events.map((row) => {'kind': 'events', ...?row['event']}),
      ...places.map((row) => {'kind': 'places', ...?row['place']}),
    ];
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
              future: _load(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Impossibile caricare i preferiti: ${snapshot.error}',
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('Non hai ancora salvato preferiti.'),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: snapshot.data!
                      .map(
                        (item) => GlassPanel(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Icon(Icons.favorite, color: primary),
                            title: Text(
                              (item['name'] ?? item['title'] ?? '').toString(),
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
                            onTap: () => context.push(
                              '/detail/${item['kind']}/${item['id']}',
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
    );
  }
}
