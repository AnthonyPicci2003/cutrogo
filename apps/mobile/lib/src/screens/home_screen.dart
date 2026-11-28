import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/content_repository.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = contentRepository;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'CutroGo',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Profilo',
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF075F59), Color(0xFF16A394)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'La tua città,\\npiù vicina.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Esplora attività, appuntamenti e luoghi di Cutro.',
                  style: TextStyle(color: Colors.white.withValues(alpha: .88)),
                ),
                const SizedBox(height: 20),
                FilledButton.tonalIcon(
                  onPressed: () => context.go('/businesses'),
                  icon: const Icon(Icons.search),
                  label: const Text('Esplora le attività'),
                ),
              ],
            ),
          ),
          if (repository == null)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: _BackendNotice(),
            ),
          const SizedBox(height: 22),
          const Text(
            'Esplora Cutro',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              _QuickLink(
                icon: Icons.storefront,
                label: 'Attività',
                route: '/businesses',
              ),
              SizedBox(width: 10),
              _QuickLink(icon: Icons.event, label: 'Eventi', route: '/events'),
              SizedBox(width: 10),
              _QuickLink(
                icon: Icons.explore,
                label: 'Luoghi',
                route: '/discover',
              ),
            ],
          ),
          const SizedBox(height: 26),
          const _SectionHeader(title: 'Prossimi eventi', route: '/events'),
          const SizedBox(height: 10),
          _HomePreview(repository: repository, events: true),
          const SizedBox(height: 22),
          const _SectionHeader(title: 'Attività locali', route: '/businesses'),
          const SizedBox(height: 10),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: Color(0xFF8A5A00)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Backend non configurato. La navigazione pubblica è disponibile; collega Supabase per caricare i contenuti.',
              style: TextStyle(color: Color(0xFF654300)),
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
  });

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(route),
        child: Container(
          height: 84,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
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
        Text(
          title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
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
      return const Text(
        'Configura Supabase per visualizzare i contenuti pubblicati.',
      );
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: events ? repository!.listEvents() : repository!.listBusinesses(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Impossibile caricare i contenuti.');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!.take(3).toList();
        if (items.isEmpty) {
          return const Text('Nessun contenuto pubblicato al momento.');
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
    final name = (events ? item['title'] : item['name'])?.toString() ?? '';
    final id = item['id']?.toString() ?? '';
    final subtitle =
        (events ? item['summary'] : item['short_description'])?.toString() ??
        item['address']?.toString() ??
        '';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE2F2EF),
          child: Icon(
            events ? Icons.event : Icons.storefront,
            color: const Color(0xFF087E75),
          ),
        ),
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            context.push('/detail/${events ? 'events' : 'businesses'}/$id'),
      ),
    );
  }
}
