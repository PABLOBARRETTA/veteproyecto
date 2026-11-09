# Specification: Gestión de Pacientes (Mascotas) - Requirements

**Change:** gestion-pacientes-mascotas  
**Phase:** Spec - Part 1 (Requirements)  
**Date:** 2026-06-08  
**Status:** DRAFT  
**Project:** veteproyecto (Flutter Web responsive)  
**Platform:** Web browsers (desktop/tablet/mobile)

---

## Overview

This document defines the functional and non-functional requirements for the Mascota management module in the VeteProyecto veterinary system. This module establishes the foundational CRUD operations, validation patterns, and data structures that will be replicated across future modules (Historia Clínica, Turnos, Vacunación).

The requirements focus on **what the system must do** rather than **how it will be implemented**. UI scenarios, responsive layouts, and detailed technical design are deferred to separate specification documents.

**Scope:**
- ✅ Functional requirements for mascota CRUD operations
- ✅ Non-functional requirements (performance, responsive design, accessibility)
- ✅ Data model structure
- ✅ Validation rules and error messages
- ❌ UI wireframes and user scenarios (deferred to UI spec)
- ❌ API contracts and persistence layer design (deferred to Design phase)
- ❌ Implementation details (architecture patterns covered in proposal)

---

## Functional Requirements

### User Access

**REQ-001: User Authentication**
- **Type:** Functional
- **Priority:** Critical
- **Description:** System must authenticate users via login with username/password and assign appropriate roles.
- **User Story:** As a veterinarian or receptionist, I want to log into the system with my credentials so that I can access role-specific features securely.
- **Acceptance Criteria:**
  - [ ] User provides valid username and password to authenticate
  - [ ] System assigns role (veterinario, recepcionista, administrador) based on user profile
  - [ ] Invalid credentials display error message "Credenciales inválidas"
  - [ ] Session persists until user logs out or token expires
- **Dependencies:** User Management Module (assumed to exist)
- **Notes:** Role definitions and permission mappings are outside this module's scope but are required dependencies.

**REQ-002: Role-Based Permissions**
- **Type:** Functional
- **Priority:** Critical
- **Description:** System must enforce role-based access control for mascota operations.
- **User Story:** As a system administrator, I want to restrict sensitive operations to authorized roles so that data integrity is maintained.
- **Acceptance Criteria:**
  - [ ] Veterinario role can create, edit, view, search, and soft delete mascotas
  - [ ] Recepcionista role can create, view, and search mascotas (no delete or edit)
  - [ ] Unauthorized actions display error message "No tiene permisos para esta operación"
  - [ ] Permission checks occur before any database operation
- **Dependencies:** REQ-001
- **Notes:** Permission enforcement happens in the use case layer, not UI. UI may hide unavailable actions for UX.

---

### CRUD Operations

**REQ-003: Create New Mascota (Alta)**
- **Type:** Functional
- **Priority:** Critical
- **Description:** System must allow authorized users to create a new mascota record with required and optional fields.
- **User Story:** As a receptionist, I want to register a new mascota when a client arrives with their pet so that the patient is in the system for future appointments.
- **Acceptance Criteria:**
  - [ ] User completes form with required fields: nombre, especie, sexo, propietarioId
  - [ ] User can optionally provide: raza, fechaNacimiento, peso, foto
  - [ ] System validates all input fields per validation rules (see Validation Rules section)
  - [ ] System auto-generates: id (UUID v4), fechaAlta (current timestamp), estado (true)
  - [ ] On success, system saves mascota to database and displays confirmation message "Mascota registrada exitosamente"
  - [ ] On validation error, system displays specific field errors without submitting
- **Dependencies:** REQ-013, REQ-016 (validation), REQ-017 (propietario selection)
- **Notes:** Photo upload mechanism is deferred to REQ-019. For MVP, fotoPath can be null.

**REQ-004: Edit Existing Mascota (Modificación)**
- **Type:** Functional
- **Priority:** High
- **Description:** System must allow authorized users to modify an existing mascota's information.
- **User Story:** As a veterinarian, I want to update a mascota's weight after a checkup so that medical records reflect current data.
- **Acceptance Criteria:**
  - [ ] User selects a mascota from the list and initiates edit mode
  - [ ] System pre-populates form with current mascota data
  - [ ] User modifies any editable fields (nombre, especie, raza, sexo, fechaNacimiento, peso, fotoPath)
  - [ ] System validates all modified fields per validation rules
  - [ ] On success, system updates mascota in database and displays "Mascota actualizada exitosamente"
  - [ ] On validation error, system displays specific field errors without submitting
- **Dependencies:** REQ-002 (permissions), REQ-006 (view to edit transition)
- **Notes:** propietarioId cannot be changed after creation (business rule). fechaAlta and id are immutable.

**REQ-005: Soft Delete Mascota (Baja Lógica)**
- **Type:** Functional
- **Priority:** High
- **Description:** System must allow authorized users to perform a soft delete on a mascota, marking it as inactive without physical deletion.
- **User Story:** As a veterinarian, I want to mark a deceased mascota as inactive so that it no longer appears in active searches but historical data is preserved.
- **Acceptance Criteria:**
  - [ ] User selects a mascota and initiates delete action
  - [ ] System prompts confirmation: "¿Está seguro de dar de baja a [nombre]?"
  - [ ] On confirm, system sets estado = false and fechaBaja = current timestamp
  - [ ] Mascota remains in database but is excluded from default list/search results
  - [ ] System displays "Mascota dada de baja exitosamente"
  - [ ] Soft deleted mascotas can be toggled back to active (REQ-009)
