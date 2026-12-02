import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/content_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/badge_uploader.dart';
import '../widgets/section_badge_icon.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = contentRepository;
    final themeController = AppThemeController.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leadingWidth: 58,
        leading: const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 4, 8),
          child: _BrandMark(),
        ),
        title: const Text('CutroGo'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Attiva tema chiaro' : 'Attiva tema scuro',
            onPressed: () => themeController.onChanged(!isDark),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Profilo',
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _HomeContent(repository: repository),
    );
  }
}

class _HomeContent extends StatefulWidget {
  const _HomeContent({required this.repository});

  final ContentRepository? repository;

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  Future<List<Map<String, dynamic>>>? _eventsFuture;
  Future<List<Map<String, dynamic>>>? _businessesFuture;
  Future<List<Map<String, dynamic>>>? _placesFuture;
  Future<List<Map<String, dynamic>>>? _servicesFuture;

  @override
  void initState() {
    super.initState();
    _loadFutures();
  }

  void _loadFutures() {
    final repository = widget.repository;
    if (repository == null) return;
    _eventsFuture = repository.listEvents();
    _businessesFuture = repository.listBusinesses();
    _placesFuture = repository.listPlaces();
    _servicesFuture = repository.listServices();
  }

  Future<void> _refresh() async {
    setState(_loadFutures);
    final futures = [
      _eventsFuture,
      _businessesFuture,
      _placesFuture,
      _servicesFuture,
    ].whereType<Future<List<Map<String, dynamic>>>>();
    try {
      await Future.wait(futures);
    } catch (_) {
      // Each section renders its own error state; refresh should still finish.
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = widget.repository;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          _HomeHero(colors: colors),
          const SizedBox(height: 20),
          const _ExploreGrid(),
          if (repository == null) ...[
            const SizedBox(height: 20),
            const _BackendNotice(),
          ],
          const SizedBox(height: 28),
          _SectionHeader(title: 'Prossimi eventi', route: '/events'),
          const SizedBox(height: 12),
          _HomePreview(
            future: _eventsFuture,
            kind: _PreviewKind.events,
            tint: isDark
                ? colors.surfaceContainerHigh
                : const Color(0xFFFFF8E8),
          ),
          const SizedBox(height: 28),
          _SectionHeader(title: 'Attività locali', route: '/businesses'),
          const SizedBox(height: 12),
          _HomePreview(
            future: _businessesFuture,
            kind: _PreviewKind.businesses,
          ),
          const SizedBox(height: 28),
          _SectionHeader(title: 'Luoghi da scoprire', route: '/discover'),
          const SizedBox(height: 12),
          _HomePreview(future: _placesFuture, kind: _PreviewKind.places),
          const SizedBox(height: 28),
          _SectionHeader(title: 'Servizi utili', route: '/services'),
          const SizedBox(height: 12),
          _HomePreview(future: _servicesFuture, kind: _PreviewKind.services),
        ],
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.colors});

  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppPanel(
      tint: colors.primary.withValues(alpha: .08),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Il territorio, più vicino.',
            style: textTheme.labelLarge?.copyWith(color: colors.primary),
          ),
          const SizedBox(height: 8),
          Text('Scopri Cutro', style: textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(
            'Eventi, attività, luoghi e servizi utili per vivere ogni giorno la comunità.',
            style: textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => context.go('/discover'),
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: const Text('Inizia a esplorare'),
          ),
        ],
      ),
    );
  }
}

class _ExploreGrid extends StatelessWidget {
  const _ExploreGrid();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Esplora', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 520 ? 4 : 2;
            return GridView.count(
              crossAxisCount: columns,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: columns == 4 ? 1.8 : 1.55,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: const [
                _ExploreTile(
                  icon: Icons.storefront_outlined,
                  label: 'Attività',
                  route: '/businesses',
                  category: BadgeCategory.activities,
                ),
                _ExploreTile(
                  icon: Icons.event_outlined,
                  label: 'Eventi',
                  route: '/events',
                ),
                _ExploreTile(
                  icon: Icons.place_outlined,
                  label: 'Luoghi',
                  route: '/discover',
                  category: BadgeCategory.discover,
                ),
                _ExploreTile(
                  icon: Icons.support_agent_outlined,
                  label: 'Servizi utili',
                  route: '/services',
                  category: BadgeCategory.services,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({
    required this.icon,
    required this.label,
    required this.route,
    this.category,
  });

  final IconData icon;
  final String label;
  final String route;
  final BadgeCategory? category;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Esplora $label',
      child: OutlinedButton(
        onPressed: () => context.go(route),
        style: OutlinedButton.styleFrom(
          backgroundColor: colors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          alignment: Alignment.centerLeft,
          side: BorderSide(color: colors.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          children: [
            category == null
                ? Icon(icon, size: 22, color: colors.primary)
                : SectionBadgeIcon(
                    category: category!,
                    fallbackIcon: icon,
                    size: 22,
                  ),
            const SizedBox(width: 8),
            Expanded(child: Text(label, maxLines: 2)),
          ],
        ),
      ),
    );
  }
}

class _BackendNotice extends StatelessWidget {
  const _BackendNotice();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.cloud_off_outlined, color: colors.secondary, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Anteprima: collega Supabase per caricare i contenuti.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.route});

