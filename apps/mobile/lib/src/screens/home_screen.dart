import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/content_repository.dart';
import '../theme/app_theme.dart';
import '../../main.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  late Future<List<Map<String, dynamic>>> _events;
  late Future<List<Map<String, dynamic>>> _businesses;
  late Future<List<Map<String, dynamic>>> _places;
  late Future<List<Map<String, dynamic>>> _services;

  @override
  void initState() {
    super.initState();
    _loadSections();
  }

  void _loadSections() {
    final repository = contentRepository;
    _events = repository?.listEvents() ?? Future.value([]);
    _businesses = repository?.listBusinesses() ?? Future.value([]);
    _places = repository?.listPlaces() ?? Future.value([]);
    _services = repository?.listServices() ?? Future.value([]);
  }

  Future<void> _refresh() async {
    setState(_loadSections);
    await Future.wait([_events, _businesses, _places, _services]);
  }

  void _searchContent() {
    final query = _search.text.trim();
    context.go(
      Uri(
        path: '/discover',
        queryParameters: {if (query.isNotEmpty) 'q': query},
      ).toString(),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: [
            Image.asset(
              'assets/cutrogo-icon-192.png',
              width: 32,
              height: 32,
              errorBuilder: (_, _, _) => Icon(
                Icons.location_city_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 32,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Text('CutroGo'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Apri la ricerca',
            onPressed: _searchContent,
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.sm,
            bottom: AppSpacing.xxl,
          ),
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchContent(),
              decoration: InputDecoration(
                hintText: 'Cerca attività, luoghi...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Cerca',
                  onPressed: _searchContent,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            _HomeSection(
              title: 'Prossimi eventi',
              onSeeAll: () => context.go('/events'),
              future: _events,
              emptyMessage: 'Al momento non ci sono eventi in programma.',
              builder: (context, rows) => SizedBox(
                height: 260,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: rows.take(8).length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.md),
                  itemBuilder: (context, index) => _EventCard(
                    item: rows[index],
                    onTap: () =>
                        context.push('/detail/events/${rows[index]['id']}'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            _HomeSection(
              title: 'Attività in evidenza',
              onSeeAll: () => context.go('/businesses'),
              future: _businesses,
              emptyMessage: 'Le attività pubblicate appariranno qui.',
              builder: (context, rows) => Column(
                children: [
                  for (final item in rows.take(4))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _ContentCard(
                        kind: 'businesses',
                        item: item,
                        title: _text(item, 'name'),
                        subtitle: _text(item, 'address'),
                        imagePath: item['logo_path']?.toString(),
                        bucket: 'business-media',
                        icon: Icons.storefront_outlined,
                        onTap: () =>
                            context.push('/detail/businesses/${item['id']}'),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            _HomeSection(
              title: 'Scopri Cutro',
              onSeeAll: () => context.go('/discover'),
              future: _places,
              emptyMessage: 'I luoghi da visitare appariranno qui.',
              builder: (context, rows) => GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rows.take(4).length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSpacing.md,
                  mainAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) {
                  final item = rows[index];
                  return _PlaceCard(
                    item: item,
                    onTap: () => context.push('/detail/places/${item['id']}'),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            _HomeSection(
              title: 'Servizi utili',
              onSeeAll: () => context.go('/services'),
              future: _services,
              emptyMessage: 'I servizi utili appariranno qui.',
              builder: (context, rows) => Column(
                children: [
                  for (final item in rows.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _ContentCard(
                        kind: 'services',
                        item: item,
                        title: _text(item, 'title'),
                        subtitle: _text(item, 'category'),
                        imagePath: item['image_path']?.toString(),
                        bucket: 'service-media',
                        icon: Icons.support_agent_outlined,
                        onTap: () =>
                            context.push('/detail/services/${item['id']}'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSection extends StatelessWidget {
  const _HomeSection({
    required this.title,
    required this.future,
    required this.emptyMessage,
    required this.builder,
    this.onSeeAll,
  });

  final String title;
  final Future<List<Map<String, dynamic>>> future;
  final String emptyMessage;
  final Widget Function(BuildContext, List<Map<String, dynamic>>) builder;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppTextStyles.headlineSmall)),
            if (onSeeAll != null)
              TextButton(onPressed: onSeeAll, child: const Text('Vedi tutti')),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _SectionState(
                icon: Icons.error_outline_rounded,
                message: 'Contenuti non disponibili. Trascina per riprovare.',
              );
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: Center(child: CircularProgressIndicator.adaptive()),
              );
            }
            if (snapshot.data!.isEmpty) {
              return _SectionState(
                icon: Icons.inbox_outlined,
                message: emptyMessage,
              );
            }
            return builder(context, snapshot.data!);
          },
        ),
      ],
    );
  }
}

class _SectionState extends StatelessWidget {
  const _SectionState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(item['starts_at']?.toString() ?? '');
    return SizedBox(
      width: 200,
      child: AppPanel(
        borderRadius: AppSpacing.radiusMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ContentImage(
                path: item['cover_path']?.toString(),
                bucket: 'event-media',
                icon: Icons.event_outlined,
                height: 120,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.radiusMd),
                ),
              ),
              Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _text(item, 'title'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (date != null)
                      _IconLabel(
                        icon: Icons.calendar_today_outlined,
                        text: DateFormat(
                          'EEE d MMM, HH:mm',
                          'it',
                        ).format(date.toLocal()),
                      ),
                    if (_text(item, 'venue_name').isNotEmpty)
                      _IconLabel(
                        icon: Icons.place_outlined,
                        text: _text(item, 'venue_name'),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final path = item['cover_path']?.toString();
    final url = _imageUrl(path, 'place-media');
    final colors = Theme.of(context).colorScheme;
    return AppPanel(
      borderRadius: AppSpacing.radiusMd,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (url != null)
                CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => ColoredBox(color: colors.surface),
                  errorWidget: (_, _, _) => ColoredBox(
                    color: colors.primaryContainer,
                    child: Icon(Icons.place_outlined, color: colors.primary),
                  ),
                )
              else
                ColoredBox(
                  color: colors.primaryContainer,
                  child: Icon(
                    Icons.place_outlined,
                    color: colors.primary,
                    size: 36,
                  ),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87],
                  ),
                ),
              ),
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.md,
                child: Text(
                  _text(item, 'name'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({
    required this.kind,
    required this.item,
    required this.title,
    required this.subtitle,
    required this.imagePath,
    required this.bucket,
    required this.icon,
    required this.onTap,
  });

  final String kind;
  final Map<String, dynamic> item;
  final String title;
  final String subtitle;
  final String? imagePath;
  final String bucket;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = kind == 'events'
        ? DateTime.tryParse(item['starts_at']?.toString() ?? '')
        : null;
    return AppPanel(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              if (date == null)
                _ContentImage(
                  path: imagePath,
                  bucket: bucket,
                  icon: icon,
                  width: 64,
                  height: 64,
                  borderRadius: BorderRadius.circular(10),
                )
              else
                _DateBadge(date: date),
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
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.chevron_right_rounded,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContentImage extends StatelessWidget {
  const _ContentImage({
    required this.path,
    required this.bucket,
    required this.icon,
    this.width,
    this.height,
    required this.borderRadius,
  });

  final String? path;
  final String bucket;
  final IconData icon;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final url = _imageUrl(path, bucket);
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: url == null
            ? ColoredBox(
                color: colors.primaryContainer,
                child: Center(child: Icon(icon, color: colors.primary)),
              )
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                placeholder: (_, _) => ColoredBox(color: colors.surface),
                errorWidget: (_, _, _) => ColoredBox(
                  color: colors.primaryContainer,
                  child: Center(child: Icon(icon, color: colors.primary)),
                ),
              ),
      ),
    );
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            DateFormat('d', 'it').format(date.toLocal()),
            style: AppTextStyles.headlineMedium.copyWith(color: colors.primary),
          ),
          Text(
            DateFormat('MMM', 'it').format(date.toLocal()),
            style: AppTextStyles.labelSmall.copyWith(color: colors.primary),
          ),
        ],
      ),
    );
  }
}

class _IconLabel extends StatelessWidget {
  const _IconLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _text(Map<String, dynamic> item, String key) =>
    item[key]?.toString() ?? '';

String? _imageUrl(String? path, String bucket) {
  if (path == null || path.isEmpty || supabaseOrNull == null) return null;
  return supabaseOrNull!.storage.from(bucket).getPublicUrl(path);
}
