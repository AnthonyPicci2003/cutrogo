import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../main.dart';
import '../theme/app_theme.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({required this.kind, required this.id, super.key});

  final String kind;
  final String id;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Future<Map<String, dynamic>> _item;
  bool _isFavorite = false;

  String get _table => switch (widget.kind) {
    'businesses' => 'businesses',
    'events' => 'events',
    'places' => 'places',
    'services' => 'useful_services',
    _ => throw ArgumentError.value(widget.kind, 'kind'),
  };

  @override
  void initState() {
    super.initState();
    _item = _load();
    _loadFavorite();
  }

  Future<Map<String, dynamic>> _load() async {
    final client = supabaseOrNull;
    if (client == null) throw StateError('Backend non configurato.');
    final columns = switch (widget.kind) {
      'businesses' =>
        'id,name,slug,short_description,description,logo_path,address,phone,email,website_url,whatsapp_number,latitude,longitude,status',
      'events' =>
        'id,title,slug,summary,description,cover_path,starts_at,ends_at,venue_name,address,latitude,longitude,organizer_name,contact_url,price_label,status',
      'places' =>
        'id,name,slug,description,cover_path,address,latitude,longitude,website_url,status',
      'services' =>
        'id,title,category,description,phone,website_url,address,image_path,source_url,verified_at,status',
      _ => throw StateError('Tipo di contenuto non valido.'),
    };
    return await client
        .from(_table)
        .select(columns)
        .eq('id', widget.id)
        .eq('status', 'published')
        .single();
  }

  Future<void> _loadFavorite() async {
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    final favoriteTable = _favoriteTable;
    if (client == null || user == null || favoriteTable == null) return;
    try {
      final existing = await client
          .from(favoriteTable.$1)
          .select()
          .eq('user_id', user.id)
          .eq(favoriteTable.$2, widget.id)
          .maybeSingle();
      if (mounted) setState(() => _isFavorite = existing != null);
    } on PostgrestException catch (error) {
      debugPrint('CutroGo favorite load failed: ${error.message}');
      _showError('Impossibile verificare lo stato del preferito.');
    }
  }

  (String, String)? get _favoriteTable => switch (widget.kind) {
    'businesses' => ('favorite_businesses', 'business_id'),
    'events' => ('favorite_events', 'event_id'),
    'places' => ('favorite_places', 'place_id'),
    _ => null,
  };

  Future<void> _toggleFavorite() async {
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Accedi per salvare un preferito.')),
        );
      }
      return;
    }
    final favoriteTable = _favoriteTable;
    if (favoriteTable == null) return;
    try {
      final existing = await client
          .from(favoriteTable.$1)
          .select()
          .eq('user_id', user.id)
          .eq(favoriteTable.$2, widget.id)
          .maybeSingle();
      if (existing == null) {
        await client.from(favoriteTable.$1).insert({
          'user_id': user.id,
          favoriteTable.$2: widget.id,
        });
      } else {
        await client
            .from(favoriteTable.$1)
            .delete()
            .eq('user_id', user.id)
            .eq(favoriteTable.$2, widget.id);
      }
      if (mounted) {
        setState(() => _isFavorite = existing == null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Aggiunto ai preferiti.'
                  : 'Rimosso dai preferiti.',
            ),
          ),
        );
      }
    } on PostgrestException catch (error) {
      debugPrint('CutroGo favorite update failed: ${error.message}');
      _showError('Modifica del preferito non riuscita. Riprova.');
    }
  }

  Future<void> _openLink(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _showError('Impossibile aprire il collegamento.');
    }
  }

  Future<void> _openMap(Map<String, dynamic> item) async {
    final latitude = item['latitude'];
    final longitude = item['longitude'];
    final query = latitude != null && longitude != null
        ? '$latitude,$longitude'
        : (item['address'] ?? item['venue_name'] ?? '').toString();
    if (query.isEmpty) return;
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    await _openLink(uri.toString());
  }

  Future<void> _share() async {
    try {
      final item = await _item;
      final title = (item['name'] ?? item['title'] ?? 'CutroGo').toString();
      final description =
          (item['short_description'] ??
                  item['summary'] ??
                  item['address'] ??
                  '')
              .toString();
      await SharePlus.instance.share(
        ShareParams(
          title: title,
          subject: title,
          text: '$title${description.isEmpty ? '' : '\n$description'}',
        ),
      );
    } catch (error) {
      debugPrint('CutroGo content share failed: ${error.runtimeType}');
      _showError('Condivisione non riuscita. Riprova.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dettaglio'),
        actions: [
          IconButton(
            tooltip: 'Copia link',
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _item,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Contenuto non disponibile o non più pubblicato.'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final item = snapshot.data!;
          final verifiedAt = DateTime.tryParse(
            item['verified_at']?.toString() ?? '',
          );
          final title = (item['name'] ?? item['title'] ?? '').toString();
          final description =
              (item['description'] ??
                      item['summary'] ??
                      item['short_description'] ??
                      '')
                  .toString();
          final imagePath =
              (item['cover_path'] ?? item['logo_path'] ?? item['image_path'])
                  ?.toString();
          final imageUrl = imagePath == null || supabaseOrNull == null
              ? null
              : supabaseOrNull!.storage.from(_bucket).getPublicUrl(imagePath);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              if (imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => const SizedBox(
                      height: 220,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (_, _, _) => Container(
                      height: 220,
                      color: colors.surfaceContainerHighest,
                      child: const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              Text(title, style: Theme.of(context).textTheme.displaySmall),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  description,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ],
              const SizedBox(height: 18),
              if (item['address'] != null)
                _DetailLine(
                  icon: Icons.place_outlined,
                  text: item['address'].toString(),
                  onTap: () => _openMap(item),
                ),
              if (item['venue_name'] != null)
                _DetailLine(
                  icon: Icons.location_city,
                  text: item['venue_name'].toString(),
                ),
              if (item['phone'] != null)
                _DetailLine(
                  icon: Icons.phone_outlined,
                  text: item['phone'].toString(),
                  onTap: () => _openLink('tel:${item['phone']}'),
                ),
              if (item['whatsapp_number'] != null)
                _DetailLine(
                  icon: Icons.chat_outlined,
                  text: 'WhatsApp ${item['whatsapp_number']}',
                  onTap: () => _openLink(
                    'https://wa.me/${item['whatsapp_number'].toString().replaceAll(RegExp(r'[^0-9]'), '')}',
                  ),
                ),
              if (item['website_url'] != null)
                _DetailLine(
                  icon: Icons.language,
                  text: item['website_url'].toString(),
                  onTap: () => _openLink(item['website_url'].toString()),
                ),
              if (item['contact_url'] != null)
                _DetailLine(
                  icon: Icons.open_in_new,
                  text: 'Informazioni e contatti',
                  onTap: () => _openLink(item['contact_url'].toString()),
                ),
              if (item['price_label'] != null)
                _DetailLine(
                  icon: Icons.sell_outlined,
                  text: item['price_label'].toString(),
                ),
              if (item['starts_at'] != null)
                _EventSchedule(
                  startsAt: DateTime.parse(
                    item['starts_at'].toString(),
                  ).toLocal(),
                  endsAt: item['ends_at'] == null
                      ? null
                      : DateTime.parse(item['ends_at'].toString()).toLocal(),
                ),
              if (widget.kind == 'services')
                AppPanel(
                  padding: const EdgeInsets.all(14),
                  child: const Text(
                    'Informazione indicativa, non sostituisce i canali ufficiali. '
                    'In caso di emergenza, contatta i servizi di emergenza locali.',
                  ),
                ),
              if (verifiedAt != null)
                _DetailLine(
                  icon: Icons.verified_outlined,
                  text:
                      'Verificato il ${_formatItalianDate(verifiedAt.toLocal())}',
                ),
              if (widget.kind == 'services' && verifiedAt == null)
                const Text('Data di verifica non disponibile.'),
              if (widget.kind == 'services' &&
                  verifiedAt != null &&
                  verifiedAt.isBefore(
                    DateTime.now().subtract(const Duration(days: 90)),
                  ))
                const Text(
                  'Verifica da aggiornare: questa informazione non è stata riconfermata negli ultimi 90 giorni.',
                ),
              if (item['source_url'] != null)
                _DetailLine(
                  icon: Icons.open_in_new,
                  text: 'Apri la fonte',
                  onTap: () => _openLink(item['source_url'].toString()),
                ),
              if (widget.kind == 'businesses')
                _BusinessHours(businessId: widget.id),
              if (widget.kind == 'events' &&
                  (item['address'] != null || item['latitude'] != null))
                OutlinedButton.icon(
                  onPressed: () => _openMap(item),
                  icon: const Icon(Icons.directions_outlined),
                  label: const Text('Indicazioni stradali'),
                ),
              const SizedBox(height: 20),
              if (widget.kind != 'services')
                FilledButton.icon(
                  onPressed: _toggleFavorite,
                  icon: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border,
                  ),
                  label: Text(
                    _isFavorite
                        ? 'Rimuovi dai preferiti'
                        : 'Aggiungi ai preferiti',
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String get _bucket => switch (widget.kind) {
    'businesses' => 'business-media',
    'events' => 'event-media',
    'places' => 'place-media',
    'services' => 'service-media',
    _ => 'business-media',
  };
}

String _formatItalianDate(DateTime date) {
  const months = [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _EventSchedule extends StatelessWidget {
  const _EventSchedule({required this.startsAt, this.endsAt});

  final DateTime startsAt;
  final DateTime? endsAt;

  static const _weekdays = [
    'Lunedì',
    'Martedì',
    'Mercoledì',
    'Giovedì',
    'Venerdì',
    'Sabato',
    'Domenica',
  ];
  static const _months = [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final startTime =
        '${startsAt.hour.toString().padLeft(2, '0')}:${startsAt.minute.toString().padLeft(2, '0')}';
    final endTime = endsAt == null
        ? null
        : '${endsAt!.hour.toString().padLeft(2, '0')}:${endsAt!.minute.toString().padLeft(2, '0')}';

    return AppPanel(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.event_outlined, color: colors.primary, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_weekdays[startsAt.weekday - 1]} ${startsAt.day} ${_months[startsAt.month - 1]}',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: colors.primary),
                ),
                const SizedBox(height: 3),
                Text(
                  endTime == null
                      ? 'Alle $startTime'
                      : 'Dalle $startTime alle $endTime',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BusinessHours extends StatelessWidget {
  const _BusinessHours({required this.businessId});

  final String businessId;

  static const _days = [
    'Domenica',
    'Lunedì',
    'Martedì',
    'Mercoledì',
    'Giovedì',
    'Venerdì',
    'Sabato',
  ];

  @override
  Widget build(BuildContext context) {
    final client = supabaseOrNull;
    if (client == null) return const SizedBox.shrink();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: client
          .from('business_hours')
          .select('weekday,opens_at,closes_at,is_closed')
          .eq('business_id', businessId)
          .order('weekday'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Orari non disponibili o non verificati.');
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data!.isEmpty) {
          return const Text('Orari non disponibili o non verificati.');
        }
        return AppPanel(
          padding: const EdgeInsets.all(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Orari',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                ...snapshot.data!.map((row) {
                  final day = _days[row['weekday'] as int];
                  final hours = row['is_closed'] == true
                      ? 'Chiuso'
                      : '${row['opens_at'].toString().substring(0, 5)} – ${row['closes_at'].toString().substring(0, 5)}';
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [Text(day), Text(hours)],
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: primary),
      title: Text(text),
      onTap: onTap,
    );
  }
}
