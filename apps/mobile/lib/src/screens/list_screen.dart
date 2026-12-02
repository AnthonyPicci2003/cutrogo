import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/content_repository.dart';
import '../theme/app_theme.dart';
import '../../main.dart';

enum ListKind { businesses, events, places, services }

class ListScreen extends StatefulWidget {
  const ListScreen.businesses({super.key, this.initialSearch})
    : kind = ListKind.businesses;
  const ListScreen.events({super.key, this.initialSearch})
    : kind = ListKind.events;
  const ListScreen.discover({super.key, this.initialSearch})
    : kind = ListKind.places;
  const ListScreen.services({super.key, this.initialSearch})
    : kind = ListKind.services;

  final ListKind kind;
  final String? initialSearch;

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  final _search = TextEditingController();
  Timer? _searchDebounce;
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
    _search.text = widget.initialSearch ?? '';
    _items = _load();
    _categories = _loadCategories();
  }

  Future<List<Map<String, dynamic>>> _loadCategories() async {
    final client = supabaseOrNull;
    if (client == null ||
        (widget.kind != ListKind.businesses &&
            widget.kind != ListKind.events)) {
      return [];
    }
    final table = widget.kind == ListKind.events
        ? 'event_categories'
        : 'business_categories';
    return await client
        .from(table)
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
      ListKind.events => repository.listEvents(
        search: _search.text,
        categoryId: _categoryId,
      ),
      ListKind.places => repository.listPlaces(search: _search.text),
      ListKind.services => repository.listServices(search: _search.text),
    };
  }

  Future<void> _refresh() async {
    _startRefresh();
    await _items;
  }

  void _startRefresh() {
    final next = _load();
    setState(() {
      _moreItems.clear();
      _hasMore = true;
      _loadingMore = false;
      _items = next;
    });
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _startRefresh();
    });
  }

  void _searchNow() {
    _searchDebounce?.cancel();
    _startRefresh();
  }

  Future<void> _loadMore(int loadedCount) async {
    if (_loadingMore || !_hasMore || (_searchDebounce?.isActive ?? false)) {
      return;
    }
    final searchQuery = _search.text.trim();
    final categoryId = _categoryId;
    setState(() => _loadingMore = true);
    try {
      final repository = contentRepository;
      if (repository == null) return;
      final offset = loadedCount + _moreItems.length;
      final page = switch (widget.kind) {
        ListKind.businesses => await repository.listBusinesses(
          search: searchQuery,
          categoryId: categoryId,
          offset: offset,
        ),
        ListKind.events => await repository.listEvents(
          search: searchQuery,
          categoryId: categoryId,
          offset: offset,
        ),
        ListKind.places => await repository.listPlaces(
          search: searchQuery,
          offset: offset,
        ),
        ListKind.services => await repository.listServices(
          search: searchQuery,
          offset: offset,
        ),
      };
      if (mounted) {
        setState(() {
          if (searchQuery == _search.text.trim() && categoryId == _categoryId) {
            _moreItems.addAll(page);
            _hasMore = page.length == 50;
          }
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

  void _selectCategory(String? categoryId) {
    _searchDebounce?.cancel();
    setState(() {
      _categoryId = categoryId;
      _moreItems.clear();
      _hasMore = true;
      _loadingMore = false;
      _items = _load();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasBackend = contentRepository != null;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_title),
          bottom: widget.kind == ListKind.places
              ? const TabBar(
                  tabs: [
                    Tab(text: 'Luoghi'),
                    Tab(text: 'Mappa'),
                  ],
                )
              : null,
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: TextField(
                controller: _search,
                onChanged: _onSearchChanged,
                onSubmitted: (_) => _searchNow(),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: switch (widget.kind) {
                    ListKind.businesses => 'Cerca attività...',
                    ListKind.events => 'Cerca eventi...',
                    ListKind.places => 'Cerca luoghi...',
                    ListKind.services => 'Cerca servizi...',
                  },
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: 'Cerca',
                    onPressed: _searchNow,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ),
              ),
            ),
            if (widget.kind == ListKind.places)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/services'),
                  icon: const Icon(Icons.health_and_safety_outlined),
                  label: const Text('Consulta i servizi utili'),
                ),
              ),
            if ((widget.kind == ListKind.businesses ||
                    widget.kind == ListKind.events) &&
                hasBackend)
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _categories,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: const Text('Categorie non disponibili. Riprova.'),
                    );
                  }
                  return SizedBox(
                    height: 48,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: const Text('Tutte'),
                          selected: _categoryId == null,
                          onSelected: (_) => _selectCategory(null),
                        ),
                        ...?snapshot.data?.map(
                          (category) => Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              label: Text(category['name'].toString()),
                              selected:
                                  _categoryId == category['id'].toString(),
                              onSelected: (_) =>
                                  _selectCategory(category['id'].toString()),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            Expanded(
              child: widget.kind == ListKind.places
                  ? TabBarView(
                      children: [
                        _buildContentList(hasBackend),
                        _PlacesMapTab(future: _items, onRetry: _startRefresh),
                      ],
                    )
                  : _buildContentList(hasBackend),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentList(bool hasBackend) {
    if (!hasBackend) {
      return const _EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Backend non configurato',
        message: 'Collega Supabase per consultare i contenuti pubblicati.',
      );
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _EmptyState(
            icon: Icons.error_outline,
            title: 'Caricamento non riuscito',
            message: 'Controlla la connessione e riprova.',
            action: TextButton(
              onPressed: _startRefresh,
              child: const Text('Riprova'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        final rows = [...snapshot.data!, ..._moreItems];
        if (snapshot.data!.isEmpty) {
          return const _EmptyState(
            icon: Icons.search_off,
            title: 'Nessun risultato',
            message: 'Prova a cambiare la ricerca oppure torna più tardi.',
          );
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            itemCount: rows.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              if (index >= rows.length) {
                if (!_hasMore) return const SizedBox(height: 1);
                return Center(
                  child: TextButton(
                    onPressed: _loadingMore
                        ? null
                        : () => _loadMore(snapshot.data!.length),
                    child: Text(
                      _loadingMore ? 'Caricamento…' : 'Carica altri risultati',
                    ),
                  ),
                );
              }
              return _ContentTile(kind: widget.kind, row: rows[index]);
            },
          ),
        );
      },
    );
  }
}

class _PlacesMapTab extends StatelessWidget {
  const _PlacesMapTab({required this.future, required this.onRetry});

  final Future<List<Map<String, dynamic>>> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Mappa non disponibile',
            message: 'Controlla la connessione e riprova.',
            action: TextButton(
              onPressed: onRetry,
              child: const Text('Riprova'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        final places = snapshot.data!;
        final locations = [
          for (final place in places)
            if (place['latitude'] is num && place['longitude'] is num) place,
        ];
        return Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _PlacesMapPainter(
                        background: colors.surface,
                        roads: colors.outlineVariant,
                        route: colors.primaryContainer,
                      ),
                    ),
                    Positioned(
                      top: AppSpacing.md,
                      left: AppSpacing.md,
                      child: AppPanel(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          'Mappa schematica',
                          style: AppTextStyles.labelLarge,
                        ),
                      ),
                    ),
                    for (var index = 0; index < locations.length; index++)
                      Positioned(
                        left: _mapPosition(
                          locations,
                          index,
                          constraints.maxWidth,
                          true,
                        ),
                        top: _mapPosition(
                          locations,
                          index,
                          constraints.maxHeight,
                          false,
                        ),
                        child: IconButton.filled(
                          tooltip: locations[index]['name'].toString(),
                          onPressed: () => context.push(
                            '/detail/places/${locations[index]['id']}',
                          ),
                          icon: const Icon(Icons.place_rounded),
                        ),
                      ),
                    if (locations.isEmpty)
                      Center(
                        child: AppPanel(
                          padding: AppSpacing.cardPadding,
                          child: Text(
                            'Per mostrare i luoghi sulla mappa servono coordinate nella scheda.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMedium,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Container(
              height: 210,
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outline)),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Luoghi sulla mappa',
                    style: AppTextStyles.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: places.isEmpty
                        ? Center(
                            child: Text(
                              'Nessun luogo pubblicato.',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: places.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              color: colors.outlineVariant,
                            ),
                            itemBuilder: (context, index) {
                              final place = places[index];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  Icons.place_outlined,
                                  color: colors.primary,
                                ),
                                title: Text(
                                  place['name']?.toString() ?? '',
                                  style: AppTextStyles.labelLarge,
                                ),
                                subtitle: place['address'] == null
                                    ? null
                                    : Text(place['address'].toString()),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                ),
                                onTap: () => context.push(
                                  '/detail/places/${place['id']}',
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

double _mapPosition(
  List<Map<String, dynamic>> places,
  int index,
  double extent,
  bool useLongitude,
) {
  final values = places
      .map(
        (place) =>
            (useLongitude ? place['longitude'] : place['latitude']) as num,
      )
      .map((value) => value.toDouble())
      .toList();
  final minimum = values.reduce((a, b) => a < b ? a : b);
  final maximum = values.reduce((a, b) => a > b ? a : b);
  final range = maximum - minimum;
  final value = values[index];
  final normalized = range == 0
      ? .5
      : useLongitude
      ? (value - minimum) / range
      : (maximum - value) / range;
  return AppSpacing.xxxl +
      normalized * (extent - AppSpacing.huge - AppSpacing.xxxl);
}

class _PlacesMapPainter extends CustomPainter {
  const _PlacesMapPainter({
    required this.background,
    required this.roads,
    required this.route,
  });

  final Color background;
  final Color roads;
  final Color route;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(background, BlendMode.src);
    final roadPaint = Paint()
      ..color = roads.withValues(alpha: .5)
      ..strokeWidth = 2;
    final routePaint = Paint()
      ..color = route
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    for (var x = -size.height; x < size.width + size.height; x += 72) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        roadPaint,
      );
    }
    for (var y = 52.0; y < size.height; y += 84) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 28), roadPaint);
    }
    canvas.drawLine(
      Offset(size.width * .1, size.height * .72),
      Offset(size.width * .84, size.height * .32),
      routePaint,
    );
  }

  @override
  bool shouldRepaint(_PlacesMapPainter oldDelegate) =>
      background != oldDelegate.background ||
      roads != oldDelegate.roads ||
      route != oldDelegate.route;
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
    final fallbackIcon = switch (kind) {
      ListKind.businesses => Icons.storefront_outlined,
      ListKind.events => Icons.event_outlined,
      ListKind.places => Icons.place_outlined,
      ListKind.services => Icons.support_agent_outlined,
    };
    final address = (row['address'] ?? row['venue_name'] ?? '').toString();
    return AppPanel(
      child: Semantics(
        button: true,
        label: 'Apri $title',
        child: InkWell(
          onTap: () => context.push('/detail/${kind.name}/$id'),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                if (eventDate != null)
                  _EventDateBadge(date: eventDate)
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 80,
                      height: 80,
                      child: imageUrl == null
                          ? ColoredBox(
                              color: colors.primaryContainer,
                              child: Icon(
                                fallbackIcon,
                                color: colors.primary,
                                size: 32,
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, _) =>
                                  ColoredBox(color: colors.surface),
                              errorWidget: (_, _, _) => ColoredBox(
                                color: colors.primaryContainer,
                                child: Icon(
                                  fallbackIcon,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                    ),
                  ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headlineSmall,
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (address.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(
                              Icons.place_outlined,
                              size: 16,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(Icons.chevron_right_rounded, color: colors.primary),
              ],
            ),
          ),
        ),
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
            style: AppTextStyles.headlineMedium.copyWith(color: colors.primary),
          ),
          Text(
            _months[date.month - 1],
            style: AppTextStyles.labelSmall.copyWith(color: colors.primary),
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
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: AppTextStyles.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
