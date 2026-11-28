import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../data/content_repository.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = contentRepository;
    final colors = Theme.of(context).colorScheme;
    final themeController = AppThemeController.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('CutroGo'),
        leadingWidth: 66,
        leading: const Padding(
          padding: EdgeInsets.fromLTRB(18, 10, 4, 10),
          child: _BrandMark(),
        ),
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                themeController.isDark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                size: 20,
                color: colors.primary,
              ),
              Semantics(
                label: 'Tema scuro',
                child: Switch.adaptive(
                  value: themeController.isDark,
                  onChanged: themeController.onChanged,
                ),
              ),
              IconButton(
                tooltip: 'Profilo',
                onPressed: () => context.go('/profile'),
                icon: const Icon(Icons.account_circle_outlined),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          GlassPanel(
            borderRadius: 24,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.wb_sunny_rounded,
                      color: colors.secondary,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'LA TUA CUTROFIANO, TUTTA DA SCOPRIRE',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 11,
                        letterSpacing: .6,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'ANTHONY E KEVIN\nsono qui vicino.',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 30,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.7,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Cutrofiano e la ceramica,\na portata di click.',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    height: 1.55,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    children: [
                      const SizedBox(
                        width: double.infinity,
                        height: 172,
                        child: CustomPaint(painter: _CoastalLandscapePainter()),
                      ),
                      Positioned(
                        left: 11,
                        bottom: 11,
                        child: GlassPanel(
                          borderRadius: 13,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.place_rounded,
                                size: 15,
                                color: colors.secondary,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Cutrofiano · Salento',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.go('/businesses'),
                  icon: const Icon(Icons.explore_rounded, size: 18),
                  label: const Text('Esplora Cutrofiano'),
                ),
              ],
            ),
          ),
          if (repository == null)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: _BackendNotice(),
            ),
          const SizedBox(height: 24),
          Text(
            'TROVA IL TUO POSTO',
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 13,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _QuickLink(
                icon: Icons.storefront,
                label: 'Attività',
                route: '/businesses',
                tint: Color(0xFFDCEBF3),
                accent: colors.primary,
              ),
              SizedBox(width: 10),
              _QuickLink(
                icon: Icons.event,
                label: 'Eventi',
                route: '/events',
                tint: Color(0xFFFCE8EC),
                accent: colors.secondary,
              ),
              SizedBox(width: 10),
              _QuickLink(
                icon: Icons.explore,
                label: 'Luoghi',
                route: '/discover',
                tint: const Color(0xFFD8F2F8),
                accent: colors.primary,
              ),
            ],
          ),
          const SizedBox(height: 24),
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
    final colors = Theme.of(context).colorScheme;
    return GlassPanel(
      tint: colors.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, color: DominoPalette.warning, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Modalità anteprima · Supabase non collegato',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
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
    required this.tint,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String route;
  final Color tint;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassPanel(
        height: 72,
        borderRadius: 16,
        tint: tint,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => context.go(route),
            borderRadius: BorderRadius.circular(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: accent, size: 24),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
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
        Text(title, style: Theme.of(context).textTheme.titleLarge),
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
    final colors = Theme.of(context).colorScheme;
    final name = (events ? item['title'] : item['name'])?.toString() ?? '';
    final id = item['id']?.toString() ?? '';
    final subtitle =
        (events ? item['summary'] : item['short_description'])?.toString() ??
        item['address']?.toString() ??
        '';
    return GlassPanel(
      margin: const EdgeInsets.only(bottom: 9),
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: .12),
          child: Icon(
            events ? Icons.event : Icons.storefront,
            color: events ? colors.secondary : colors.primary,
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

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: LinearGradient(
          colors: [colors.primary, colors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Icon(Icons.explore_rounded, color: Colors.white, size: 20),
    );
  }
}

class _CoastalLandscapePainter extends CustomPainter {
  const _CoastalLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD9F3F8), Color(0xFFEAF0FF)],
        ).createShader(Offset.zero & size),
    );

    final sunCenter = Offset(w * .76, h * .25);
    canvas.drawCircle(
      sunCenter,
      h * .105,
      Paint()..color = const Color(0xFFFFF3F5),
    );
    canvas.drawCircle(
      sunCenter,
      h * .145,
      Paint()..color = const Color(0x34FFF0BA),
    );

    final farHill = Path()
      ..moveTo(0, h * .55)
      ..cubicTo(w * .2, h * .39, w * .33, h * .47, w * .51, h * .40)
      ..cubicTo(w * .69, h * .34, w * .85, h * .45, w, h * .35)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(farHill, Paint()..color = const Color(0xFF91BED0));

    final sea = Path()
      ..moveTo(0, h * .64)
      ..cubicTo(w * .3, h * .59, w * .56, h * .68, w, h * .56)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      sea,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF66CEE5), DominoPalette.blue],
        ).createShader(Offset(0, h * .54) & Size(w, h * .46)),
    );

    final nearHill = Path()
      ..moveTo(0, h * .67)
      ..cubicTo(w * .22, h * .47, w * .36, h * .61, w * .58, h * .48)
      ..cubicTo(w * .76, h * .38, w * .86, h * .49, w, h * .41)
      ..lineTo(w, h * .68)
      ..cubicTo(w * .7, h * .72, w * .36, h * .68, 0, h * .78)
      ..close();
    canvas.drawPath(nearHill, Paint()..color = const Color(0xFF4F98B7));

    final foreground = Path()
      ..moveTo(0, h * .73)
      ..cubicTo(w * .24, h * .65, w * .39, h * .74, w * .57, h * .64)
      ..cubicTo(w * .76, h * .54, w * .89, h * .67, w, h * .58)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(foreground, Paint()..color = const Color(0xFF174F6E));

    final buildingPaint = Paint()..color = const Color(0xFFFFF8EB);
    final roofPaint = Paint()..color = DominoPalette.red;
    for (var i = 0; i < 8; i++) {
      final x = w * (.08 + i * .105);
      final y = h * (.60 + (i % 3) * .027);
      final bw = w * .075;
      final bh = h * (.105 + (i % 2) * .025);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, bw, bh),
          const Radius.circular(2),
        ),
        buildingPaint,
      );
      final roof = Path()
        ..moveTo(x - bw * .08, y + 2)
        ..lineTo(x + bw / 2, y - bh * .33)
        ..lineTo(x + bw * 1.08, y + 2)
        ..close();
      canvas.drawPath(roof, roofPaint);
      canvas.drawRect(
        Rect.fromLTWH(x + bw * .42, y + bh * .54, bw * .16, bh * .46),
        Paint()..color = DominoPalette.blue,
      );
    }

    final glint = Paint()
      ..color = const Color(0x99D8F4E7)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final y = h * (.77 + i * .035);
      final x = w * (.58 + (i % 2) * .12);
      canvas.drawLine(Offset(x, y), Offset(x + w * .12, y - 2), glint);
    }
  }

  @override
  bool shouldRepaint(covariant _CoastalLandscapePainter oldDelegate) => false;
}
