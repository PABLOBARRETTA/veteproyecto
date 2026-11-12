# Apply Progress: Gestión de Turnos v2

**Change**: `gestion-turnos-v2`
**Mode**: Standard (sin Strict TDD: no hay `strict_tdd` configurado)
**Slice**: PR 1 — Phase 1 (Dominio)
**Fecha**: 2026-11-11

## Completed Tasks

- [x] 1.1 Entidades `Alerta`, `TipoAlerta`, `ConfiguracionRecordatorios` + `IRecordatoriosRepository`.
- [x] 1.2 `CalcularAlertasUseCase` (ventanas, exclusiones, máxima vacuna/desparasitación, claves anti-duplicado, orden por fecha).
- [x] 1.3 `NormalizarTelefonoUseCase` con regla AR y `validarTelefono()`.
- [x] 1.4 `ConstruirMensajeUseCase`, `MarcarAlertaGestionadaUseCase`, `AbrirWhatsAppUseCase`.
- [x] 1.5 Tests unitarios REQ-001/002/005/006/008/009/010, incluida la tabla AR.
- [x] 3.1 `fechaVencimientoDesparasitacion` nullable + `copyWith` con clear flag en `Consulta` (adelantado por dependencia de compilación).

## Files Changed

| File | Action | What Was Done |
|------|--------|---------------|
| `lib/features/recordatorios/domain/entities/tipo_alerta.dart` | Created | Enum `TipoAlerta` + label/serialización. |
| `lib/features/recordatorios/domain/entities/alerta.dart` | Created | Entidad inmutable con clave de negocio, datos de mascota/propietario y teléfono raw. |
| `lib/features/recordatorios/domain/entities/configuracion_recordatorios.dart` | Created | Defaults 48 h / 30 días, rangos válidos y `copyWith`. |
| `lib/features/recordatorios/domain/repositories/i_recordatorios_repository.dart` | Created | Contrato de configuración y log de enviados. |
| `lib/features/recordatorios/domain/usecases/calcular_alertas_usecase.dart` | Created | Motor puro de alertas de turnos y sanitarias. |
| `lib/features/recordatorios/domain/usecases/normalizar_telefono_usecase.dart` | Created | Regla AR (`00` → `54` → `9` → `0` → `15` → `549`) + no-AR E.164 intacto. |
| `lib/features/recordatorios/domain/usecases/construir_mensaje_usecase.dart` | Created | Mensajes por tipo con mascota, propietario y fecha. |
| `lib/features/recordatorios/domain/usecases/marcar_alerta_gestionada_usecase.dart` | Created | Persiste la clave gestionada vía repositorio. |
| `lib/features/recordatorios/domain/usecases/abrir_whatsapp_usecase.dart` | Created | Construye `wa.me` y delega el lanzamiento externo en un `WhatsAppLauncher` inyectable. |
| `lib/features/consultas/domain/entities/consulta.dart` | Modified | Campo nullable `fechaVencimientoDesparasitacion`, factory y `copyWith` con clear flag. |
| `test/features/recordatorios/domain/entities/configuracion_recordatorios_test.dart` | Created | Validación de defaults y rangos. |
| `test/features/recordatorios/domain/usecases/calcular_alertas_usecase_test.dart` | Created | 22 tests de ventanas, exclusiones, máximos, anti-duplicado y orden. |
| `test/features/recordatorios/domain/usecases/normalizar_telefono_usecase_test.dart` | Created | Tabla AR + no-AR E.164 + inválidos. |
| `test/features/recordatorios/domain/usecases/construir_mensaje_usecase_test.dart` | Created | Mensajes por tipo. |
| `test/features/recordatorios/domain/usecases/marcar_alerta_gestionada_usecase_test.dart` | Created | Registro e idempotencia. |
| `test/features/recordatorios/domain/usecases/abrir_whatsapp_usecase_test.dart` | Created | URI, teléfono inválido y fallo del lanzador. |

## Verification

- `flutter analyze lib/features/recordatorios test/features/recordatorios lib/features/consultas/domain/entities/consulta.dart` → sin issues.
- `flutter test test/features/recordatorios` → 46 tests, todos en verde.
- `flutter test test/features/consultas/domain/entities/consulta_test.dart test/features/consultas/data/models/consulta_collection_test.dart` → 16 tests, sin regresiones.

## Deviations from Design

- **3.1 adelantado a PR 1**: `CalcularAlertasUseCase` consume `Consulta.fechaVencimientoDesparasitacion` (REQ-009). Sin el campo en la entidad, el slice no compila. Solo se adelantó entidad + `copyWith`; serialización Hive, DAO y formulario siguen en PR 3.
- **Campos extra en `Alerta`**: se agregaron `mascotaNombre` y `propietarioNombre` para que la bandeja (PR 4) muestre tipo, mascota y propietario sin re-consultar DAOs. Extiende aditivamente el contrato del design.
- **`AbrirWhatsAppUseCase` con launcher inyectable**: el dominio no depende de `url_launcher`. La integración con `launchUrl(..., externalApplication)` queda para PR 5 (task 5.3), manteniendo el use case testeable sin plugins.

## Issues Found

- Ninguno bloqueante.

## Remaining Tasks

- [ ] Phase 2: persistencia y providers (PR 2).
- [ ] Phase 3: 3.2–3.6 (serialización, DAO, formulario, tests) — PR 3.
- [ ] Phase 4: bandeja, configuración, rutas y badge (PR 4).
- [ ] Phase 5: integración en detalle de turno, `url_launcher` y verificación global (PR 5).

## Workload / PR Boundary

- Mode: chained PR slice (PR 1 de 5).
- Current work unit: dominio + tests de `recordatorios`.
- Boundary: empieza en entidades/repositorio de dominio y termina en tests unitarios del motor; no incluye persistencia, providers ni UI.
- Estimated review budget impact: ~500 líneas netas (dominio + tests), dentro del slice previsto.
- Chain strategy: `pending` en `05-tasks.md`; este slice no crea ramas ni PR.

## Status

6/26 tasks complete (Phase 1 completa + 3.1 adelantado). Listo para PR 2 o para verificación del slice.
