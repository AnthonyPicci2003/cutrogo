import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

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
                        PlacesMapTab(
                          future: _items,
                          additionalPlaces: _moreItems,
                          hasMore: _hasMore,
                          isLoadingMore: _loadingMore,
                          onLoadMore: _loadMore,
                          onRetry: _startRefresh,
                        ),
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

class PlacesMapTab extends StatefulWidget {
  const PlacesMapTab({
    super.key,
    required this.future,
    required this.additionalPlaces,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onLoadMore,
    required this.onRetry,
    this.tileProvider,
  });

  final Future<List<Map<String, dynamic>>> future;
  final List<Map<String, dynamic>> additionalPlaces;
  final bool hasMore;
  final bool isLoadingMore;
  final Future<void> Function(int loadedCount) onLoadMore;
  final VoidCallback onRetry;
  final TileProvider? tileProvider;

  @override
  State<PlacesMapTab> createState() => _PlacesMapTabState();
}

class _PlacesMapTabState extends State<PlacesMapTab> {
  static const _cutroCenter = LatLng(39.0340, 16.9850);
  final _mapController = MapController();
  final _tileResetController = StreamController<void>.broadcast();
  bool _tileLoadFailed = false;

  @override
  void didUpdateWidget(covariant PlacesMapTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.future != widget.future) _tileLoadFailed = false;
  }

  @override
  void dispose() {
    _tileResetController.close();
    super.dispose();
  }

  void _handleTileError(TileImage _, Object _, StackTrace? _) {
    if (!mounted || _tileLoadFailed) return;
    setState(() => _tileLoadFailed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Alcune tessere della mappa non sono state caricate. Controlla la connessione.',
          ),
          action: SnackBarAction(label: 'Riprova', onPressed: _retryTiles),
        ),
      );
    });
  }

  void _retryTiles() {
    if (!mounted) return;
    setState(() => _tileLoadFailed = false);
    _tileResetController.add(null);
  }

  void _changeZoom(double amount) {
    final camera = _mapController.camera;
    final zoom = (camera.zoom + amount).clamp(5.0, 19.0).toDouble();
    _mapController.move(camera.center, zoom);
  }

  void _fitLocations(List<LatLng> coordinates) {
    if (coordinates.isEmpty) {
      _mapController.move(_cutroCenter, 13);
      return;
    }

    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: coordinates,
        padding: const EdgeInsets.fromLTRB(36, 76, 36, 220),
        maxZoom: 15,
        minZoom: 8,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: widget.future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Mappa non disponibile',
            message: 'Controlla la connessione e riprova.',
            action: TextButton(
              onPressed: widget.onRetry,
              child: const Text('Riprova'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        final places = [...snapshot.data!, ...widget.additionalPlaces];
        final locations = places.where(_hasValidCoordinates).toList();
        final coordinates = locations.map(_coordinatesFor).toList();
        final placeIds = places
            .map((place) => place['id'].toString())
            .join(',');
        final hasMore = widget.hasMore && places.length >= 50;

        return Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: 'Mappa interattiva dei luoghi di Cutro',
              child: FlutterMap(
                key: ValueKey(placeIds),
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _cutroCenter,
                  initialZoom: 13,
                  initialCameraFit: coordinates.isEmpty
                      ? null
                      : CameraFit.coordinates(
                          coordinates: coordinates,
                          padding: const EdgeInsets.fromLTRB(36, 76, 36, 220),
                          maxZoom: 15,
                          minZoom: 8,
                        ),
                  minZoom: 5,
                  maxZoom: 19,
                  backgroundColor: colors.surface,
                  backgroundGridOptions: null,
                  keepAlive: true,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'it.cutrogo.cutrogo_mobile',
                    tileProvider: widget.tileProvider,
                    maxNativeZoom: 19,
                    keepBuffer: 1,
                    reset: _tileResetController.stream,
                    errorTileCallback: _handleTileError,
                    evictErrorTileStrategy: EvictErrorTileStrategy.notVisible,
                  ),
                  MarkerLayer(
                    markers: [
                      for (final place in locations)
                        Marker(
                          point: _coordinatesFor(place),
                          width: 48,
                          height: 48,
                          child: Semantics(
                            button: true,
                            label:
                                'Apri ${place['name']?.toString() ?? 'luogo'}',
                            child: Tooltip(
                              message:
                                  place['name']?.toString() ?? 'Apri luogo',
                              child: Material(
                                color: colors.primary,
                                shape: const CircleBorder(),
                                elevation: 3,
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => context.push(
                                    '/detail/places/${place['id']}',
                                  ),
                                  child: Icon(
                                    Icons.place_rounded,
                                    color: colors.onPrimary,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SimpleAttributionLayer.singleLink(
                    text: '© OpenStreetMap contributors',
                    onTap: () => launchUrl(
                      Uri.parse('https://www.openstreetmap.org/copyright'),
                    ),
                    alignment: Alignment.topRight,
                    backgroundColor: colors.surface.withValues(alpha: .92),
                    foregroundColor: colors.onSurface,
                  ),
                ],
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${places.length} ${places.length == 1 ? 'luogo' : 'luoghi'} caricati',
                      style: AppTextStyles.labelLarge,
                    ),
                    Text(
                      '${locations.length} sulla mappa',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 58,
              right: AppSpacing.md,
              child: AppPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Ingrandisci mappa',
                      onPressed: () => _changeZoom(1),
                      icon: const Icon(Icons.add_rounded),
                    ),
                    IconButton(
                      tooltip: 'Riduci mappa',
                      onPressed: () => _changeZoom(-1),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    IconButton(
                      tooltip: 'Mostra tutti i luoghi',
                      onPressed: () => _fitLocations(coordinates),
                      icon: const Icon(Icons.center_focus_strong_rounded),
                    ),
                  ],
                ),
              ),
            ),
            if (locations.isEmpty)
              Positioned(
                top: 76,
                left: AppSpacing.md,
                right: AppSpacing.md,
                child: IgnorePointer(
                  child: AppPanel(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      'Nessun luogo ha coordinate da mostrare. Puoi comunque aprire le schede dall’elenco.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                ),
              ),
            DraggableScrollableSheet(
              initialChildSize: .28,
              minChildSize: .14,
              maxChildSize: .72,
              snap: true,
              snapSizes: const [.14, .42, .72],
              builder: (context, scrollController) => Material(
                color: colors.surface,
                elevation: 12,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: CustomScrollView(
                  controller: scrollController,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 38,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: colors.outline,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Luoghi sulla mappa',
                                        style: AppTextStyles.headlineSmall,
                                      ),
                                      Text(
                                        '${locations.length} geolocalizzati · ${places.length} caricati${hasMore ? ' · altri disponibili' : ''}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Mostra tutti i luoghi',
                                  onPressed: () => _fitLocations(coordinates),
                                  icon: const Icon(
                                    Icons.center_focus_strong_rounded,
                                  ),
                                ),
                              ],
                            ),
                            if (hasMore) ...[
                              const SizedBox(height: AppSpacing.sm),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: widget.isLoadingMore
                                      ? null
                                      : () => widget.onLoadMore(
                                          snapshot.data!.length,
                                        ),
                                  icon: widget.isLoadingMore
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.expand_more_rounded),
                                  label: Text(
                                    widget.isLoadingMore
                                        ? 'Caricamento…'
                                        : 'Carica altri luoghi',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        if (places.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Center(
                              child: Text(
                                'Nessun luogo pubblicato.',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          );
                        }

                        final place = places[index];
                        return Column(
                          children: [
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                              ),
                              leading: Icon(
                                _hasValidCoordinates(place)
                                    ? Icons.place_rounded
                                    : Icons.location_off_outlined,
                                color: colors.primary,
                              ),
                              title: Text(
                                place['name']?.toString() ?? '',
                                style: AppTextStyles.labelLarge,
                              ),
                              subtitle: place['address'] == null
                                  ? null
                                  : Text(place['address'].toString()),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () =>
                                  context.push('/detail/places/${place['id']}'),
                            ),
                            Divider(
                              height: 1,
                              indent: 64,
                              color: colors.outlineVariant,
                            ),
                          ],
                        );
                      }, childCount: places.isEmpty ? 1 : places.length),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

bool _hasValidCoordinates(Map<String, dynamic> place) {
  final latitude = place['latitude'];
  final longitude = place['longitude'];
  return latitude is num &&
      longitude is num &&
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;
}

LatLng _coordinatesFor(Map<String, dynamic> place) => LatLng(
  (place['latitude'] as num).toDouble(),
  (place['longitude'] as num).toDouble(),
);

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
