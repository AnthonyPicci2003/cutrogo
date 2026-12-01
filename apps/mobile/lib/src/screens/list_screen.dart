import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/content_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/badge_uploader.dart';
import '../widgets/section_badge_icon.dart';
import '../../main.dart';

enum ListKind { businesses, events, places, services }

class ListScreen extends StatefulWidget {
  const ListScreen.businesses({super.key}) : kind = ListKind.businesses;
  const ListScreen.events({super.key}) : kind = ListKind.events;
  const ListScreen.discover({super.key}) : kind = ListKind.places;
  const ListScreen.services({super.key}) : kind = ListKind.services;

  final ListKind kind;

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  final _search = TextEditingController();
  late Future<List<Map<String, dynamic>>> _items;
  late Future<List<Map<String, dynamic>>> _categories;
  String? _categoryId;
  final List<Map<String, dynamic>> _moreItems = [];
  bool _loadingMore = false;
  bool _hasMore = true;

  String get _title => switch (widget.kind) {
    ListKind.businesses => 'Attività',
    ListKind.events => 'Eventi',
    ListKind.places => 'Scopri Cutro',
    ListKind.services => 'Servizi utili',
  };

  @override
  void initState() {
    super.initState();
    _items = _load();
    _categories = _loadCategories();
  }