- **Dependencies:** REQ-002 (permissions), REQ-009 (reactivation)
- **Notes:** Physical deletion is never performed. Historical references (e.g., in medical records) must remain intact.

**REQ-006: View Mascota Details**
- **Type:** Functional
- **Priority:** High
- **Description:** System must display complete mascota information in a detail view.
- **User Story:** As a receptionist, I want to view all information about a mascota so that I can confirm patient identity before an appointment.
- **Acceptance Criteria:**
  - [ ] User selects a mascota from list, system displays detail view
  - [ ] Detail view shows all fields: id, nombre, especie, raza, sexo, fechaNacimiento, peso, foto, estado, fechaAlta, fechaBaja
  - [ ] Detail view includes propietario information: nombre completo, teléfono (REQ-018)
  - [ ] If fotoPath is null, system displays placeholder image
  - [ ] Detail view provides actions: Edit (if permitted), Delete (if permitted), Back to List
- **Dependencies:** REQ-018 (propietario integration), REQ-020 (photo display)
- **Notes:** Detail view is read-only. Edit action transitions to REQ-004 flow.

**REQ-007: List All Mascotas with Pagination**
- **Type:** Functional
- **Priority:** Critical
- **Description:** System must display a paginated list of all active mascotas.
- **User Story:** As a receptionist, I want to see all registered mascotas in a list so that I can quickly find a patient by scrolling or searching.
- **Acceptance Criteria:**
  - [ ] System displays active mascotas (estado = true) by default
  - [ ] List shows key fields per row: foto thumbnail, nombre, especie, raza, propietario nombre, edad calculada (if fechaNacimiento present)
  - [ ] List is paginated with configurable page size (default: 20 per page)
  - [ ] User can navigate between pages (First, Previous, Next, Last)
  - [ ] List updates in real-time when new mascota is created or existing one is modified
  - [ ] Empty list displays message "No hay mascotas registradas"
- **Dependencies:** REQ-008 (filter integration), REQ-010-012 (search integration)
- **Notes:** Pagination parameters (page size, current page) are stored in UI state, not persisted.

**REQ-008: Filter Mascotas by Propietario**
- **Type:** Functional
- **Priority:** High
- **Description:** System must allow users to filter the mascota list by propietario.
- **User Story:** As a veterinarian, I want to see all mascotas belonging to a specific owner so that I can review their entire patient portfolio.
- **Acceptance Criteria:**
  - [ ] User selects a propietario from a dropdown or autocomplete field
  - [ ] System filters list to show only mascotas with matching propietarioId
  - [ ] Filtered list maintains pagination and displays mascota count: "Mostrando [X] mascotas de [Propietario Nombre]"
  - [ ] User can clear filter to return to full list
  - [ ] Filter state persists during session but resets on page reload
- **Dependencies:** REQ-007 (list view), REQ-017 (propietario data access)
- **Notes:** Combines with search (REQ-010-012) using AND logic: filter AND search.

**REQ-009: Toggle Mascota Active/Inactive Status**
- **Type:** Functional
- **Priority:** Medium
- **Description:** System must allow authorized users to reactivate a soft-deleted mascota or mark an active one as inactive.
- **User Story:** As a veterinarian, I want to reactivate a mascota that was incorrectly marked as deceased so that it appears in active searches again.
- **Acceptance Criteria:**
  - [ ] User accesses a list of inactive mascotas (estado = false) via toggle or filter
  - [ ] User selects an inactive mascota and initiates "Reactivate" action
  - [ ] System sets estado = true and fechaBaja = null
  - [ ] Mascota reappears in default active list
  - [ ] System displays "Mascota reactivada exitosamente"
  - [ ] User can also deactivate an active mascota (equivalent to REQ-005)
- **Dependencies:** REQ-002 (permissions), REQ-005 (soft delete)
- **Notes:** Only veterinarios and administradores can toggle status.

---

### Search & Discovery

**REQ-010: Search Mascotas by Nombre (Partial Match)**
- **Type:** Functional
- **Priority:** High
- **Description:** System must allow users to search mascotas by nombre using partial case-insensitive matching.
- **User Story:** As a receptionist, I want to search for a mascota by typing part of its name so that I can quickly find the patient without scrolling.
- **Acceptance Criteria:**
  - [ ] User enters search term in search field (minimum 2 characters)
  - [ ] System performs case-insensitive partial match on nombre field (e.g., "max" matches "Max", "Maximus", "maxine")
  - [ ] Results display in real-time as user types (debounced by 300ms)
  - [ ] Search operates only on active mascotas by default (estado = true)
  - [ ] Empty results display "No se encontraron mascotas con ese nombre"
  - [ ] User can clear search to return to full list
- **Dependencies:** REQ-007 (list view)
- **Notes:** Search combines with filters (REQ-008) using AND logic. Performance target: < 1 second for 1000+ records.

**REQ-011: Search Mascotas by ID**
- **Type:** Functional
- **Priority:** Medium
- **Description:** System must allow users to search for a specific mascota by exact ID match.
- **User Story:** As a veterinarian, I want to search for a mascota by its unique ID so that I can access the correct patient when multiple mascotas have similar names.
- **Acceptance Criteria:**
  - [ ] User enters full or partial UUID in search field
  - [ ] System performs exact or prefix match on id field
  - [ ] If exact match found, system navigates directly to detail view (REQ-006)
  - [ ] If prefix match returns multiple results, system displays list with highlighted matching IDs
  - [ ] Invalid ID format displays "ID no válido"
