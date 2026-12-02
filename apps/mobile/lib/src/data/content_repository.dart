import 'package:supabase_flutter/supabase_flutter.dart';

import '../../main.dart';

class ContentRepository {
  ContentRepository(this.client);

  final SupabaseClient client;

  Future<List<Map<String, dynamic>>> listBusinesses({
    String? search,
    String? categoryId,
    int offset = 0,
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
    final filter = _searchFilter(search, [
      'name',
      'short_description',
      'address',
      'phone',
      'email',
    ]);
    if (filter != null) query = query.or(filter);
    return await query.order('name').order('id').range(offset, offset + 49);
  }

  Future<List<Map<String, dynamic>>> listEvents({
    String? search,
    String? categoryId,
    int offset = 0,
  }) async {
    var query = client
        .from('events')
        .select('id,title,slug,summary,venue_name,starts_at,cover_path')
        .eq('status', 'published')
        .gte('starts_at', DateTime.now().toUtc().toIso8601String());
    if (categoryId != null) {
      query = client
          .from('events')
          .select(
            'id,title,slug,summary,venue_name,starts_at,cover_path,event_category_links!inner(category_id)',
          )
          .eq('status', 'published')
          .gte('starts_at', DateTime.now().toUtc().toIso8601String())
          .eq('event_category_links.category_id', categoryId);
    }
    final filter = _searchFilter(search, [
      'title',
      'summary',
      'venue_name',
      'address',
    ]);
    if (filter != null) query = query.or(filter);
    return await query
        .order('starts_at')
        .order('id')
        .range(offset, offset + 49);
  }

  Future<List<Map<String, dynamic>>> listPlaces({
    String? search,
    int offset = 0,
  }) async {
    var query = client
        .from('places')
        .select(
          'id,name,slug,description,address,cover_path,latitude,longitude',
        )
        .eq('status', 'published');
    final filter = _searchFilter(search, ['name', 'description', 'address']);
    if (filter != null) query = query.or(filter);
    return await query.order('name').order('id').range(offset, offset + 49);
  }

  Future<List<Map<String, dynamic>>> listServices({
    String? search,
    int offset = 0,
  }) async {
    var query = client
        .from('useful_services')
        .select(
          'id,title,category,description,phone,website_url,address,image_path,source_url,verified_at',
        )
        .eq('status', 'published');
    final filter = _searchFilter(search, [
      'title',
      'category',
      'description',
      'address',
      'phone',
    ]);
    if (filter != null) query = query.or(filter);
    return await query.order('category').order('id').range(offset, offset + 49);
  }

  static String? _searchFilter(String? search, List<String> fields) {
    final term = (search ?? '').replaceAll(RegExp(r'[(),.%_*"\\]'), ' ').trim();
    if (term.isEmpty) return null;
    final pattern = '%$term%';
    return fields.map((field) => '$field.ilike.$pattern').join(',');
  }
}

ContentRepository? get contentRepository {
  final client = supabaseOrNull;
  return client == null ? null : ContentRepository(client);
}
