# Proposal: Historia Clínica Digital y Módulo de Vacunación

## Intent

Consolidar la historia clínica como registro digital único por mascota y agregar un módulo de vacunación que responda: qué vacunas se aplicaron, cuándo vence la próxima dosis y qué pacientes requieren recordatorio, sin depender de planillas externas.

## Scope

### In Scope

- Registro de vacunación tipado sobre `Consulta` (`tipoEvento: vacunacion`) con vacuna, lote, fecha de aplicación y próxima dosis.
- Vista "Carnet de vacunación" por mascota: aplicadas, próximas y vencidas.
- Cálculo de estado de dosis (al día / próxima / vencida) y alimentación de `TipoAlerta.vacunacion` existente.
- Integración en el detalle de mascota y en el timeline clínico.
- Validaciones (fechas, lote, campos obligatorios) y tests.

### Out of Scope

- Catálogo/stock de vacunas y protocolos por especie.
- Firma digital, sync cloud, backup.
- PDF del carnet (cubierto por `historia-clinica-v2`).
- Usuarios y roles.

## Capabilities

### New Capabilities

- `historia-clinica-digital`: registro clínico consolidado por mascota con eventos tipados y timeline.
- `modulo-vacunacion`: seguimiento de vacunas aplicadas, próxima dosis y estado sanitario.

### Modified Capabilities

- `historia-clinica`: se extienden los requisitos de datos de vacunación y su visualización en la historia.

## Approach

Reutilizar `Consulta` + `TipoEvento.vacunacion` y los campos `loteVacuna`/`fechaVencimientoVacuna` existentes de v2, agregando `nombreVacuna` (fallback a `motivo`). Un `VacunacionNotifier` deriva el carnet agrupando eventos de vacunación; la lógica de estado (al día/próxima/vencida) vive en dominio y alimenta `CalcularAlertasUseCase` de recordatorios. Persistencia Hive aditiva y retrocompatible.

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/consultas/domain/entities/consulta.dart` | Modified | Campos de vacuna y reglas de estado |
| `lib/features/consultas/data/models/consulta_collection.dart` | Modified | Hive fields aditivos + mapeo |
| `lib/features/consultas/application/` | New | Notifier/provider del carnet |
| `lib/features/consultas/presentation/` | Modified | Formulario, timeline y vista carnet |
| `lib/features/mascotas/presentation/pages/mascota_detail_page.dart` | Modified | Sección/tab Vacunación |
| `lib/features/recordatorios/` | Modified | Alertas de vacunación con próxima dosis |
| `test/features/consultas/`, `test/features/recordatorios/` | New/Modified | Cobertura |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Solapamiento con `historia-clinica-v2` (mismos archivos) | High | Partir de v2 mergeado; no tocar PDF; ordenar PRs |
| Datos legacy sin campos de vacuna | Med | Defaults + migración aditiva en `fromMap` |
| Duplicar alertas de vacunación | Med | Reusar `CalcularAlertasUseCase` |

## Rollback Plan

Revertir el change y sus Hive fields (aditivos). Los registros previos siguen cargando por defaults; no hay migración destructiva.

## Dependencies

- `historia-clinica-v2` (modelo tipado y campos condicionales) mergeado.
- Módulo `recordatorios` con `TipoAlerta.vacunacion`.

## Success Criteria

- [ ] Registrar una vacuna con lote y próxima dosis y verla en el carnet.
- [ ] El estado (al día / próxima / vencida) se calcula correctamente.
- [ ] La alerta de vacunación aparece en recordatorios.
- [ ] Suite de tests en verde y `flutter analyze` sin warnings nuevos.