- **Dependencies:** REQ-006 (detail view), REQ-007 (list view)
- **Notes:** ID search is case-insensitive. Typically used by advanced users or for troubleshooting.

**REQ-012: Search Mascotas by Propietario**
- **Type:** Functional
- **Priority:** High
- **Description:** System must allow users to search mascotas by propietario nombre or apellido.
- **User Story:** As a receptionist, I want to search for mascotas by the owner's last name so that I can quickly find all pets belonging to a client.
- **Acceptance Criteria:**
  - [ ] User enters propietario nombre or apellido in search field
  - [ ] System performs case-insensitive partial match on propietario nombre/apellido
  - [ ] Results display all mascotas associated with matching propietarios
  - [ ] Each result shows mascota details + propietario name
  - [ ] Empty results display "No se encontraron mascotas para ese propietario"
- **Dependencies:** REQ-017 (propietario data access)
- **Notes:** Requires JOIN between Mascotas and Propietarios tables. Search is broader than filter (REQ-008).

---

### Validation & Business Rules

**REQ-013: Validate Required Fields**
- **Type:** Functional
- **Priority:** Critical
- **Description:** System must enforce validation for required fields before creating or updating a mascota.
- **User Story:** As a veterinarian, I want the system to prevent saving incomplete mascota records so that data quality is maintained.
- **Acceptance Criteria:**
  - [ ] Required fields: nombre, especie, sexo, propietarioId
  - [ ] Attempting to submit form with missing required fields displays field-specific error: "[Campo] es requerido"
  - [ ] Submit button is disabled until all required fields are valid
  - [ ] Validation occurs in real-time (on blur) and on submit
  - [ ] Validation messages are displayed in Spanish adjacent to the invalid field
- **Dependencies:** None (foundational validation)
- **Notes:** Validation happens both client-side (UI) and server-side (use case layer) for security.

**REQ-014: Validate Peso (Positive Value)**
- **Type:** Functional
- **Priority:** High
- **Description:** System must validate that peso field, when provided, is a positive number within acceptable range.
- **User Story:** As a veterinarian, I want the system to reject invalid weight values so that medical data is accurate.
- **Acceptance Criteria:**
  - [ ] If peso is provided, it must be > 0
  - [ ] peso must be ≤ 999.99 kg (maximum constraint)
  - [ ] peso accepts up to 2 decimal places (e.g., 15.75)
  - [ ] Invalid peso displays error: "El peso debe ser positivo" or "Peso máximo: 999.99 kg"
  - [ ] peso is optional (can be null)
- **Dependencies:** REQ-013
- **Notes:** Business rule: peso is not required at registration but is critical for medical procedures. UI should encourage input.

**REQ-015: Validate Fecha de Nacimiento (Not Future)**
- **Type:** Functional
- **Priority:** High
- **Description:** System must validate that fechaNacimiento, when provided, is not in the future.
- **User Story:** As a receptionist, I want the system to reject future birth dates so that logical errors are prevented.
- **Acceptance Criteria:**
  - [ ] If fechaNacimiento is provided, it must be ≤ today's date
  - [ ] Future dates display error: "La fecha no puede ser futura"
  - [ ] fechaNacimiento is optional (can be null)
  - [ ] System calculates edad automatically based on fechaNacimiento for display purposes
- **Dependencies:** REQ-013
- **Notes:** Edge case: mascotas born today are valid. No lower bound check (some mascotas may live 20+ years).

**REQ-016: Validate Propietario Exists (Foreign Key Integrity)**
- **Type:** Functional
- **Priority:** Critical
- **Description:** System must validate that the selected propietarioId references an existing active propietario record.
- **User Story:** As a system administrator, I want to ensure every mascota is linked to a valid propietario so that data integrity is maintained.
- **Acceptance Criteria:**
  - [ ] System checks propietarioId against Propietarios table before saving
  - [ ] If propietario does not exist, display error: "Propietario no encontrado"
  - [ ] If propietario exists but is inactive (activo = false), display error: "El propietario seleccionado está inactivo"
  - [ ] Validation occurs on both create (REQ-003) and edit (REQ-004) operations
  - [ ] Foreign key constraint is enforced at database level
- **Dependencies:** REQ-017 (propietario selection), Propietarios Module
- **Notes:** This is a critical integrity check. System should not allow orphaned mascota records.

---

### Propietario Integration

**REQ-017: Select Propietario on Mascota Creation**
- **Type:** Functional
- **Priority:** Critical
- **Description:** System must provide a mechanism to select an existing propietario when creating a new mascota.
- **User Story:** As a receptionist, I want to search and select the pet owner from existing clients so that I can link the mascota to the correct propietario.
- **Acceptance Criteria:**
  - [ ] Form includes propietario selection field (dropdown, autocomplete, or search modal)
  - [ ] User can search propietarios by nombre, apellido, or DNI
  - [ ] Selected propietario displays full name and DNI for confirmation
  - [ ] If propietario does not exist, system provides "Create New Propietario" action (links to Propietarios module)
  - [ ] Selected propietarioId is validated per REQ-016 before saving
- **Dependencies:** REQ-016 (validation), Propietarios Module (must exist)
- **Notes:** Propietario creation is outside this module's scope but must be accessible from the mascota form. Consider modal or separate page.

