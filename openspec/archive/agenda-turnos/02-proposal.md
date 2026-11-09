# Propuesta: Agenda y Gestión de Turnos

**Fecha**: 2026-09-03
**Proyecto**: veteproyecto
**Change**: agenda-turnos
**Autor**: sdd-propose agent
**Estado**: Propuesta — Pendiente Aprobación
**Fase Previa**: Exploración completada ([01-explore.md](./01-explore.md))

---

## 1. Resumen Ejecutivo

Este cambio introduce el módulo de **Agenda y Gestión de Turnos**, permitiendo crear, reprogramar y cancelar turnos veterinarios, gestionar una lista de espera, y visualizar la agenda en vistas diario/semanal/mensual. El módulo reemplaza el actual manejo ad-hoc de citas (`Consulta.veterinario` como string libre y `proximaCita` como fecha sugerida en texto) por entidades formales (`Veterinario`, `Turno`) con reglas de negocio explícitas, en particular la prevención de solapamiento de horarios.

Arquitectónicamente, este módulo **no introduce nuevas decisiones de stack**: replica el patrón ya validado por `consultas` (Clean Architecture con capas `domain/application/infrastructure/data/presentation`, Hive como persistencia, Riverpod como gestión de estado) en lugar del mapeo plano usado por `mascotas`. Esto resuelve, para este módulo, la deuda de consistencia arquitectónica detectada en la exploración, sin forzar una refactorización retroactiva de `mascotas` (fuera de alcance).

El cambio es **aditivo a nivel de datos**: dos cajas Hive nuevas (`turnosBox`, `veterinariosBox`), sin migraciones sobre entidades existentes.

---

## 2. Intención

**Problema**: Hoy no existe una forma estructurada de agendar turnos. `Consulta` guarda `veterinario` como texto libre (sin identidad, sin relación) y `proximaCita` como una fecha sugerida sin estado ni validación de disponibilidad. No hay manera de detectar dos turnos superpuestos para el mismo veterinario, ni de manejar pacientes en lista de espera.

**Por qué ahora**: Es el siguiente módulo funcional del proyecto de tesis (proyectoVete.docx, Fase 4) y depende de que `mascotas` y `consultas` ya estén estables, ya que `Turno` se relaciona con `Mascota` y potencialmente deriva en una `Consulta` futura.

**Qué significa éxito**:
- Se puede crear, reprogramar y cancelar un turno a través de casos de uso dedicados (no mutación directa de Hive).
- El sistema rechaza la creación/reprogramación de un turno que se solape con otro turno activo del mismo veterinario.
- Existe una entidad `Veterinario` con identidad propia, reemplazando el string libre.
- La agenda puede consultarse por rango de fechas (`getTurnosByRangoFecha`) para alimentar vistas diario/semanal/mensual en la UI.
- La lista de espera se gestiona como entidad independiente (`ListaEsperaEntry`), no como un estado más de `Turno`.

---

## 3. Alcance

### 3.1 In-scope

1. Entidad de dominio `Veterinario` (id, nombre, especialidad opcional) — reemplaza el string libre en el flujo de turnos.
2. Entidad de dominio `Turno` (id, mascotaId, veterinarioId, fechaHoraInicio, fechaHoraFin, estado, motivo, observaciones, auditoría alta/baja).
3. Enum `TurnoEstado` (Pendiente, Confirmado, Cancelado, Atendido, Ausente) con validación de transiciones básicas.
4. Entidad `ListaEsperaEntry` independiente, para pacientes sin turno asignado que esperan disponibilidad.
5. Casos de uso: `CreateTurnoUseCase`, `RescheduleTurnoUseCase`, `CancelTurnoUseCase` (y equivalentes mínimos de lectura/consulta necesarios para la UI).
6. Validador de solapamiento de horarios como función pura de Dart (testeable sin Hive/Flutter), invocado por los casos de uso de creación/reprogramación, más una verificación defensiva en la capa de repositorio.
7. `IturnosRepository` con `getTurnosByRangoFecha(DateTime inicio, DateTime fin)` como método central para alimentar las vistas de calendario (diario/semanal/mensual). La agrupación/presentación por día-semana-mes queda del lado de la UI.
8. Persistencia Hive aditiva: cajas nuevas `turnosBox` y `veterinariosBox`, con sus adaptadores `@HiveType` generados, siguiendo el patrón de `ConsultaCollection`.
9. Estructura de módulo `lib/features/turnos/` replicando las capas de `consultas` (`domain/entities`, `domain/repositories`, `application/providers` y/o `state`, `infrastructure/persistence` + `infrastructure/repositories`, `data/models`, `presentation/pages` + `presentation/widgets`).
10. Tests unitarios (Strict TDD activo) para: validador de solapamiento, cada caso de uso, y el repositorio Hive — en `test/features/turnos/`, siguiendo la estructura espejo usada en `test/features/consultas/`.

### 3.2 Out-of-scope (para iteraciones futuras)

- ❌ Notificaciones/recordatorios de turnos (push, email, SMS).
- ❌ Integración real entre `Turno` finalizado y creación automática de `Consulta` (se deja el vínculo de datos, pero no el flujo automático).
- ❌ Gestión de disponibilidad/horarios de trabajo por veterinario (franjas horarias configurables); en esta fase el validador de solapamiento solo compara turnos existentes entre sí, no contra un horario laboral.
- ❌ UI final de calendario (widgets de calendario, drag-and-drop, etc.) — esta propuesta define el contrato del repositorio (`getTurnosByRangoFecha`), no la implementación visual.
- ❌ Refactorización de `Consulta.veterinario` (string libre) para usar la nueva entidad `Veterinario` — se evalúa como cambio separado para no acoplar este módulo a una migración de `consultas`.
- ❌ Refactorización del módulo `mascotas` hacia Clean Architecture (deuda ya identificada, pero no es parte de este cambio).
- ❌ Autenticación/autorización por rol de veterinario.

