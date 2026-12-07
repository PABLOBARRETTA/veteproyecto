import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Expone el [SupabaseClient] como provider propio (en vez de usar
/// `Supabase.instance.client` directamente dentro de cada repositorio) para que
/// los tests puedan sobreescribirlo con un cliente simulado sin necesitar
/// `Supabase.initialize()` real.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});