**REQ-018: View Propietario Details from Mascota**
- **Type:** Functional
- **Priority:** Medium
- **Description:** System must display propietario information when viewing a mascota's details.
- **User Story:** As a veterinarian, I want to see the owner's contact information while viewing a mascota so that I can contact them without navigating away.
- **Acceptance Criteria:**
  - [ ] Mascota detail view (REQ-006) includes propietario section with: nombre completo, DNI, teléfono, email (if available)
  - [ ] Propietario section provides "View Full Profile" action that navigates to Propietarios module
  - [ ] If propietario data cannot be loaded, display "Información de propietario no disponible"
  - [ ] Propietario section is read-only (editing happens in Propietarios module)
- **Dependencies:** REQ-006 (detail view), Propietarios Module
- **Notes:** This is a read-only integration. Propietario data is fetched via JOIN or separate query.

---

### Photo Management

**REQ-019: Photo Upload Interface**
- **Type:** Functional
- **Priority:** Low
- **Description:** System must provide an interface to upload a mascota photo during creation or editing.
- **User Story:** As a receptionist, I want to upload a photo of the mascota so that staff can visually identify the patient.
- **Acceptance Criteria:**
  - [ ] Form includes photo upload field with "Choose File" button
  - [ ] User selects an image file (JPEG, PNG) from device storage
  - [ ] System validates file type and size (max 5 MB)
  - [ ] Invalid file displays error: "Formato no soportado" or "Archivo demasiado grande (máx 5MB)"
  - [ ] On successful upload, system stores file path in fotoPath field
  - [ ] Form displays thumbnail preview of uploaded photo
- **Dependencies:** None (isolated feature)
- **Notes:** File storage mechanism is deferred to Design phase (options: local storage, Firebase Storage, Supabase Storage). fotoPath can be null (photo is optional).

**REQ-020: Display Photo or Placeholder**
- **Type:** Functional
- **Priority:** Low
- **Description:** System must display the mascota's photo in list and detail views, or a placeholder if no photo exists.
- **User Story:** As a veterinarian, I want to see the mascota's photo in the patient list so that I can visually identify the patient quickly.
- **Acceptance Criteria:**
  - [ ] If fotoPath is not null, system loads and displays image from stored path
  - [ ] If fotoPath is null, system displays generic placeholder image (e.g., paw icon)
  - [ ] Images are displayed as thumbnails (e.g., 64x64px) in list view
  - [ ] Images are displayed larger (e.g., 200x200px) in detail view
  - [ ] If image fails to load, system displays placeholder instead
- **Dependencies:** REQ-019 (photo upload), REQ-006 (detail view), REQ-007 (list view)
- **Notes:** Placeholder asset must be included in project. Consider species-specific placeholders (dog icon, cat icon, etc.).

---

## Non-Functional Requirements

### Performance

**REQ-NFR-001: Page Load Time**
- **Type:** Non-Functional (Performance)
- **Priority:** High
- **Description:** Mascota list page must load within 3 seconds on standard broadband connection.
- **User Story:** As a receptionist, I want the mascota list to load quickly so that I don't waste time waiting during busy hours.
- **Acceptance Criteria:**
  - [ ] Initial page load (HTML, CSS, JS, first paint) completes in < 3 seconds on 10 Mbps connection
  - [ ] Subsequent navigations (SPA transitions) complete in < 1 second
  - [ ] Performance measured via Lighthouse score ≥ 80 for Performance metric
  - [ ] Tested on representative hardware: mid-range laptop (Intel i5, 8GB RAM)
- **Dependencies:** None
- **Notes:** Assumes SQLite database with < 10,000 records. Performance may degrade with larger datasets without optimization (indexing, lazy loading).

**REQ-NFR-002: Search Response Time**
- **Type:** Non-Functional (Performance)
- **Priority:** High
- **Description:** Search operations must return results within 1 second for databases up to 5,000 mascota records.
- **User Story:** As a receptionist, I want search results to appear instantly so that I can respond to clients quickly.
- **Acceptance Criteria:**
  - [ ] Nombre search (REQ-010) returns results in < 1 second for 5,000 records
  - [ ] ID search (REQ-011) returns results in < 500ms (indexed primary key)
  - [ ] Propietario search (REQ-012) returns results in < 1.5 seconds (includes JOIN)
  - [ ] Search queries are debounced by 300ms to reduce unnecessary database hits
- **Dependencies:** REQ-010, REQ-011, REQ-012
- **Notes:** Requires database indexes on nombre, propietarioId. Performance degrades gracefully beyond 5,000 records. Consider pagination for search results if needed.

**REQ-NFR-003: Form Validation Response Time**
- **Type:** Non-Functional (Performance)
- **Priority:** Medium
- **Description:** Form validation feedback must appear within 100ms of user input (on blur).
- **User Story:** As a veterinarian, I want immediate validation feedback so that I know if my input is correct without waiting.
- **Acceptance Criteria:**
  - [ ] Field-level validation (required, format, range) executes in < 100ms
  - [ ] Validation does not block UI thread (no visible lag)
  - [ ] Validation errors appear inline adjacent to the field
  - [ ] Submit validation (all fields) executes in < 200ms
- **Dependencies:** REQ-013, REQ-014, REQ-015, REQ-016
- **Notes:** Client-side validation only. Server-side validation may take longer but should return response in < 500ms.

---

### Responsive Design