  final String title;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        TextButton(
          onPressed: () => context.go(route),
          child: const Text('Vedi tutti'),
        ),
      ],
    );
  }
}

enum _PreviewKind { events, businesses, places, services }

class _HomePreview extends StatelessWidget {
  const _HomePreview({required this.future, required this.kind, this.tint});

  final Future<List<Map<String, dynamic>>>? future;
  final _PreviewKind kind;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    if (future == null) {
      return AppPanel(
        padding: const EdgeInsets.all(16),
        child: Text(
          'I contenuti pubblicati saranno visibili qui.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPanel(
            padding: const EdgeInsets.all(16),
            tint: tint,
            child: Row(
              children: [
                const Icon(Icons.cloud_off_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Impossibile caricare questa sezione. Riprova con il gesto di aggiornamento.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final items = snapshot.data!.take(3).toList();
        if (items.isEmpty) {
          return AppPanel(
            padding: const EdgeInsets.all(16),
            tint: tint,
            child: Text(
              'Nessun contenuto pubblicato al momento.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }
        return SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) => SizedBox(
              width: 292,
              child: _PreviewCard(item: items[index], kind: kind, tint: tint),
            ),
          ),
        );
      },
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.item, required this.kind, this.tint});

  final Map<String, dynamic> item;
  final _PreviewKind kind;
  final Color? tint;

  String get _routeKind => switch (kind) {
    _PreviewKind.events => 'events',
    _PreviewKind.businesses => 'businesses',
    _PreviewKind.places => 'places',
    _PreviewKind.services => 'services',
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isEvent = kind == _PreviewKind.events;
    final isService = kind == _PreviewKind.services;
    final name =
        (isEvent
                ? item['title']
                : isService
                ? item['title']
                : item['name'])
            ?.toString() ??
        '';
    final id = item['id']?.toString() ?? '';
    final subtitle =
        (isEvent
                ? item['summary']
                : isService
                ? item['category']
                : item['short_description'] ?? item['description'])
            ?.toString() ??
        item['address']?.toString() ??
        '';
    final startsAt = isEvent
        ? DateTime.tryParse(item['starts_at']?.toString() ?? '')?.toLocal()
        : null;

    return Semantics(
      button: true,
      label: 'Apri $name',
      child: AppPanel(
        margin: const EdgeInsets.only(bottom: 10),
        padding: EdgeInsets.zero,
        tint: tint,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 6,
          ),
          leading: startsAt == null
              ? CircleAvatar(
                  backgroundColor: colors.primary.withValues(alpha: .1),
                  child: Icon(
                    isService
                        ? Icons.support_agent_outlined
                        : kind == _PreviewKind.places
                        ? Icons.place_outlined
                        : kind == _PreviewKind.businesses
                        ? Icons.storefront_outlined
                        : Icons.event_outlined,
                    color: colors.primary,
                  ),
                )
              : _EventDate(date: startsAt),
          title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            [
              if (subtitle.isNotEmpty) subtitle,
              if (isEvent && item['venue_name'] != null)
                item['venue_name'].toString(),
              if (isService && item['phone'] != null) item['phone'].toString(),
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Icon(Icons.chevron_right, color: colors.primary),
          onTap: () => context.push('/detail/$_routeKind/$id'),
        ),
      ),
    );
  }
}

class _EventDate extends StatelessWidget {
  const _EventDate({required this.date});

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
    return Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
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
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: Image.asset(
        'assets/cutrogo-icon-192.png',
        width: 38,
        height: 38,
        fit: BoxFit.cover,
      ),
    );
  }
}
