import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/content_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/badge_uploader.dart';
import '../widgets/section_badge_icon.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = contentRepository;
    final colors = Theme.of(context).colorScheme;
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text(
            'Questo mese a',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: colors.primary),
          ),
          const SizedBox(height: 4),
          Text('Cutro', style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 8),
          Text(
            'Eventi, attività e luoghi da vivere ogni giorno.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 22),
          AppPanel(
            tint: isDark
                ? colors.surfaceContainerHigh
                : const Color(0xFFFFF8E8),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      color: colors.secondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Vita del territorio',
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(color: colors.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'C’è sempre un buon motivo per uscire.',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Scopri gli appuntamenti in programma e organizza la tua giornata.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => context.go('/events'),
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: const Text('Scopri gli eventi'),
                ),
              ],
            ),
          ),
          if (repository == null) ...[
            const SizedBox(height: 14),
            const _BackendNotice(),
          ],
          const SizedBox(height: 26),
          Text('Esplora', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _QuickLink(
                icon: Icons.storefront_outlined,
                label: 'Attività',
                route: '/businesses',
                category: BadgeCategory.activities,
              ),
              _QuickLink(
                icon: Icons.event_outlined,
                label: 'Eventi',
                route: '/events',
              ),
              _QuickLink(
                icon: Icons.place_outlined,
                label: 'Luoghi',
                route: '/discover',
                category: BadgeCategory.discover,
              ),
              _QuickLink(
                icon: Icons.support_agent_outlined,
                label: 'Servizi utili',
                route: '/services',
              ),
            ],
          ),
          const SizedBox(height: 28),
          _SectionHeader(title: 'Prossimi eventi', route: '/events'),
          const SizedBox(height: 12),
          _HomePreview(repository: repository, events: true),
          const SizedBox(height: 26),
          _SectionHeader(title: 'Attività locali', route: '/businesses'),
          const SizedBox(height: 12),
          _HomePreview(repository: repository),
        ],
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

class _QuickLink extends StatelessWidget {
  const _QuickLink({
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
    return ActionChip(
      avatar: category == null
          ? Icon(icon, size: 18, color: colors.primary)
          : SectionBadgeIcon(category: category!, fallbackIcon: icon, size: 20),
      label: Text(label),
      onPressed: () => context.go(route),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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

class _HomePreview extends StatelessWidget {
  const _HomePreview({required this.repository, this.events = false});

  final ContentRepository? repository;
  final bool events;

  @override
  Widget build(BuildContext context) {
    if (repository == null) {
      return AppPanel(
        padding: const EdgeInsets.all(16),
        child: Text(
          'I contenuti pubblicati saranno visibili qui.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: events ? repository!.listEvents() : repository!.listBusinesses(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPanel(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Impossibile caricare i contenuti.',
              style: Theme.of(context).textTheme.bodyMedium,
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
            child: Text(
              'Nessun contenuto pubblicato al momento.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }
        return Column(
          children: items
              .map((item) => _PreviewCard(item: item, events: events))
              .toList(),
        );
      },
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.item, required this.events});

  final Map<String, dynamic> item;
  final bool events;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = (events ? item['title'] : item['name'])?.toString() ?? '';
    final id = item['id']?.toString() ?? '';
    final subtitle =
        (events ? item['summary'] : item['short_description'])?.toString() ??
        item['address']?.toString() ??
        '';
    final startsAt = events
        ? DateTime.tryParse(item['starts_at']?.toString() ?? '')?.toLocal()
        : null;

    return AppPanel(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: startsAt == null
            ? CircleAvatar(
                backgroundColor: colors.primary.withValues(alpha: .1),
                child: Icon(
                  events ? Icons.event_outlined : Icons.storefront_outlined,
                  color: colors.primary,
                ),
              )
            : _EventDate(date: startsAt),
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [
            if (subtitle.isNotEmpty) subtitle,
            if (events && item['venue_name'] != null)
              item['venue_name'].toString(),
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(Icons.chevron_right, color: colors.primary),
        onTap: () =>
            context.push('/detail/${events ? 'events' : 'businesses'}/$id'),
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