**REQ-NFR-004: Desktop Support (≥1024px)**
- **Type:** Non-Functional (Responsive Design)
- **Priority:** Critical
- **Description:** Application must be fully functional and visually optimized for desktop screens (≥1024px width).
- **User Story:** As a receptionist using a desktop computer, I want the application to use available screen space efficiently so that I can see more information without scrolling.
- **Acceptance Criteria:**
  - [ ] Mascota list displays in table layout with multiple columns (foto, nombre, especie, raza, propietario, edad, actions)
  - [ ] Forms use multi-column layouts (e.g., 2 columns for fields)
  - [ ] Navigation is horizontal (sidebar or top navbar)
  - [ ] No horizontal scrolling required
  - [ ] All interactive elements are accessible via mouse and keyboard
- **Dependencies:** None
- **Notes:** Desktop is the primary use case for veterinary clinics. Optimize for this first.

**REQ-NFR-005: Tablet Support (768-1023px)**
- **Type:** Non-Functional (Responsive Design)
- **Priority:** High
- **Description:** Application must adapt layout for tablet screens (768-1023px width) without loss of functionality.
- **User Story:** As a veterinarian using a tablet during rounds, I want the application to work on my iPad so that I can update patient records on the go.
- **Acceptance Criteria:**
  - [ ] Mascota list may switch to card layout or reduce columns for readability
  - [ ] Forms maintain usability with adjusted spacing and font sizes
  - [ ] Navigation may collapse to hamburger menu or bottom tab bar
  - [ ] Touch targets meet minimum size requirements (REQ-NFR-007)
  - [ ] All features available on desktop are accessible on tablet
- **Dependencies:** REQ-NFR-007 (touch targets)
- **Notes:** Test on iPad Pro (1024x768) and iPad Mini (768x1024) orientations.

**REQ-NFR-006: Mobile Support (<768px)**
- **Type:** Non-Functional (Responsive Design)
- **Priority:** Medium
- **Description:** Application must adapt layout for mobile screens (<768px width) with core functionality accessible.
- **User Story:** As a receptionist on break, I want to check mascota information on my phone so that I can answer client calls remotely.
- **Acceptance Criteria:**
  - [ ] Mascota list switches to card layout (one card per mascota)
  - [ ] Forms stack fields vertically (single column)
  - [ ] Navigation uses bottom tab bar or hamburger menu
  - [ ] Search bar is prominent and easy to access
  - [ ] Core features (list, search, view details) are fully functional
  - [ ] Complex forms (create/edit) may have reduced usability but remain functional
- **Dependencies:** REQ-NFR-007 (touch targets)
- **Notes:** Mobile is a secondary use case. Full CRUD on mobile may be cumbersome but must work. Consider mobile-optimized shortcuts.

**REQ-NFR-007: Touch-Friendly Controls**
- **Type:** Non-Functional (Responsive Design)
- **Priority:** High
- **Description:** All interactive elements must meet minimum touch target size of 44x44pt on touch devices.
- **User Story:** As a veterinarian using a tablet, I want buttons to be large enough so that I don't accidentally tap the wrong control.
- **Acceptance Criteria:**
  - [ ] Buttons, links, and form fields have minimum tap target of 44x44pt
  - [ ] Spacing between adjacent tap targets is ≥ 8pt
  - [ ] Touch interactions provide visual feedback (ripple, highlight)
  - [ ] Gestures (swipe to delete, pinch to zoom images) are optional enhancements
- **Dependencies:** None
- **Notes:** Follows Apple Human Interface Guidelines and Material Design standards.

**REQ-NFR-008: Keyboard Navigation Support**
- **Type:** Non-Functional (Responsive Design)
- **Priority:** Medium
- **Description:** Application must support full keyboard navigation (tab, arrow keys, shortcuts) on desktop.
- **User Story:** As a power user, I want to navigate the application with keyboard shortcuts so that I can work faster without using the mouse.
- **Acceptance Criteria:**
  - [ ] Tab key cycles through all interactive elements in logical order
  - [ ] Enter key activates buttons and submits forms
  - [ ] Escape key closes modals and cancels actions
  - [ ] Arrow keys navigate lists and dropdowns
  - [ ] Focus indicators are clearly visible on all elements
- **Dependencies:** REQ-NFR-011 (accessibility)
- **Notes:** Keyboard navigation is also an accessibility requirement for users who cannot use a mouse.

---

### Accessibility

**REQ-NFR-009: WCAG 2.1 Level AA Compliance**
- **Type:** Non-Functional (Accessibility)
- **Priority:** High
- **Description:** Application must comply with WCAG 2.1 Level AA accessibility standards.
- **User Story:** As a veterinarian with visual impairment, I want the application to be accessible so that I can perform my job independently.
- **Acceptance Criteria:**
  - [ ] All images have descriptive alt text
  - [ ] Color contrast ratios meet WCAG AA standards (4.5:1 for normal text, 3:1 for large text)
  - [ ] Forms have properly associated labels and error messages
  - [ ] Focus indicators are visible and have 3:1 contrast ratio
  - [ ] No information is conveyed by color alone
  - [ ] Application passes automated accessibility audits (Lighthouse, axe DevTools)
- **Dependencies:** REQ-NFR-010, REQ-NFR-011
- **Notes:** Level AAA is aspirational but not required for MVP. Focus on AA compliance for now.

