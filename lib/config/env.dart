/// Configuración de entorno de la app.
///
/// Los valores DEBEN proporcionarse en build/run con:
/// `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
///
/// No se incluyen credenciales por defecto: dejarlos vacíos falla rápido
/// en `Supabase.initialize()` si falta alguna definición.
class Env {
  const Env._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );
}
