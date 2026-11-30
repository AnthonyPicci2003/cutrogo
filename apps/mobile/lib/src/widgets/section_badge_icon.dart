import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../main.dart';
import 'badge_uploader.dart';

class SectionBadgeIcon extends StatefulWidget {
  const SectionBadgeIcon({
    required this.category,
    required this.fallbackIcon,
    this.size = 24,
    super.key,
  });

  final BadgeCategory category;
  final IconData fallbackIcon;
  final double size;

  @override
  State<SectionBadgeIcon> createState() => _SectionBadgeIconState();
}

class _SectionBadgeIconState extends State<SectionBadgeIcon> {
  late final Future<String?> _imagePath = _loadImagePath();

  Future<String?> _loadImagePath() async {
    final preferences = await SharedPreferences.getInstance();
    final key = 'cutrogo.section-badge.${widget.category.name}';
    final client = supabaseOrNull;
    if (client == null) return preferences.getString(key);
    try {
      final row = await client
          .from('app_section_badges')
          .select('image_path')
          .eq('category', widget.category.name)
          .maybeSingle();
      final path = row?['image_path']?.toString();
      if (path != null && path.isNotEmpty) {
        await preferences.setString(key, path);
        return path;
      }
      return preferences.getString(key);
    } catch (_) {
      final cachedPath = preferences.getString(key);
      if (cachedPath != null) return cachedPath;
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (widget.category) {
      BadgeCategory.activities => const Color(0xFF1B4F72),
      BadgeCategory.discover => const Color(0xFF2E7D5A),
      BadgeCategory.services => const Color(0xFFE8A020),
    };

    return FutureBuilder<String?>(
      future: _imagePath,
      builder: (context, snapshot) {
        final path = snapshot.data;
        if (path != null && path.isNotEmpty && supabaseOrNull != null) {
          final url = supabaseOrNull!.storage
              .from('section-badges')
              .getPublicUrl(path);
          return ClipOval(
            child: CachedNetworkImage(
              imageUrl: url,
              width: widget.size,
              height: widget.size,
              fit: BoxFit.cover,
              placeholder: (_, _) => _fallback(badgeColor),
              errorWidget: (_, _, _) => _fallback(badgeColor),
            ),
          );
        }
        return _fallback(badgeColor);
      },
    );
  }

  Widget _fallback(Color color) => SizedBox(
    width: widget.size,
    height: widget.size,
    child: Icon(widget.fallbackIcon, size: widget.size, color: color),
  );
}
