import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../main.dart';
import '../theme/app_theme.dart';
import '../widgets/badge_uploader.dart';

class SectionBadgesScreen extends StatefulWidget {
  const SectionBadgesScreen({super.key});

  @override
  State<SectionBadgesScreen> createState() => _SectionBadgesScreenState();
}

class _SectionBadgesScreenState extends State<SectionBadgesScreen> {
  static const _sections = [
    (category: BadgeCategory.activities, label: 'Attività'),
    (category: BadgeCategory.discover, label: 'Scopri'),
    (category: BadgeCategory.services, label: 'Servizi'),
  ];

  final Map<BadgeCategory, String> _imagePaths = {};
  late Future<void> _loadBadges;

  @override
  void initState() {
    super.initState();
    _loadBadges = _load();
  }

  Future<void> _load() async {
    try {
      final client = supabaseOrNull;
      if (client == null || client.auth.currentUser == null) {
        throw StateError('Accedi con un account amministratore.');
      }
      final isAdmin = await client.rpc('has_admin_role') as bool;
      if (!isAdmin) {
        throw StateError('Questa sezione è riservata agli amministratori.');
      }
      final rows = await client
          .from('app_section_badges')
          .select('category,image_path');
      if (!mounted) return;
      setState(() {
        for (final row in rows) {
          final matchingCategories = BadgeCategory.values.where(
            (item) => item.name == row['category'],
          );
          if (matchingCategories.isNotEmpty) {
            _imagePaths[matchingCategories.first] = row['image_path']
                .toString();
          }
        }
      });
    } catch (error) {
      debugPrint('CutroGo section badge loading failed: ${error.runtimeType}');
      rethrow;
    }
  }

  void _retryLoad() => setState(() => _loadBadges = _load());

  Future<void> _saveBadge(BadgeCategory category, File image) async {
    final client = supabaseOrNull;
    if (client == null) throw StateError('Backend non configurato.');
    final path =
        '${category.name}/${DateTime.now().microsecondsSinceEpoch}.jpg';
    await client.storage
        .from('section-badges')
        .upload(
          path,
          image,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    await client.from('app_section_badges').upsert({
      'category': category.name,
      'image_path': path,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'category');
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('cutrogo.section-badge.${category.name}', path);
    if (mounted) {
      setState(() => _imagePaths[category] = path);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Badge aggiornato.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = supabaseOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Badge delle sezioni')),
      body: FutureBuilder<void>(
        future: _loadBadges,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Impossibile caricare i badge. Riprova.'),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _retryLoad,
                      child: const Text('Riprova'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Personalizza i simboli mostrati nella navigazione e nelle liste.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              for (final section in _sections)
                AppPanel(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      BadgeUploader(
                        category: section.category,
                        currentImage:
                            _imagePaths[section.category] == null ||
                                client == null
                            ? null
                            : client.storage
                                  .from('section-badges')
                                  .getPublicUrl(_imagePaths[section.category]!),
                        onImageChange: (image) =>
                            _saveBadge(section.category, image),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          section.label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Icon(
                        Icons.edit_outlined,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
