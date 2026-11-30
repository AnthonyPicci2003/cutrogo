import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);
const geoapifyApiKey = String.fromEnvironment('GEOAPIFY_API_KEY');

bool get isSupabaseConfigured =>
    supabaseUrl.startsWith('https://') || supabaseUrl.startsWith('http://');

String get resolvedSupabaseKey =>
    supabasePublishableKey.isNotEmpty
    ? supabasePublishableKey
    : supabaseAnonKey;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (isSupabaseConfigured && resolvedSupabaseKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: resolvedSupabaseKey,
    );
  }
  runApp(const ProviderScope(child: CutroGoApp()));
}

SupabaseClient? get supabaseOrNull =>
    isSupabaseConfigured && resolvedSupabaseKey.isNotEmpty
    ? Supabase.instance.client
    : null;