  Future<List<Map<String, dynamic>>> _loadCategories() async {
    final client = supabaseOrNull;
    if (client == null) return [];
    return await client
        .from('business_categories')
        .select('id,name')
        .eq('is_active', true)
        .order('sort_order');
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final repository = contentRepository;
    if (repository == null) return [];
    return switch (widget.kind) {
      ListKind.businesses => repository.listBusinesses(
        search: _search.text,
        categoryId: _categoryId,
      ),
      ListKind.events => repository.listEvents(search: _search.text),
      ListKind.places => repository.listPlaces(search: _search.text),
      ListKind.services => repository.listServices(search: _search.text),
    };
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() {
      _moreItems.clear();
      _hasMore = true;
      _items = next;
    });
    await next;
  }

  Future<void> _loadMore(int loadedCount) async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final repository = contentRepository;
      if (repository == null) return;
      final offset = loadedCount + _moreItems.length;
      final page = switch (widget.kind) {
        ListKind.businesses => await repository.listBusinesses(
          search: _search.text,
          categoryId: _categoryId,
          offset: offset,
        ),
        ListKind.events => await repository.listEvents(
          search: _search.text,
          offset: offset,
        ),
        ListKind.places => await repository.listPlaces(
          search: _search.text,
          offset: offset,
        ),
        ListKind.services => await repository.listServices(
          search: _search.text,
          offset: offset,
        ),
      };
      if (mounted) {
        setState(() {
          _moreItems.addAll(page);
          _hasMore = page.length == 50;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Caricamento altri risultati non riuscito.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasBackend = contentRepository != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          if (widget.kind == ListKind.places)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const _ServicesScreen(),
                  ),
                ),
                icon: const Icon(Icons.health_and_safety_outlined),
                label: const Text('Consulta i servizi utili'),
              ),
            ),
          if (widget.kind == ListKind.businesses && hasBackend)
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _categories,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('Categorie non disponibili: ${snapshot.error}'),
                  );
                }
                return SizedBox(
                  height: 44,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    children: [
                      ChoiceChip(
                        label: const Text('Tutte'),
                        selected: _categoryId == null,
                        onSelected: (_) {
                          setState(() {
                            _categoryId = null;
                            _moreItems.clear();
                            _hasMore = true;
                            _items = _load();
                          });
                        },
                      ),
                      ...?snapshot.data?.map(
                        (category) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            label: Text(category['name'].toString()),
                            selected: _categoryId == category['id'].toString(),
                            onSelected: (_) {
                              setState(() {
                                _categoryId = category['id'].toString();
                                _moreItems.clear();
                                _hasMore = true;
                                _items = _load();
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _refresh(),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cerca',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Cerca',
                  onPressed: _refresh,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
          ),
          Expanded(
            child: !hasBackend
                ? const _EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Backend non configurato',
                    message:
                        'Collega Supabase per consultare i contenuti pubblicati.',
                  )
                : FutureBuilder<List<Map<String, dynamic>>>(
                    future: _items,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _EmptyState(
                          icon: Icons.error_outline,
                          title: 'Caricamento non riuscito',
                          message: snapshot.error.toString(),
                          action: TextButton(
                            onPressed: _refresh,
                            child: const Text('Riprova'),
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final rows = [...snapshot.data!, ..._moreItems];
                      if (snapshot.data!.isEmpty) {
                        return const _EmptyState(
                          icon: Icons.search_off,
                          title: 'Nessun risultato',
                          message:
                              'Prova a cambiare la ricerca oppure torna più tardi.',
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          itemCount: rows.length + 1,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            if (index >= rows.length) {
                              if (!_hasMore) return const SizedBox(height: 1);
                              return Center(
                                child: TextButton(
                                  onPressed: _loadingMore
                                      ? null
                                      : () => _loadMore(snapshot.data!.length),
                                  child: Text(
                                    _loadingMore
                                        ? 'Caricamento…'
                                        : 'Carica altri risultati',
                                  ),
                                ),
                              );
                            }
                            return _ContentTile(
                              kind: widget.kind,
                              row: rows[index],
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ContentTile extends StatelessWidget {
  const _ContentTile({required this.kind, required this.row});

  final ListKind kind;
  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isEvent = kind == ListKind.events;
    final title = (row[isEvent ? 'title' : 'name'] ?? row['title'] ?? '')
        .toString();
    final subtitle =
        (row['short_description'] ??
                row['summary'] ??
                row['description'] ??
                row['address'] ??
                row['category'] ??
                '')
            .toString();
    final id = row['id'].toString();
    final eventDate = isEvent
        ? DateTime.tryParse(row['starts_at']?.toString() ?? '')?.toLocal()
        : null;
    final imagePath = switch (kind) {
      ListKind.businesses => row['logo_path'],
      ListKind.events || ListKind.places => row['cover_path'],
      ListKind.services => row['image_path'],
    }?.toString();
    final imageBucket = switch (kind) {
      ListKind.businesses => 'business-media',
      ListKind.events => 'event-media',
      ListKind.places => 'place-media',
      ListKind.services => 'service-media',
    };
    final imageUrl = imagePath == null || supabaseOrNull == null
        ? null
        : supabaseOrNull!.storage.from(imageBucket).getPublicUrl(imagePath);
    final badgeColor = switch (kind) {
      ListKind.businesses || ListKind.events => colors.primary,
      ListKind.places => AppPalette.success,
      ListKind.services => AppPalette.accent,
    };
    final badgeCategory = switch (kind) {
      ListKind.businesses => BadgeCategory.activities,
      ListKind.places => BadgeCategory.discover,
      ListKind.services => BadgeCategory.services,
      ListKind.events => null,
    };
    final fallbackIcon = switch (kind) {
      ListKind.businesses => Icons.storefront_outlined,
      ListKind.events => Icons.event_outlined,
      ListKind.places => Icons.place_outlined,
      ListKind.services => Icons.support_agent_outlined,
    };
    return AppPanel(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: eventDate == null
            ? imageUrl != null
                  ? CircleAvatar(
                      backgroundColor: badgeColor.withValues(alpha: .12),
                      backgroundImage: CachedNetworkImageProvider(imageUrl),
                    )
                  : badgeCategory != null
                  ? SectionBadgeIcon(
                      category: badgeCategory,
                      fallbackIcon: fallbackIcon,
                      size: 40,
                    )
                  : CircleAvatar(
                      backgroundColor: badgeColor.withValues(alpha: .12),
                      child: Icon(fallbackIcon, color: badgeColor),
                    )
            : _EventDateBadge(date: eventDate),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: subtitle.isEmpty
            ? null
            : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/detail/${kind.name}/$id'),
      ),
    );
  }
}

class _EventDateBadge extends StatelessWidget {
  const _EventDateBadge({required this.date});

  final DateTime date;

  static const _months = [
    'gen',
    'feb',
    'mar',
    'apr',
    'mag',
    'giu',
    'lug',
    'ago',
    'set',
    'ott',
    'nov',
    'dic',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 52,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            date.day.toString().padLeft(2, '0'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: colors.primary,
              fontSize: 24,
            ),
          ),
          Text(
            _months[date.month - 1],
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 38, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            ?action,
          ],
        ),
      ),
    );
  }
}

class _ServicesScreen extends StatelessWidget {
  const _ServicesScreen();

  @override
  Widget build(BuildContext context) {
    final repository = contentRepository;
    return Scaffold(
      appBar: AppBar(title: const Text('Servizi utili')),
      body: repository == null
          ? const Center(child: Text('Backend non configurato.'))
          : FutureBuilder<List<Map<String, dynamic>>>(
              future: repository.listServices(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Errore: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('Nessun servizio pubblicato.'),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: snapshot.data!
                      .map(
                        (row) => AppPanel(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(row['title'].toString()),
                            subtitle: Text(
                              '${row['category'] ?? ''}${row['description'] == null ? '' : '\n${row['description']}'}',
                            ),
                            isThreeLine: row['description'] != null,
                            leading: const SectionBadgeIcon(
                              category: BadgeCategory.services,
                              fallbackIcon: Icons.local_hospital_outlined,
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
