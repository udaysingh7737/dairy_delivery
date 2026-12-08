import 'package:supabase_flutter/supabase_flutter.dart';

/// Where the backend lives. Both values are PUBLIC by design (they ship in the app):
/// the URL, and the anon ("publishable") key, which only lets a signed-in user do
/// what the row-level-security policies allow. The service-role key and every other
/// secret stays on the server and never appears in Flutter code.
///
/// Override at build time with
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=...
const String supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://svcpqhrlslqkvbjgaltv.supabase.co');

/// Project settings → API → "anon public" key (or the new "publishable" key).
const String supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_1JBn6DYt0zqcAknjGgNWwQ_CQu0bu4B',
);

/// Call once in main(), before runApp.
Future<void> initSupabase() async {
  if (supabaseAnonKey.isEmpty) {
    throw StateError(
      'SUPABASE_ANON_KEY is not set. Build with --dart-define=SUPABASE_ANON_KEY=<anon key> '
      '(Supabase dashboard → Project settings → API) or paste it into packages/shared/lib/supabase/config.dart.',
    );
  }
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
}

/// The one Supabase client (auth, database reads, function calls).
SupabaseClient get supa => Supabase.instance.client;