**REQ-NFR-010: Screen Reader Compatibility**
- **Type:** Non-Functional (Accessibility)
- **Priority:** High
- **Description:** Application must be fully navigable and usable with screen readers (NVDA, JAWS, VoiceOver).
- **User Story:** As a veterinarian who is blind, I want to use a screen reader to navigate the application so that I can access patient information independently.
- **Acceptance Criteria:**
  - [ ] All interactive elements have descriptive accessible names
  - [ ] Form fields announce labels, instructions, and error messages
  - [ ] Lists announce item count and position ("Item 3 of 20")
  - [ ] Dynamic content updates (search results, validation errors) are announced via ARIA live regions
  - [ ] Navigation landmarks (header, main, nav) are properly defined
- **Dependencies:** REQ-NFR-009
- **Notes:** Test with at least two screen readers (NVDA on Windows, VoiceOver on macOS). Document known issues.

**REQ-NFR-011: Keyboard-Only Navigation**
- **Type:** Non-Functional (Accessibility)
- **Priority:** High
- **Description:** All application features must be accessible using keyboard only, without requiring a mouse.
- **User Story:** As a veterinarian with mobility impairment, I want to navigate the application using only the keyboard so that I can work without a mouse.
- **Acceptance Criteria:**
  - [ ] User can complete all CRUD operations (create, edit, delete, search) using keyboard
  - [ ] User can navigate between pages and sections using Tab and Shift+Tab
  - [ ] User can interact with dropdowns, modals, and dialogs using keyboard
  - [ ] Focus is managed correctly (no focus traps, focus returns to logical position after modal close)
  - [ ] Keyboard shortcuts are discoverable (documented in help section)
- **Dependencies:** REQ-NFR-008 (keyboard navigation)
- **Notes:** This overlaps with REQ-NFR-008 but emphasizes accessibility as a requirement, not just a feature.

---

### Browser Compatibility

**REQ-NFR-012: Chrome/Edge Compatibility**
- **Type:** Non-Functional (Browser Compatibility)
- **Priority:** Critical
- **Description:** Application must be fully functional and visually consistent on Chrome and Edge (last 2 major versions).
- **User Story:** As a receptionist using Chrome, I want the application to work reliably so that I can serve clients without technical issues.
- **Acceptance Criteria:**
  - [ ] All features work on Chrome versions N and N-1 (where N is current stable)
  - [ ] All features work on Edge versions N and N-1 (Chromium-based)
  - [ ] Visual layout is consistent with design specifications
  - [ ] No console errors or warnings that affect functionality
  - [ ] Performance meets targets (REQ-NFR-001, REQ-NFR-002)
- **Dependencies:** None
- **Notes:** Chrome and Edge share Chromium engine, so compatibility is usually aligned. Test on both to confirm.

**REQ-NFR-013: Firefox Compatibility**
- **Type:** Non-Functional (Browser Compatibility)
- **Priority:** High
- **Description:** Application must be fully functional and visually consistent on Firefox (last 2 major versions).
- **User Story:** As a veterinarian using Firefox, I want the application to work without issues so that I don't have to switch browsers.
- **Acceptance Criteria:**
  - [ ] All features work on Firefox versions N and N-1
  - [ ] Visual layout is consistent with design specifications (accounting for minor rendering differences)
  - [ ] No console errors or warnings that affect functionality
  - [ ] Performance is comparable to Chrome (within 10% variance)
- **Dependencies:** None
- **Notes:** Firefox uses Gecko engine. Test for CSS compatibility issues (flexbox, grid, custom properties).

**REQ-NFR-014: Safari Compatibility**
- **Type:** Non-Functional (Browser Compatibility)
- **Priority:** High
- **Description:** Application must be fully functional and visually consistent on Safari (last 2 major versions).
- **User Story:** As a veterinarian using a MacBook, I want the application to work in Safari so that I can use my preferred browser.
- **Acceptance Criteria:**
  - [ ] All features work on Safari versions N and N-1 (macOS and iOS)
  - [ ] Visual layout is consistent with design specifications
  - [ ] No console errors or warnings that affect functionality
  - [ ] Date pickers, file uploads, and form inputs work correctly (Safari has unique input behaviors)
- **Dependencies:** None
- **Notes:** Safari uses WebKit engine. Test date/time inputs (Safari uses native pickers). Test on both macOS and iOS Safari.

---

### Data & Security

**REQ-NFR-015: HTTPS Communication Only**
- **Type:** Non-Functional (Security)
- **Priority:** Critical
- **Description:** All network communication must occur over HTTPS with valid SSL/TLS certificates.
- **User Story:** As a system administrator, I want all data transmissions to be encrypted so that patient information is protected from interception.
- **Acceptance Criteria:**
  - [ ] Application is served over HTTPS (no HTTP fallback)
  - [ ] SSL/TLS certificate is valid and not expired
  - [ ] Mixed content warnings are eliminated (all resources load over HTTPS)
  - [ ] Application enforces HTTPS redirects if accessed via HTTP
  - [ ] Security headers are configured (HSTS, X-Frame-Options, CSP)
- **Dependencies:** None (infrastructure requirement)
- **Notes:** This is a deployment requirement, not a code requirement. Ensure hosting provider supports HTTPS. For local development, self-signed certificates are acceptable.

---

## Data Model

### Mascota Entity (Dart/Drift Structure)

The Mascota entity represents a patient (pet) in the veterinary system. It is the core entity of this module.

