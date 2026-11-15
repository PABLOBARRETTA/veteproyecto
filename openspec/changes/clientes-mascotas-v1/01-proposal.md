# Proposal: Clientes y Mascotas v1 — Módulo unificado de Clientes y Mascotas

## Intent

`veteproyect.md` define como módulos mínimos "Gestión de Clientes" y "Gestión de Pacientes". Hoy existen como features separados (`propietarios` y `mascotas`), pero la experiencia no está cerrada: el detalle de cliente muestra sus mascotas pero **no el historial de visitas exigido**, la UI dice "Propietario" en lugar de "Cliente" y no hay navegación Cliente↔Mascota coherente. v1 cierra esa brecha sin tocar el esquema ni migrar datos.

## Scope

### In Scope

- Historial de visitas por cliente: agregación cronológica de turnos y consultas de todas sus mascotas, con estado y acceso al detalle.
- Terminología visible unificada a "Cliente" (nav, títulos, mensajes), conservando `Propietario` en dominio/persistencia para evitar un refactor masivo.
- Navegación Cliente↔Mascota↔Historia clínica desde ambas fichas.
- Búsqueda de clientes por nombre/apellido/DNI/teléfono.
- Tests de agregación, provider y widgets. Sin cambios de esquema.

### Out of Scope

- Autenticación/roles, nube, backups y reportes.
- Renombrar tablas, entidades, repositorios o rutas `propietario*`.
- Nuevos campos de cliente o mascota.
- Exportación de ficha (cubierta por `historia-clinica-v2`).

## Capabilities

### New Capabilities

- `historial-visitas-cliente`: consulta agregada de turnos y consultas por cliente, ordenada por fecha, con estado y vínculos al detalle.

### Modified Capabilities

- `gestion-pacientes-mascotas`: enlaces cruzados Cliente↔Mascota y entrada unificada "Clientes y Mascotas".
- `completar-campos-mascotas-propietarios`: el detalle de cliente incorpora historial de visitas y la etiqueta "Cliente".

## Approach

Nuevo caso de uso puro `GetHistorialVisitasClienteUseCase` (+ modelo `VisitaCliente`) que combina `getByPropietarioId`, `getTurnosByMascotaId` y `getByMascotaId` (ya disponibles), normaliza a visitas (fecha, tipo, mascota, estado, id destino), deduplica por `(tipo, id)` y se expone por Riverpod. La UI agrega una card "Historial de visitas" en `propietario_detail_page` reutilizando `VeteCard`/timeline. Los labels cambian a "Cliente" sin tocar clases ni rutas (`/propietarios` se conserva por compatibilidad).

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/mascotas/domain/models/visita_cliente.dart` | New | Modelo agregado de visita |
| `lib/features/mascotas/domain/usecases/get_historial_visitas_cliente_usecase.dart` | New | Agregación turnos + consultas |
| `lib/features/mascotas/presentation/providers/propietarios_provider.dart` | Modified | Provider de historial |
| `lib/features/mascotas/presentation/pages/propietario_detail_page.dart` | Modified | Card historial y terminología |
| `lib/features/mascotas/presentation/pages/{mascotas,propietarios}_page.dart`, `propietario_form_page.dart` | Modified | Labels "Cliente" |
| `lib/core/router/app_router.dart` | Modified | Etiqueta de navegación "Clientes" |
| `test/features/mascotas/**` | New/Modified | Tests de agregación, provider y UI |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Doble conteo del mismo evento | Med | Deduplicar por `(tipo, id)` y testearlo |
| Consultas inactivas/soft-deleted | Med | Incluir solo activas, igual que el timeline clínico |
| Terminología inconsistente | Low | Cambiar solo strings visibles; tests de labels |
| Rendimiento con muchas mascotas | Low | Agregación en memoria sobre listas ya filtradas |

## Rollback Plan

Revertir los commits por rebanada. No hay migraciones ni cambios de esquema: el historial es derivado y la terminología es solo UI, por lo que el rollback no pierde datos.

## Dependencies

- `ITurnosRepository.getTurnosByMascotaId`, `IConsultasRepository.getByMascotaId`, `IMascotasRepository.getByPropietarioId` (ya implementados).
- Hive, Riverpod, go_router y widgets Kanagawa.

## Success Criteria

- [ ] El detalle de cliente muestra turnos y consultas de todas sus mascotas en orden cronológico.
- [ ] Cada visita navega a su turno/consulta o a la mascota.
- [ ] La navegación y los títulos usan "Cliente(s)" sin romper rutas existentes.
- [ ] Desde cliente se llega a mascota e historia clínica, y desde mascota al cliente.
- [ ] `flutter test` verde y `flutter analyze` sin warnings nuevos.
