import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Simula el REST de PostgREST (el backend HTTP que usa Supabase) para poder
/// testear repositorios/providers basados en `SupabaseClient` sin red real
/// y sin necesitar `Supabase.initialize()`.
///
/// Mantiene tablas en memoria ([rows] apunta a la tabla principal y [rowsFor]
/// permite sembrar otras, p. ej. `mascotas` para validar foreign keys) e
/// interpreta los filtros `eq./gte./lt.` y el `order` que genera el paquete
/// `postgrest` en la query string, lo suficiente para ejercitar
/// `insert`/`update`/`select` de punta a punta igual que un backend real.
class FakePostgrestBackend {
  FakePostgrestBackend(this.table);

  final String table;
  final Map<String, List<Map<String, dynamic>>> _tablas = {};

  /// Filas de la tabla principal, por compatibilidad con los tests existentes.
  List<Map<String, dynamic>> get rows => rowsFor(table);

  /// Filas de [tabla]; la crea vacía si todavía no se usó.
  List<Map<String, dynamic>> rowsFor(String tabla) =>
      _tablas.putIfAbsent(tabla, () => <Map<String, dynamic>>[]);

  /// Si retorna `true` para el body de un INSERT, se responde con
  /// [rejectInsertError] en vez de persistir la fila (para simular, por
  /// ejemplo, una violación de clave foránea en Postgres).
  bool Function(Map<String, dynamic> body)? rejectInsertWhen;

  Future<dynamic> Function(String funcion, Map<String, dynamic> params)?
      rpcHandler;

  Map<String, dynamic> rejectInsertError = const {
    'message': 'insert or update on table violates foreign key constraint',
    'code': '23503',
    'details': null,
    'hint': null,
  };

  late final SupabaseClient client = SupabaseClient(
    'https://fake-project.supabase.co',
    'fake-anon-key',
    httpClient: MockClient(_handler),
    // Evita que GoTrueClient arranque su timer periódico de auto-refresh:
    // en testWidgets() queda pendiente tras disponer el widget tree y hace
    // fallar la aserción `!timersPending` de flutter_test.
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  String? _primerEq(List<String>? condiciones) {
    if (condiciones == null) return null;
    for (final condicion in condiciones) {
      if (condicion.startsWith('eq.')) return condicion.substring(3);
    }
    return null;
  }

  Future<http.Response> _handler(http.Request request) async {
    final tabla = request.url.pathSegments.last;
    final filas = rowsFor(tabla);
    final params = request.url.queryParametersAll;

    final esRpc = request.method == 'POST' &&
        request.url.pathSegments.length >= 2 &&
        request.url.pathSegments[request.url.pathSegments.length - 2] == 'rpc';
    if (esRpc) {
      final funcion = request.url.pathSegments.last;
      final argumentos = jsonDecode(request.body) as Map<String, dynamic>;
      try {
        final resultado = await rpcHandler?.call(funcion, argumentos);
        return http.Response(
          jsonEncode(resultado),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      } on PostgrestException catch (error) {
        return http.Response(
          jsonEncode({'message': error.message}),
          400,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }
    }

    if (request.method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (tabla == table && (rejectInsertWhen?.call(body) ?? false)) {
        return http.Response(
          jsonEncode(rejectInsertError),
          409,
          request: request,
        );
      }
      filas.add(Map<String, dynamic>.from(body));
      return http.Response('', 201, request: request);
    }

    if (request.method == 'PATCH') {
      final id = _primerEq(params['id']);
      final updates = jsonDecode(request.body) as Map<String, dynamic>;
      final index = filas.indexWhere((r) => r['id'] == id);
      if (index != -1) filas[index] = {...filas[index], ...updates};
      return http.Response('', 204, request: request);
    }

    if (request.method == 'GET') {
      var result = List<Map<String, dynamic>>.from(filas);
      params.forEach((columna, condiciones) {
        if (columna == 'select' || columna == 'order') return;
        for (final condicion in condiciones) {
          if (condicion.startsWith('eq.')) {
            final valor = condicion.substring(3);
            result = result.where((r) => '${r[columna]}' == valor).toList();
          } else if (condicion.startsWith('gte.')) {
            final valor = condicion.substring(4);
            result = result
                .where((r) => ('${r[columna]}').compareTo(valor) >= 0)
                .toList();
          } else if (condicion.startsWith('lt.')) {
            final valor = condicion.substring(3);
            result = result
                .where((r) => ('${r[columna]}').compareTo(valor) < 0)
                .toList();
          }
        }
      });
      final orden = params['order']?.first;
      if (orden != null) {
        final partes = orden.split('.');
        final columna = partes.first;
        final ascendente = partes.length > 1 && partes[1] == 'asc';
        result.sort((a, b) {
          final cmp = ('${a[columna]}').compareTo('${b[columna]}');
          return ascendente ? cmp : -cmp;
        });
      }
      return http.Response(
        jsonEncode(result),
        200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }

    return http.Response(
      '{"message":"method not supported"}',
      405,
      request: request,
    );
  }
}