```dart
import 'package:drift/drift.dart';

/// Mascota database table definition (Drift)
@DataClassName('MascotaData')
class Mascotas extends Table {
  /// Primary key: UUID v4 generated on client
  TextColumn get id => text()
      .withLength(min: 36, max: 36)
      .customConstraint('PRIMARY KEY')();

  /// Mascota name (required)
  TextColumn get nombre => text()
      .withLength(min: 1, max: 50)
      .customConstraint('NOT NULL')();

  /// Species: perro, gato, ave, roedor, exotico, otro (required)
  TextColumn get especie => text()
      .customConstraint('NOT NULL CHECK (especie IN ("perro", "gato", "ave", "roedor", "exotico", "otro"))')();

  /// Breed (optional)
  TextColumn get raza => text()
      .withLength(max: 50)
      .nullable()();

  /// Sex: macho, hembra, desconocido (required)
  TextColumn get sexo => text()
      .customConstraint('NOT NULL CHECK (sexo IN ("macho", "hembra", "desconocido"))')();

  /// Birth date (optional, must be <= today)
  DateTimeColumn get fechaNacimiento => dateTime()
      .nullable()();

  /// Weight in kg (optional, must be > 0, max 999.99)
  RealColumn get peso => real()
      .nullable()
      .check(peso.isBiggerThanValue(0) & peso.isSmallerOrEqualValue(999.99))();

  /// Photo file path (optional, deferred to implementation)
  TextColumn get fotoPath => text()
      .nullable()();

  /// Foreign key to Propietarios table (required)
  TextColumn get propietarioId => text()
      .withLength(min: 36, max: 36)
      .customConstraint('NOT NULL REFERENCES propietarios(id) ON DELETE RESTRICT')();

  /// Active status: true = active, false = soft deleted (required)
  BoolColumn get estado => boolean()
      .withDefault(const Constant(true))
      .customConstraint('NOT NULL')();

  /// Registration date (auto-generated on create)
  DateTimeColumn get fechaAlta => dateTime()
      .withDefault(currentDateAndTime)
      .customConstraint('NOT NULL')();

  /// Soft delete date (null if active, set on soft delete)
  DateTimeColumn get fechaBaja => dateTime()
      .nullable()();
}

/// Domain entity (Clean Architecture)
class Mascota {
  final String id;
  final String nombre;
  final Especie especie;
  final String? raza;
  final Sexo sexo;
  final DateTime? fechaNacimiento;
  final double? peso;
  final String? fotoPath;
  final String propietarioId;
  final bool estado;
  final DateTime fechaAlta;
  final DateTime? fechaBaja;

  const Mascota({
    required this.id,
    required this.nombre,
    required this.especie,
    this.raza,
    required this.sexo,
    this.fechaNacimiento,
    this.peso,
    this.fotoPath,
    required this.propietarioId,
    required this.estado,
    required this.fechaAlta,
    this.fechaBaja,
  });

  /// Calculate age in years (null if fechaNacimiento is null)
  int? get edad {
    if (fechaNacimiento == null) return null;
    final now = DateTime.now();
    int age = now.year - fechaNacimiento!.year;
    if (now.month < fechaNacimiento!.month ||
        (now.month == fechaNacimiento!.month && now.day < fechaNacimiento!.day)) {
      age--;
    }
    return age;
  }

  /// Human-readable age string (e.g., "3 años", "6 meses")
  String? get edadDisplay {
    if (fechaNacimiento == null) return null;
    final edad = this.edad!;
    if (edad >= 1) return '$edad año${edad > 1 ? 's' : ''}';
    
    final now = DateTime.now();
    final months = (now.year - fechaNacimiento!.year) * 12 + now.month - fechaNacimiento!.month;
    return '$months mes${months > 1 ? 'es' : ''}';
  }
}

/// Especie enum
enum Especie {
  perro('Perro'),
  gato('Gato'),
  ave('Ave'),
  roedor('Roedor'),
  exotico('Exótico'),
  otro('Otro');

  final String displayName;
  const Especie(this.displayName);
}

/// Sexo enum
enum Sexo {
  macho('Macho'),
  hembra('Hembra'),
  desconocido('Desconocido');

  final String displayName;
  const Sexo(this.displayName);
}
```

**Indexes (for performance):**
```dart
@TableIndex(name: 'idx_mascotas_propietario', columns: {#propietarioId})
@TableIndex(name: 'idx_mascotas_nombre', columns: {#nombre})
@TableIndex(name: 'idx_mascotas_estado', columns: {#estado})
```

---

### Propietario Entity (Interface Contract)

The Propietario entity is NOT implemented in this module but must be available as a dependency. This is the expected interface contract.

```dart
/// Propietario domain entity (expected from Propietarios module)
class Propietario {
  final String id;              // UUID v4, PK
  final String nombre;          // First name
  final String apellido;        // Last name
  final String dni;             // National ID (unique)
  final String telefono;        // Phone number
  final String? email;          // Email (optional)
  final String? direccion;      // Address (optional)
  final bool activo;            // Active status

  const Propietario({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.dni,
    required this.telefono,
    this.email,
    this.direccion,
    required this.activo,
  });

  /// Full name for display
  String get nombreCompleto => '$nombre $apellido';
}
```

**Integration Points:**
- Mascota form must provide propietario selection (REQ-017)
- Mascota detail view must display propietario information (REQ-018)
- Foreign key constraint ensures referential integrity (REQ-016)

---

## Validation Rules

