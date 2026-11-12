# Propuesta: Gestión de Turnos v2 — Recordatorios y Alertas Sanitarias por WhatsApp

**Fecha**: 2026-11-11
**Proyecto**: veteproyecto
**Change**: gestion-turnos-v2
**Estado**: Propuesta Formal (pendiente de aprobación)
**Basado en**: `gestion-turnos` (archivado), `historia-clinica`, `gestion-pacientes-mascotas`

## Intent

Los turnos y los eventos sanitarios hoy viven aislados en la app: nadie avisa al propietario de un turno próximo ni del vencimiento de una vacuna o desparasitación. La clínica depende de memoria o de contactar manualmente.

**Restricción clave**: la app es local (Hive, sin backend ni scheduler). No puede enviar mensajes "automáticos" sin intervención. La propuesta entrega alertas automáticas **dentro de la app** y envío por WhatsApp mediante deep link prellenado (`wa.me`), que el usuario confirma con un tap. El envío desatendido (WhatsApp Business API) queda fuera de alcance.

## Scope

### In Scope
- Motor local de recordatorios de turnos (ventana configurable, ej. 24/48 h antes) que detecta turnos `pendiente`/`confirmado` próximos al abrir la app.
- Alertas sanitarias: vencimiento de vacuna (`fechaVencimientoVacuna`) y próximo refuerzo de desparasitación.
- Bandeja de alertas in-app con badge y acción "Enviar por WhatsApp" (mensaje prellenado, destinatario = `Propietario.telefono`).
- Registro local de recordatorios enviados para evitar duplicados.
- Configuración de días de anticipación y activación por tipo de alerta.
- Campo opcional `fechaVencimientoDesparasitacion` en `Consulta` para poder calcular la alerta.

### Out of Scope
- Backend, cron/scheduler y WhatsApp Business API (envío 100% desatendido).
- Push notifications nativas, email o SMS.
- Envío masivo y plantillas aprobadas por Meta.
- Recordatorios post-turno, encuestas o reenganche.

## Capabilities

### New Capabilities
- `recordatorios-turnos`: detección de turnos próximos, bandeja de recordatorios, estado de envío y deep link WhatsApp.
- `alertas-sanitarias`: detección de vencimientos de vacunación/desparasitación y generación de alertas accionables.

### Modified Capabilities
- `historia-clinica`: nuevo campo opcional `fechaVencimientoDesparasitacion` en `Consulta` (hoy solo existe `productoDesparasitante`, sin fecha de refuerzo).

## Approach

Feature nuevo `lib/features/recordatorios/` siguiendo el patrón domain/data/infrastructure/presentation existente. Un `RecordatorioService` calcula alertas en memoria a partir de turnos y consultas Hive, las expone por Riverpod y persiste un log `recordatorio_enviado` en una caja Hive nueva. El mensaje se construye con un `MessageBuilder` y se abre con `url_launcher` (`https://wa.me/{telefono}?text=...`), normalizando el teléfono a dígitos con código de país. Integración mínima en router (bandeja + badge) y en detalle de turno. Sin cambios destructivos de esquema.

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/recordatorios/**` | New | Entidades, use cases, servicio, providers, bandeja y config |
| `lib/features/consultas/domain/entities/consulta.dart` | Modified | `fechaVencimientoDesparasitacion` opcional |
| `lib/features/consultas/...` | Modified | Formulario, colección Hive y DAO con el campo nuevo |
| `lib/core/router/app_router.dart` | Modified | Ruta de bandeja de recordatorios |
| `lib/core/database/**` | Modified | Registro/adaptadores de la caja `recordatorios` |
| `lib/features/turnos/presentation/**` | Modified | Acción "Recordar por WhatsApp" en detalle |
| `lib/features/mascotas/**` | Modified | Resolución mascota→propietario→teléfono |
| `pubspec.yaml` | Modified | Dependencia `url_launcher` |
| `test/features/recordatorios/**` | New | Tests de cálculo, builder, normalización y UI |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Expectativa de envío 100% automático | High | Declararlo fuera de alcance; UI explícita "abrir WhatsApp" |
| Teléfonos inválidos/sin código de país | High | Normalizador + validación previa y mensaje de error |
| Duplicados de recordatorio | Med | Log `recordatorio_enviado` persistido en Hive |
| Migración de `Consulta` en Hive | Med | Campo opcional nullable + `copyWith`/adaptador tolerante |
| Review >400 líneas | Med | Entregar por rebanadas (core motor / consulta / UI) |

## Rollback Plan

Cambios aditivos: feature nuevo, caja Hive nueva, campo opcional nullable y una dependencia. Revertir commits por rebanada elimina código sin pérdida de datos; `fechaVencimientoDesparasitacion` puede quedar nula sin romper registros existentes. Sin migraciones destructivas.

## Dependencies

- `Propietario.telefono` y relación mascota→propietario existentes.
- `Consulta.fechaVencimientoVacuna` / `tipoEvento` ya implementados.
- Riverpod, Hive, go_router y widgets Kanagawa existentes.
- Nueva dependencia `url_launcher`.

## Success Criteria

- [ ] La app detecta turnos próximos según la ventana configurada y muestra badge.
- [ ] Las alertas de vacuna y desparasitación aparecen cuando la fecha vence dentro de la ventana.
- [ ] "Enviar por WhatsApp" abre `wa.me` con mensaje y teléfono prellenados.
- [ ] Un recordatorio enviado no vuelve a aparecer como pendiente.
- [ ] Tests en verde y `flutter analyze` sin warnings.
