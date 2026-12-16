/// Build-time settings, passed with
/// `flutter run --dart-define-from-file=config/dev.json`.
///
/// These are settings, not secrets: the publishable (anon) key is public by
/// design and
/// row-level security in the database protects the data. The Riot API key is
/// never here; it lives only on the server (Supabase secret RIOT_API_KEY).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