| Field | Constraint | Validation Rule | Error Message (Spanish) | Validated In |
|-------|------------|-----------------|-------------------------|--------------|
| **id** | Required | Auto-generated UUID v4 on client | N/A | Domain layer |
| **nombre** | Required | Not empty after trim | "Nombre es requerido" | UI + Use Case |
| **nombre** | Max length | Length ≤ 50 characters | "Máximo 50 caracteres" | UI + Use Case |
| **especie** | Required | Must be one of: perro, gato, ave, roedor, exotico, otro | "Especie es requerida" | UI + Use Case |
| **raza** | Optional | If provided, length ≤ 50 characters | "Máximo 50 caracteres" | UI + Use Case |
| **sexo** | Required | Must be one of: macho, hembra, desconocido | "Sexo es requerido" | UI + Use Case |
| **fechaNacimiento** | Optional | If provided, must be ≤ DateTime.now() | "La fecha no puede ser futura" | UI + Use Case |
| **peso** | Optional | If provided, must be > 0 | "El peso debe ser positivo" | UI + Use Case |
| **peso** | Optional | If provided, must be ≤ 999.99 | "Peso máximo: 999.99 kg" | UI + Use Case |
| **peso** | Optional | If provided, up to 2 decimal places | "Peso inválido (máx 2 decimales)" | UI + Use Case |
| **fotoPath** | Optional | If provided, must be valid file path or URL | "Ruta de foto inválida" | Use Case |
| **propietarioId** | Required | Must be valid UUID v4 format | "Propietario es requerido" | UI + Use Case |
| **propietarioId** | Required | Must reference existing propietario.id | "Propietario no encontrado" | Use Case + DB |
| **propietarioId** | Required | Referenced propietario must have activo = true | "El propietario seleccionado está inactivo" | Use Case |
| **estado** | Required | Must be boolean (true/false) | N/A | Domain layer |
| **fechaAlta** | Required | Auto-generated DateTime.now() on create | N/A | Domain layer |
| **fechaBaja** | Optional | Set to DateTime.now() on soft delete | N/A | Use Case |

**Validation Layers:**
- **UI Layer:** Client-side validation for immediate feedback (required, format, range)
- **Use Case Layer:** Business rule validation (foreign key exists, cross-field logic)
- **Database Layer:** Schema constraints (NOT NULL, CHECK, FOREIGN KEY) as final safeguard

**Notes:**
- All string fields are trimmed before validation
- Validation errors accumulate and are displayed together (don't fail on first error)
- Validation messages are displayed in Spanish (application locale)
- Database constraints prevent invalid data even if client-side validation is bypassed

---

## Requirements Summary

**Total Requirements: 35**

| Category | Count | IDs |
|----------|-------|-----|
| **Functional Requirements** | **20** | REQ-001 to REQ-020 |
| User Access | 2 | REQ-001, REQ-002 |
| CRUD Operations | 7 | REQ-003 to REQ-009 |
| Search & Discovery | 3 | REQ-010 to REQ-012 |
| Validation & Business Rules | 4 | REQ-013 to REQ-016 |
| Propietario Integration | 2 | REQ-017, REQ-018 |
| Photo Management | 2 | REQ-019, REQ-020 |
| **Non-Functional Requirements** | **15** | REQ-NFR-001 to REQ-NFR-015 |
| Performance | 3 | REQ-NFR-001 to REQ-NFR-003 |
| Responsive Design | 5 | REQ-NFR-004 to REQ-NFR-008 |
| Accessibility | 3 | REQ-NFR-009 to REQ-NFR-011 |
| Browser Compatibility | 3 | REQ-NFR-012 to REQ-NFR-014 |
| Data & Security | 1 | REQ-NFR-015 |

**Requirement Priority Breakdown:**
- Critical: 12 (REQ-001, REQ-002, REQ-003, REQ-007, REQ-013, REQ-016, REQ-017, REQ-NFR-004, REQ-NFR-012, REQ-NFR-015)
- High: 12 (REQ-004, REQ-005, REQ-006, REQ-008, REQ-010, REQ-012, REQ-014, REQ-015, REQ-NFR-001, REQ-NFR-002, REQ-NFR-005, REQ-NFR-007, REQ-NFR-009, REQ-NFR-010, REQ-NFR-011, REQ-NFR-013, REQ-NFR-014)
- Medium: 7 (REQ-009, REQ-011, REQ-018, REQ-NFR-003, REQ-NFR-006, REQ-NFR-008)
- Low: 2 (REQ-019, REQ-020)

---

## Next Steps

This requirements document defines **WHAT** the system must do. The following documents will define **HOW**:

1. **Technical Design (Part 2):** Drift schema implementation, repository interfaces, use case definitions, persistence layer architecture
2. **UI Specification (Part 3):** User scenarios (given/when/then), screen wireframes, responsive layouts, component hierarchy, navigation flows
3. **Task Breakdown:** Implementation tasks derived from requirements, design, and UI specs

**Dependencies Requiring Clarification:**
- Propietarios module: Must be implemented first or in parallel. Mascota module cannot function without propietario data.
- Photo storage mechanism: Decision needed on storage backend (local, Firebase, Supabase) before implementing REQ-019.
- Authentication/authorization: User Management Module must provide roles and permissions for REQ-001, REQ-002.

**Deferred Items (Out of Scope for MVP):**
- Mascota medical history integration (separate module)
- Appointment scheduling integration (separate module)
- Vaccination tracking (separate module)
- Multi-tenant support (single clinic for MVP)
- Audit logging (who created/modified records)
- Data export/import (CSV, PDF)
- Advanced search filters (age range, species, multiple criteria)

---

**End of Requirements Specification**
