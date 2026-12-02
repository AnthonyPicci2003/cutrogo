import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import '../widgets/app_bottom_navigation_bar.dart';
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
        .select(
          'business:businesses!inner(id,name,short_description,address,logo_path,status)',
        )
        .eq('user_id', user.id)
        .eq('business.status', 'published');
    final events = await client
        .from('favorite_events')
        .select(
          'event:events!inner(id,title,summary,starts_at,cover_path,status)',
        )
        .eq('user_id', user.id)
        .eq('event.status', 'published');
    final places = await client
        .from('favorite_places')
        .select(
          'place:places!inner(id,name,description,address,cover_path,status)',
        )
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
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        bottomNavigationBar: const AppBottomNavigationBar(selectedIndex: 4),
        appBar: AppBar(
          title: const Text('I miei preferiti'),
          bottom: client?.auth.currentUser == null
              ? null
              : const TabBar(
                  tabs: [
                    Tab(text: 'Attività'),
                    Tab(text: 'Eventi'),
                    Tab(text: 'Luoghi'),
                  ],
                ),
        ),
        body: client?.auth.currentUser == null
            ? Center(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.favorite_border_rounded,
                        size: 48,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Accedi per visualizzare i tuoi preferiti.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyLarge,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton(
                        onPressed: () => context.push('/auth'),
                        child: const Text('Accedi'),
                      ),
                    ],
                  ),
                ),
              )
            : FutureBuilder<List<Map<String, dynamic>>>(
                future: _items,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: AppSpacing.cardPadding,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 48,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Impossibile caricare i preferiti. Controlla la connessione e riprova.',
                              textAlign: TextAlign.center,
                            ),
                            TextButton(
                              onPressed: _refresh,
                              child: const Text('Riprova'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator.adaptive(),
                    );
                  }
                  final items = snapshot.data!;
                  return TabBarView(
                    children: [
                      _FavoriteList(
                        kind: 'businesses',
                        items: items
                            .where((item) => item['kind'] == 'businesses')
                            .toList(),
                        onRefresh: _refresh,
                      ),
                      _FavoriteList(
                        kind: 'events',
                        items: items
                            .where((item) => item['kind'] == 'events')
                            .toList(),
                        onRefresh: _refresh,
                      ),
                      _FavoriteList(
                        kind: 'places',
                        items: items
                            .where((item) => item['kind'] == 'places')
                            .toList(),
                        onRefresh: _refresh,
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _FavoriteList extends StatelessWidget {
  const _FavoriteList({
    required this.kind,
    required this.items,
    required this.onRefresh,
  });

  final String kind;
  final List<Map<String, dynamic>> items;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final titleField = kind == 'events' ? 'title' : 'name';
    final descriptionField = switch (kind) {
      'businesses' => 'short_description',
      'events' => 'summary',
      _ => 'description',
    };
    final browseRoute = switch (kind) {
      'businesses' => '/businesses',
      'events' => '/events',
      _ => '/discover',
    };
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.xxl),
          children: [
            const SizedBox(height: AppSpacing.huge),
            Icon(
              Icons.favorite_border_rounded,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Nessun contenuto salvato',
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Salva i contenuti che vuoi ritrovare più tardi.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: () => context.go(browseRoute),
              child: const Text('Sfoglia i contenuti'),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          final item = items[index];
          final title = item[titleField]?.toString() ?? '';
          final description = item[descriptionField]?.toString() ?? '';
          return AppPanel(
            child: Semantics(
              button: true,
              label: 'Apri $title',
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                leading: Icon(
                  Icons.favorite_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(title, style: AppTextStyles.headlineSmall),
                subtitle: description.isEmpty
                    ? null
                    : Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  await context.push('/detail/$kind/${item['id']}');
                  if (context.mounted) await onRefresh();
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
