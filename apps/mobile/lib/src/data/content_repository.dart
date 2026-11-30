import 'package:supabase_flutter/supabase_flutter.dart';

import '../../main.dart';

class ContentRepository {
  ContentRepository(this.client);

  final SupabaseClient client;

  Future<List<Map<String, dynamic>>> listBusinesses({
    String? search,
    String? categoryId,
  }) async {
    var query = client
        .from('businesses')
        .select(
          'id,name,slug,short_description,address,phone,logo_path,category:business_categories(name)',
        )
        .eq('status', 'published');
    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    }
    final rows = await query.order('name').limit(50);
    return _filter(rows, search, const [
      'name',
      'short_description',
      'address',
    ]);
  }

  Future<List<Map<String, dynamic>>> listEvents({String? search}) async {
    final rows = await client
        .from('events')
        .select('id,title,slug,summary,venue_name,starts_at,cover_path')
        .eq('status', 'published')
        .gte('starts_at', DateTime.now().toUtc().toIso8601String())
        .order('starts_at')
        .limit(50);
    return _filter(rows, search, const ['title', 'summary', 'venue_name']);
  }

  Future<List<Map<String, dynamic>>> listPlaces({String? search}) async {
    final rows = await client
        .from('places')
        .select('id,name,slug,description,address,cover_path')
        .eq('status', 'published')
        .order('name')
        .limit(50);
    return _filter(rows, search, const ['name', 'description', 'address']);
  }

  Future<List<Map<String, dynamic>>> listServices({String? search}) async {
    final rows = await client
        .from('useful_services')
        .select(
          'id,title,category,description,phone,website_url,address,image_path,source_url,verified_at',
        )
        .eq('status', 'published')
        .order('category')
        .limit(50);
    return _filter(rows, search, const ['title', 'category', 'description']);
  }

  static List<Map<String, dynamic>> _filter(
    List<Map<String, dynamic>> rows,
    String? search,
    List<String> fields,
  ) {
    final term = search?.trim().toLowerCase() ?? '';
    if (term.isEmpty) return rows;
    return rows
        .where(
          (row) => fields.any(
            (field) =>
                (row[field]?.toString().toLowerCase() ?? '').contains(term),
          ),
        )
        .toList();
  }
}

ContentRepository? get contentRepository {
  final client = supabaseOrNull;
  return client == null ? null : ContentRepository(client);
}
