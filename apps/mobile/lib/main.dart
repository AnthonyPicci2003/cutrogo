import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const googleMapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

bool get isSupabaseConfigured =>
    supabaseUrl.startsWith('https://') || supabaseUrl.startsWith('http://');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (isSupabaseConfigured && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  }
  runApp(const ProviderScope(child: CutroGoApp()));
}

SupabaseClient? get supabaseOrNull =>
    isSupabaseConfigured && supabaseAnonKey.isNotEmpty
    ? Supabase.instance.client
    : null;
