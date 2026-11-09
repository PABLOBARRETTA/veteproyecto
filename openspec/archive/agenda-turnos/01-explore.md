# 01-explore.md - Exploración: Agenda y Gestión de Turnos

## Hallazgos de la Codebase Real
* **Persistencia Física**: El archivo `isar_database.dart` posee un nombre engañoso; la persistencia se realiza de forma real e íntegra utilizando **Hive**.
* **Deuda de Consistencia (Patrones de Serialización)**:
  * *Mascotas*: Realiza un mapeo plano directo (`Map<String, dynamic>`) en la interfaz de usuario, omitiendo la capa de casos de uso.
  * *Consultas*: Implementa una arquitectura robusta de tres capas (`application/infrastructure`) con adaptadores `@HiveType` generados.
  * *Decisión de Arquitectura*: Para el módulo de **Agenda y Turnos**, se seguirá estrictamente el patrón de **Consultas** (Clean Architecture + UseCases + Hive Adapters) para mantener la consistencia del proyecto de tesis.
* **Entidades Ausentes**: Actualmente no existen las entidades de "Veterinario" ni de "Turno". `Consulta.veterinario` es solo un string plano de texto libre y `proximaCita` se maneja como una fecha sugerida en texto.

## Diseño de Requerimientos (Fase 4)
1. **CRUD de Turnos** [proyectoVete.docx: 228]:
   * Se implementará a través de casos de uso dedicados para evitar mutaciones genéricas en la base de datos:
     * `CreateTurnoUseCase`
     * `RescheduleTurnoUseCase`
     * `CancelTurnoUseCase`
2. **Estados del Turno y Lista de Espera** [proyectoVete.docx: 228-229]:
   * Definición de enum `TurnoEstado` (Pendiente, Confirmado, Cancelado, Atendido, Ausente).
   * La **Lista de Espera** se modelará como una entidad de dominio independiente (`ListaEsperaEntry`) en lugar de un estado más, simplificando significativamente el algoritmo de solapamiento de horarios.
3. **Calendario (Vistas Diario/Semanal/Mensual)** [proyectoVete.docx: 228]:
   * El repositorio expondrá la consulta optimizada `getTurnosByRangoFecha(DateTime inicio, DateTime fin)`.
   * La agrupación y ordenamiento por días, semanas o meses se delegará enteramente a la UI (client-side), evitando sobrecargar la capa de dominio con estructuras visuales redundantes.
4. **Asignación y Disponibilidad por Veterinario**:
   * Creación de la entidad formal `Veterinario` (con ID único) para habilitar relaciones relacionales lógicas (Foreign Keys) sólidas, eliminando el uso de strings de texto libre.
5. **Validador de Solapamiento (Regla Crítica de Negocio)** [proyectoVete.docx: 228]:
   * Lógica de negocio encapsulada en un caso de uso puro de Dart (100% testeable de manera aislada) combinado con una validación defensiva en la implementación del repositorio antes de ejecutar operaciones de escritura.

## Impacto en Base de Datos (Hive)
* Cambio 100% aditivo. Se registrarán dos nuevas cajas en Hive: `turnosBox` y `veterinariosBox`. Las entidades existentes no requerirán migraciones de esquema, eliminando el riesgo de regresiones en datos preexistentes.