/// Configuración de entorno de la app.
///
/// Los valores DEBEN proporcionarse en build/run con:
/// `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
///
/// No se incluyen credenciales por defecto: si falta alguna definición,
/// [Env.validate] lanza un error con un mensaje claro al iniciar la app.
class Env {
  const Env._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Valida que las credenciales requeridas hayan sido proporcionadas
  /// vía `--dart-define`.
  ///
  /// Lanza un [StateError] con un mensaje claro si falta alguna de las dos.
  /// Pensada para ejecutarse temprano en `main()` (fail-fast), antes de
  /// inicializar Supabase.
  static void validate() {
    final faltantes = <String>[
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
    ];

    if (faltantes.isNotEmpty) {
      throw StateError(
        'Configuración de entorno inválida: falta(n) '
        '${faltantes.join(', ')}.\n'
        'Proporcionalas con --dart-define, por ejemplo:\n'
        '  flutter run --dart-define=SUPABASE_URL=... '
        '--dart-define=SUPABASE_ANON_KEY=...',
      );
    }
  }
}