---

## 4. Approach de Alto Nivel

### 4.1 Decisión arquitectónica: seguir el patrón de `consultas`, no el de `mascotas`

**Justificación**: la exploración confirmó que `consultas` ya implementa Clean Architecture completa con adaptadores Hive generados y separación domain/application/infrastructure — es el patrón que el proyecto está consolidando como estándar. `mascotas` (mapeo plano) representa deuda técnica ya identificada, no un patrón a replicar.

**Tradeoffs**: se acepta el costo de boilerplate adicional (capas, adaptadores, casos de uso explícitos) a cambio de testabilidad (Strict TDD) y consistencia con el módulo más reciente y mejor estructurado del proyecto.

### 4.2 Entidades y reglas de negocio

- `Turno` es la entidad central; `TurnoEstado` gobierna su ciclo de vida (Pendiente → Confirmado/Cancelado → Atendido/Ausente).
- `ListaEsperaEntry` se modela aparte de `Turno` porque una entrada en lista de espera no tiene horario asignado — mezclarla como un estado de `Turno` obligaría a campos de fecha/hora opcionales y complicaría el validador de solapamiento (que solo debe operar sobre turnos con horario concreto).
- `Veterinario` es una entidad simple con ID propio; permite que `Turno.veterinarioId` sea una referencia real en lugar de texto libre, habilitando la consulta de solapamiento por veterinario.

### 4.3 Validación de solapamiento

Se implementa como una función pura (caso de uso sin dependencias de Hive/Flutter) que recibe el turno propuesto y la lista de turnos activos del mismo veterinario en un rango cercano, y determina si hay intersección de intervalos `[fechaHoraInicio, fechaHoraFin)`. Esto la hace 100% testeable de forma aislada. La capa de repositorio agrega una verificación defensiva adicional antes de escribir en Hive, para cubrir condiciones de carrera o llamadas directas al repositorio que evadan el caso de uso.

### 4.4 Consulta de agenda por rango de fechas

El repositorio expone `getTurnosByRangoFecha(DateTime inicio, DateTime fin)` como único punto de acceso para poblar vistas de calendario. La UI decide cómo agrupar (por día, semana o mes) — el dominio no modela "semana" ni "mes" como conceptos propios, evitando estructuras de datos redundantes en la capa de negocio.

### 4.5 Persistencia (Hive, aditivo)

- Cajas nuevas: `turnosBox`, `veterinariosBox`, registradas junto a las existentes en `openHiveDatabase()`.
- Adaptadores `@HiveType` generados vía `build_runner`, siguiendo el patrón exacto de `ConsultaCollection`/`ConsultaCollectionAdapter` (typeId incremental, sin reutilizar `typeId: 3` ya ocupado por `ConsultaCollection`).
- Sin migraciones sobre `mascotas`, `propietarios` o `consultas`.

### 4.6 Estructura de módulo propuesta (alto nivel, sin implementación)

```
lib/features/turnos/
├── domain/
│   ├── entities/        # turno.dart, turno_estado.dart, veterinario.dart, lista_espera_entry.dart
│   ├── repositories/     # i_turnos_repository.dart, i_veterinarios_repository.dart
│   └── usecases/         # create_turno_usecase.dart, reschedule_turno_usecase.dart,
│                          # cancel_turno_usecase.dart, validate_turno_overlap_usecase.dart
├── application/
│   └── providers/         # turnos_provider.dart (Riverpod)
├── infrastructure/
│   ├── persistence/        # turnos_dao.dart, veterinarios_dao.dart
│   └── repositories/        # turnos_repository_impl.dart, veterinarios_repository_impl.dart
├── data/
│   └── models/               # turno_collection.dart (+ .g.dart), veterinario_collection.dart (+ .g.dart)
└── presentation/
    ├── pages/                  # (fuera de alcance detallado en esta propuesta)
    └── widgets/
```

La definición exacta de campos, firmas de métodos y contratos de tests se resuelve en las fases `sdd-spec`/`sdd-design`, no en esta propuesta.

---

## 5. Riesgos y Preguntas Abiertas

- **Relación futura con `Consulta.veterinario`**: al quedar fuera de alcance, convivirán temporalmente dos representaciones de "veterinario" (string libre en `Consulta`, entidad formal en `Turno`). Riesgo de inconsistencia de datos a resolver en un cambio posterior.
- **Definición de "solapamiento"**: la propuesta asume comparación estricta de intervalos `[inicio, fin)` por veterinario; falta definir si se permite un margen de buffer entre turnos (ej. 5 minutos) — a confirmar en `sdd-spec`.
- **Alcance de `ListaEsperaEntry`**: no se define en esta fase si una entrada de lista de espera puede "promoverse" automáticamente a `Turno`, o si es un flujo manual — a definir en spec.
- **typeId de Hive**: se debe verificar en `sdd-design` el próximo `typeId` libre real (no solo el que aparece en `consulta_collection.dart`) antes de generar los adaptadores, para evitar colisiones con adaptadores no detectados en esta exploración.

---

## 6. Próximos Pasos

- `sdd-spec`: formalizar criterios de aceptación, reglas de validación exactas (incluyendo definición de solapamiento y transiciones válidas de `TurnoEstado`), y casos de prueba Strict TDD.
- `sdd-design`: definir firmas concretas de entidades, repositorios, casos de uso y adaptadores Hive (pueden ejecutarse en paralelo con `sdd-spec`).
