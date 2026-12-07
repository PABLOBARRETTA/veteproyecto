import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'supabase_provider.dart';
import '../services/supabase_storage_service.dart';

final supabaseStorageServiceProvider = Provider<SupabaseStorageService>((ref) {
  return SupabaseStorageService(
    supabase: ref.watch(supabaseClientProvider),
  );
});
