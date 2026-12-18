import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/config/env.dart';
import 'package:veteproyecto/core/database/isar_database.dart';
import 'package:veteproyecto/core/router/app_router.dart';
import 'package:veteproyecto/core/ui/app_theme.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/veterinario.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Env.validate();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );

  await openHiveDatabase();

  final container = ProviderContainer();
  var hayUsuarios = false;
  try {
    await _inicializarVeterinariosSemilla(container);
    hayUsuarios = await container.read(usuariosRepositoryProvider).hayUsuarios();
  } catch (_) {
    // Si falla (sin red/config), dejamos false y bootstrap/login decidirá.
  } finally {
    container.dispose();
  }

  runApp(
    ProviderScope(
      overrides: [
        hayUsuariosInicialProvider.overrideWithValue(hayUsuarios),
      ],
      child: const MyApp(),
    ),
  );
}

Future<void> _inicializarVeterinariosSemilla(ProviderContainer container) async {
  final repository = container.read(veterinariosRepositoryProvider);
  final veterinarios = await repository.getAll();
  if (veterinarios.isNotEmpty) return;

  await repository.create(Veterinario.create(nombre: 'Dr. Juan Pérez'));
  await repository.create(Veterinario.create(nombre: 'Dra. María González'));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(sesionProvider.notifier).revalidarSesion());
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Vete Proyecto',
      theme: AppTheme.lightTheme,
      routerConfig: router,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es'),
        Locale('en'),
      ],
    );
  }
}
