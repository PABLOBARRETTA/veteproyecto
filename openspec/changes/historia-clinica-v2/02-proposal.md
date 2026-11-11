\# Proposal: historia-clinica-v2 

## Intent Evolucionar el módulo de historia clínica (\`lib/features/consultas/\`) incorporando eventos clínicos tipados (vacunaciones, cirugías, desparasitaciones), exportación a PDF, paginación y filtros en el timeline, y limpieza de deuda técnica. ## 

Proposed Changes

 ### 1\. Eventos Clínicos Tipados - Extender el modelo y formularios de consulta para categorizar explícitamente: \`consulta\_general\`, \`vacunacion\`, \`cirugia\`, \`desparasitacion\`.
### 2\. Exportación a PDF - Implementar la generación y exportación del historial/ficha clínica del paciente a documento PDF imprimible. 
### 3\. Paginación y Filtros en Timeline - Paginación para soportar &gt;100 registros de atenciones clínicas sin afectar rendimiento. - Búsqueda y filtros por tipo de evento, veterinario y rango de fechas. 
### 4\. Deuda Técnica - Refactorización DRY del \*soft-lock\*. - Limpieza y optimización de \`PdfValidationService\`.
