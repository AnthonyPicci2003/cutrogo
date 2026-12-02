import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/content_repository.dart';

const _redOrange = Color(0xFFEA580C);
const _teal = Color(0xFF0D9488);
const _yellow = Color(0xFFEAB308);
const _ink = Color(0xFF111827);
const _body = Color(0xFF374151);
const _muted = Color(0xFF6B7280);

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const _MapHome();
}

class _MapHome extends StatefulWidget {
  const _MapHome();

  @override
  State<_MapHome> createState() => _MapHomeState();
}

class _MapHomeState extends State<_MapHome> {
  final _searchController = TextEditingController();
  String _selectedFilter = 'Tutti';
  Future<List<Map<String, dynamic>>>? _placesFuture;

  static const _filters = ['Tutti', 'Luoghi', 'Attività', 'Eventi', 'Servizi'];

  @override
  void initState() {
    super.initState();
    _placesFuture = contentRepository?.listPlaces();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    final query = _searchController.text.trim();
    context.go(
      Uri(
        path: '/discover',
        queryParameters: {if (query.isNotEmpty) 'q': query},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            const Positioned.fill(child: _LocalMap()),
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: _MapHeader(
                controller: _searchController,
                onSubmitted: (_) => _search(),
              ),
            ),
            Positioned(
              top: 80,
              left: 0,
              right: 0,
              child: _FilterBar(
                filters: _filters,
                selected: _selectedFilter,
                onSelected: (filter) =>
                    setState(() => _selectedFilter = filter),
              ),
            ),
            const Positioned(
              right: 16,
              top: 142,
              child: Column(
                children: [
                  _MapControl(icon: Icons.my_location_outlined),
                  SizedBox(height: 8),
                  _MapControl(icon: Icons.add),
                  _MapControl(icon: Icons.remove),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _PlacesSheet(future: _placesFuture),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapHeader extends StatelessWidget {
  const _MapHeader({required this.controller, required this.onSubmitted});

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onSubmitted: onSubmitted,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cerca un luogo o un’attività',
              prefixIcon: const Icon(Icons.search, color: _redOrange),
              suffixIcon: IconButton(
                tooltip: 'Cerca',
                onPressed: () => onSubmitted(controller.text),
                icon: const Icon(Icons.arrow_forward, color: _redOrange),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _muted),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _muted),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _HeaderButton(onTap: () => context.go('/profile')),
      ],
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: _muted),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: const SizedBox(
        width: 52,
        height: 52,
        child: Icon(Icons.person_outline, color: _redOrange),
      ),
    ),
  );
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  final List<String> filters;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 42,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      scrollDirection: Axis.horizontal,
      itemCount: filters.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, index) {
        final filter = filters[index];
        final active = selected == filter;
        return ChoiceChip(
          label: Text(filter),
          selected: active,
          onSelected: (_) => onSelected(filter),
          selectedColor: _redOrange,
          backgroundColor: Colors.white,
          side: BorderSide(color: active ? _redOrange : _muted),
          labelStyle: TextStyle(
            color: active ? Colors.white : _body,
            fontWeight: FontWeight.w600,
          ),
          showCheckmark: false,
        );
      },
    ),
  );
}

class _MapControl extends StatelessWidget {
  const _MapControl({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: InkWell(
      onTap: () {},
      child: SizedBox(width: 42, height: 42, child: Icon(icon, color: _body)),
    ),
  );
}

class _LocalMap extends StatelessWidget {
  const _LocalMap();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _MapPainter(), child: const SizedBox.expand());
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(Colors.white, BlendMode.srcOver);
    final minor = Paint()
      ..color = _muted.withValues(alpha: .18)
      ..strokeWidth = 2;
    final major = Paint()
      ..color = _teal.withValues(alpha: .25)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    for (var x = -size.height; x < size.width + size.height; x += 74) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        minor,
      );
    }
    for (var y = 110.0; y < size.height; y += 92) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 34), minor);
    }
    canvas.drawLine(
      Offset(0, size.height * .56),
      Offset(size.width, size.height * .38),
      major,
    );
    canvas.drawLine(
      Offset(size.width * .18, size.height),
      Offset(size.width * .7, 0),
      major,
    );
    final markers = [
      Offset(size.width * .24, size.height * .35),
      Offset(size.width * .52, size.height * .28),
      Offset(size.width * .72, size.height * .48),
      Offset(size.width * .38, size.height * .62),
    ];
    final marker = Paint()..color = _redOrange;
    for (final point in markers) {
      canvas.drawCircle(point, 11, marker);
      canvas.drawCircle(point, 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PlacesSheet extends StatelessWidget {
  const _PlacesSheet({required this.future});

  final Future<List<Map<String, dynamic>>>? future;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: _muted)),
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: Container(width: 38, height: 4, color: _muted)),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Vicino a te',
                style: TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/discover'),
              child: const Text('Vedi tutti'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (future == null)
          const _PlaceCard(item: _fallbackPlace)
        else
          FutureBuilder<List<Map<String, dynamic>>>(
            future: future,
            builder: (context, snapshot) {
              final items = snapshot.data?.take(2).toList() ?? const [];
              if (items.isEmpty) return const _PlaceCard(item: _fallbackPlace);
              return Column(
                children: [for (final item in items) _PlaceCard(item: item)],
              );
            },
          ),
      ],
    ),
  );
}

const _fallbackPlace = <String, dynamic>{
  'name': 'Centro storico di Cutro',
  'address': 'Via Roma, Cutro',
};

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final name = item['name']?.toString() ?? 'Luogo da scoprire';
    final address = item['address']?.toString() ?? 'Cutro';
    final id = item['id']?.toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _muted),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _redOrange.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.place_outlined, color: _redOrange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                const Row(
                  children: [
                    Icon(Icons.star, size: 15, color: _yellow),
                    SizedBox(width: 3),
                    Text(
                      '4,8',
                      style: TextStyle(
                        color: _body,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '$address  ·  650 m',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: id == null
                ? () => context.go('/discover')
                : () => context.push('/detail/places/$id'),
            style: FilledButton.styleFrom(
              backgroundColor: _redOrange,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: const Text('Apri'),
          ),
        ],
      ),
    );
  }
}
