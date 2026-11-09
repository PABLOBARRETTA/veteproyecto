# Design: Gestión de Pacientes (Mascotas) - UI Layer

**Change:** gestion-pacientes-mascotas  
**Phase:** Design - Part 2 (Presentation Layer)  
**Date:** 2026-06-08  
**Status:** DRAFT  
**Author:** sdd-design agent  
**Previous Phase:** Design-Persistence completed, Spec requirements completed

---

## Executive Summary

This document defines the technical design for the **presentation layer** (UI) of the Mascota module, focusing on responsive web layouts, user interaction scenarios, state management with Riverpod, and integration with the domain/data layers. The design prioritizes **mobile-first responsive design**, **accessibility**, and **user-centered workflows** that minimize cognitive load for veterinarians and receptionists.

**Key Design Decisions:**
- **Responsive breakpoints**: 3 layouts (mobile <768px, tablet 768-1023px, desktop ≥1024px)
- **GoRouter** for declarative navigation with type-safe routes
- **Riverpod 2.x** providers for state management and dependency injection
- **Reactive Forms** for complex form validation with real-time feedback
- **Optimistic UI updates** for perceived performance
- **Debounced search** to reduce database queries
- **Lazy-loaded dropdowns** for propietario selection

**Scope:** This design covers ONLY the presentation layer architecture. Widget implementations, theme configuration, and specific UI component code are deferred to the tasks phase.

---

## Architecture Overview

### Presentation Layer Responsibilities

```
┌────────────────────────────────────────────────────────────┐
│                     Presentation Layer                     │
│                                                            │
│  ┌──────────────────────────────────────────────────┐    │
│  │              UI Components (Screens)              │    │
│  │  - MascotasListPage                               │    │
│  │  - MascotaDetailPage                              │    │
│  │  - MascotaFormPage                                │    │
│  └──────────────────────────────────────────────────┘    │
│                           │                                │
│                           │ Uses                           │
│                           ▼                                │
│  ┌──────────────────────────────────────────────────┐    │
│  │           ConsumerWidget / HookConsumerWidget     │    │
│  │        (watches Riverpod providers)               │    │
│  └──────────────────────────────────────────────────┘    │
│                           │                                │
│                           │ Watches                        │
│                           ▼                                │
│  ┌──────────────────────────────────────────────────┐    │
│  │              Riverpod Providers                   │    │
│  │  - mascotasListProvider (stream)                  │    │
│  │  - mascotaDetailProvider (future, family)         │    │
│  │  - mascotaFormControllerProvider (notifier)       │    │
│  │  - searchQueryProvider (state)                    │    │
│  │  - propietarioFilterProvider (state)              │    │
│  └──────────────────────────────────────────────────┘    │
│                           │                                │
│                           │ Depends on                     │
│                           ▼                                │
│  ┌──────────────────────────────────────────────────┐    │
│  │        Domain Layer (Use Cases / Repository)      │    │
│  └──────────────────────────────────────────────────┘    │
└────────────────────────────────────────────────────────────┘
```

**This layer handles:**
- User interactions (tap, scroll, form input)
- State management (loading, error, data states)
- Navigation between screens
- Form validation and submission
- Optimistic UI updates
- Error display and user feedback

**This layer does NOT:**
- Execute business logic (delegated to use cases)
- Directly access database (delegated to repositories)
- Make architectural decisions (those are in domain layer)

---

## Responsive Design Strategy

### Breakpoint Definitions

```dart
// lib/core/ui/responsive_breakpoints.dart

class Breakpoints {
  static const double mobile = 768;    // Mobile: 0-767px
  static const double tablet = 1024;   // Tablet: 768-1023px
                                       // Desktop: ≥1024px
  
  static bool isMobile(BuildContext context) => 
      MediaQuery.of(context).size.width < mobile;
  
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= mobile && width < tablet;
  }
  
  static bool isDesktop(BuildContext context) => 
      MediaQuery.of(context).size.width >= tablet;
}
```

### Responsive Layout Philosophy

1. **Mobile-First Development**: Design for smallest screen first, progressively enhance for larger screens
2. **Content Priority**: Most critical information always visible, secondary info hidden in expandable sections on mobile
3. **Touch Targets**: Minimum 44x44px tap targets on mobile
4. **Adaptive Layouts**: Table → Card grid → Scrollable cards as screen size decreases
5. **Navigation Adaptation**: Bottom nav on mobile, side drawer on tablet, top nav bar on desktop

---

## Screen Layouts

### Screen 1: Mascotas List Page

**Route:** `/mascotas`  
**Purpose:** Primary landing page for mascota management. Displays searchable, filterable list with CRUD actions.

#### Desktop Layout (≥1024px)

```
┌────────────────────────────────────────────────────────────────┐
│ ┌────────────────────────────────────────────────────────────┐ │
│ │ AppBar: [🏥 VeteProyecto] [Inicio] [Mascotas] [Citas]      │ │
│ │         [Historia] [Usuarios]          [👤 Juan Vet ▼]     │ │
│ └────────────────────────────────────────────────────────────┘ │
├────────────────────────────────────────────────────────────────┤
│ Breadcrumbs: Inicio > Mascotas                                 │
├────────────────────────────────────────────────────────────────┤
│                                                                │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ Gestión de Mascotas                          Total: 45   │ │
│ └──────────────────────────────────────────────────────────┘ │
│                                                                │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ [🔍 Buscar por nombre...]  [Propietario: Todos ▼]       │ │
│ │ [☑ Solo Activas]           [+ Nueva Mascota] (Primary)  │ │
│ └──────────────────────────────────────────────────────────┘ │
│                                                                │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ Data Table                                                │ │
│ │ ┌────────┬──────────┬──────────┬──────┬────────────────┐ │ │
│ │ │ Foto   │ Nombre   │ Especie  │ Sexo │ Propietario  │A││ │
│ │ ├────────┼──────────┼──────────┼──────┼────────────────┼─┤ │
│ │ │ 🐕 (40)│ Max      │ Perro    │ M    │ Juan Pérez   │👁││ │
│ │ │ px     │ Golden R │          │      │              │✏││ │
│ │ │        │ 25.5 kg  │          │      │              │🗑││ │
│ │ ├────────┼──────────┼──────────┼──────┼────────────────┼─┤ │
│ │ │ 🐈     │ Luna     │ Gato     │ H    │ María López  │👁││ │
│ │ │        │ Siamés   │          │      │              │✏││ │
│ │ │        │ 4.2 kg   │          │      │              │🗑││ │
│ │ ├────────┼──────────┼──────────┼──────┼────────────────┼─┤ │
│ │ │ 🦜     │ Kiwi     │ Ave      │ M    │ Pedro Sánchez│👁││ │
│ │ │        │ Loro     │          │      │              │✏││ │
│ │ │        │ 0.35 kg  │          │      │              │🗑││ │
│ │ └────────┴──────────┴──────────┴──────┴────────────────┴─┘ │
│ └──────────────────────────────────────────────────────────┘ │
│                                                                │
│ Mostrando 1-10 de 45                   [< 1 2 3 4 5 >]        │
└────────────────────────────────────────────────────────────────┘
```

**Components:**
- **AppBar**: Material AppBar with navigation tabs and user menu
- **Breadcrumbs**: NavigationBreadcrumbs widget (reusable)
- **Search Bar**: TextField with debounce (300ms), clear button
- **Propietario Filter**: DropdownButton with lazy-loaded options
- **Active Toggle**: Checkbox with label "Solo Activas" (default checked)
- **Nueva Mascota Button**: ElevatedButton (primary color)
- **Data Table**: DataTable widget with sortable columns
- **Action Buttons**: IconButtons (view 👁, edit ✏, delete 🗑) with tooltips
- **Pagination**: Custom PaginationControls widget

**State Requirements:**
```dart
- List<Mascota> mascotas (stream from provider)
- bool isLoading
- String searchQuery
- String? propietarioFilter
- bool showInactive
- int currentPage
- int totalPages
- String? errorMessage
```

#### Tablet Layout (768-1023px)

```
┌────────────────────────────────────────────────────┐
│ [☰ Menu] Mascotas                          [+]     │
├────────────────────────────────────────────────────┤
│ [🔍 Buscar...]                  [Filtros ▼]        │
│ [☑ Solo Activas]                                   │
├────────────────────────────────────────────────────┤
│ Grid Layout (2 columns)                            │
│ ┌───────────────────┐  ┌───────────────────┐      │
│ │ 🐕 Max            │  │ 🐈 Luna           │      │
│ │ Perro | Golden R  │  │ Gato | Siamés     │      │
│ │ Macho | 25.5 kg   │  │ Hembra | 4.2 kg   │      │
│ │ 👤 Juan Pérez     │  │ 👤 María López    │      │
│ │ [Ver] [Editar]    │  │ [Ver] [Editar]    │      │
│ └───────────────────┘  └───────────────────┘      │
│ ┌───────────────────┐  ┌───────────────────┐      │
│ │ 🦜 Kiwi           │  │ 🐶 Milo           │      │
│ │ Ave | Loro        │  │ Perro | Beagle    │      │
│ │ Macho | 0.35 kg   │  │ Macho | 12 kg     │      │
│ │ 👤 Pedro Sánchez  │  │ 👤 Ana Torres     │      │
│ │ [Ver] [Editar]    │  │ [Ver] [Editar]    │      │
│ └───────────────────┘  └───────────────────┘      │
├────────────────────────────────────────────────────┤
│          [< Anterior] [1] [2] [3] [Siguiente >]   │
└────────────────────────────────────────────────────┘
```

**Adaptation Strategy:**
- Replace DataTable with GridView (2 columns)
- Each mascota becomes a Card with condensed info
- Actions reduced to [Ver] [Editar] (delete moved to detail page)
- Filters collapsed into dropdown menu

#### Mobile Layout (<768px)

```
┌──────────────────────────┐
│ ☰  Mascotas         [+]  │ ← AppBar compact
├──────────────────────────┤
│ [🔍 Buscar nombre...]    │ ← SearchBar full width
│ [Filtro ▼] [☑ Activas]  │ ← Inline filters
├──────────────────────────┤
│ ┌──────────────────────┐ │
│ │ 🐕 Max               │ │
│ │ Perro | Golden R.    │ │
│ │ Macho | 25.5 kg      │ │
│ │ 👤 Juan Pérez        │ │
│ │ [Ver] [Editar]       │ │
│ └──────────────────────┘ │
│ ┌──────────────────────┐ │
│ │ 🐈 Luna              │ │
│ │ Gato | Siamés        │ │
│ │ Hembra | 4.2 kg      │ │
│ │ 👤 María López       │ │
│ │ [Ver] [Editar]       │ │
│ └──────────────────────┘ │
│ ┌──────────────────────┐ │
│ │ 🦜 Kiwi              │ │
│ │ Ave | Loro           │ │
│ │ Macho | 0.35 kg      │ │
│ │ 👤 Pedro Sánchez     │ │
│ │ [Ver] [Editar]       │ │
│ └──────────────────────┘ │
│                          │
│ [Cargar más...] (10/45)  │ ← Infinite scroll
└──────────────────────────┘
```

**Adaptation Strategy:**
- ListView with vertical scroll (no pagination, infinite scroll)
- Compact cards with essential info only
- FAB (Floating Action Button) for "Nueva Mascota"
- Bottom navigation bar for module switching

---

### Screen 2: Mascota Detail Page

**Route:** `/mascotas/:id`  
**Purpose:** View comprehensive details of a single mascota with navigation to edit/delete.

#### Desktop Layout (≥1024px)

```
┌────────────────────────────────────────────────────────────────┐
│ AppBar: [VeteProyecto]                      [👤 Juan Vet ▼]    │
├────────────────────────────────────────────────────────────────┤
│ Breadcrumbs: Inicio > Mascotas > Max                           │
├────────────────────────────────────────────────────────────────┤
│                                                                │
│ ┌─────────────────────────────────────────────────────────┐   │
│ │                      Ficha de Paciente                   │   │
│ └─────────────────────────────────────────────────────────┘   │
│                                                                │
│ ┌──────────────┐  ┌───────────────────────────────────────┐  │
│ │              │  │ Max                                    │  │
│ │     Foto     │  │ Perro | Golden Retriever               │  │
│ │   200x200    │  │ Macho | 25.5 kg                       │  │
│ │  (Avatar)    │  │ Edad: 6 años 3 meses                  │  │
│ │              │  │ Estado: 🟢 Activa                     │  │
│ └──────────────┘  │ Fecha Alta: 15/01/2020                │  │
│                   └───────────────────────────────────────┘  │
│                                                                │
│ ┌─────────────────────────────────────────────────────────┐   │
│ │ 👤 Propietario                                           │   │
│ │ ────────────────────────────────────────────────────────│   │
│ │ Nombre: Juan Pérez                                      │   │
│ │ DNI: 12345678                                           │   │
│ │ 📞 Teléfono: +54 9 11 1234-5678                         │   │
│ │ ✉ Email: juan.perez@example.com                        │   │
│ │ 📍 Dirección: Av. Rivadavia 1234, CABA                  │   │
│ └─────────────────────────────────────────────────────────┘   │
│                                                                │
│ ┌─────────────────────────────────────────────────────────┐   │
│ │ 📋 Historial de Atención                                 │   │
│ │ ────────────────────────────────────────────────────────│   │
│ │ [Próximamente disponible - Módulo Historia Clínica]     │   │
│ └─────────────────────────────────────────────────────────┘   │
│                                                                │
│ ┌─────────────────────────────────────────────────────────┐   │
│ │ Acciones                                                 │   │
│ │ [✏ Editar Mascota]  [🗑 Dar de Baja]  [← Volver]       │   │
│ └─────────────────────────────────────────────────────────┘   │
└────────────────────────────────────────────────────────────────┘
```

**Components:**
- **Photo Widget**: CircleAvatar (200x200) with placeholder if null
- **Info Cards**: Separated Card widgets for Mascota, Propietario, Historial
- **Status Indicator**: Badge with color (🟢 green = active, 🔴 red = inactive)
- **Age Calculation**: Computed from fechaNacimiento (e.g., "6 años 3 meses")
- **Action Buttons**: OutlinedButton for Edit, TextButton for Delete, BackButton

**State Requirements:**
```dart
- Mascota mascota (future from provider)
- Propietario propietario (joined data)
- bool isLoading
- String? errorMessage
- bool showDeleteConfirmation
```

#### Mobile Layout (<768px)

```
┌──────────────────────────┐
│ ← Max              [⋮]   │ ← AppBar with back + menu
├──────────────────────────┤
│                          │
│ ┌──────────────────────┐ │
│ │                      │ │
│ │    Avatar 120x120    │ │
│ │                      │ │
│ └──────────────────────┘ │
│                          │
│ Max                      │
│ Perro | Golden Retriever │
│ Macho | 25.5 kg          │
│ Edad: 6 años 3 meses     │
│ 🟢 Activa                │
│ Fecha Alta: 15/01/2020   │
│                          │
│ ─────────────────────────│
│ 👤 Propietario           │
│ ─────────────────────────│
│ Juan Pérez               │
│ DNI: 12345678            │
│ 📞 +54 9 11 1234-5678    │
│ ✉ juan@example.com      │
│ 📍 Av. Rivadavia 1234    │
│                          │
│ ─────────────────────────│
│ 📋 Historial (próx.)     │
│ ─────────────────────────│
│                          │
│ [✏ Editar Mascota]       │
│ [🗑 Dar de Baja]         │
└──────────────────────────┘
```

**Adaptation Strategy:**
- Single column vertical layout
- Smaller avatar (120x120)
- Compact text (smaller fonts)
- Full-width action buttons
- Overflow menu (⋮) for secondary actions

---

### Screen 3: Mascota Form Page

**Route:** `/mascotas/nueva` (create) or `/mascotas/:id/editar` (edit)  
**Purpose:** Form for creating or editing mascota records with real-time validation.

#### Desktop Layout (≥1024px)

```
┌────────────────────────────────────────────────────────────────┐
│ AppBar: [VeteProyecto]                      [👤 Juan Vet ▼]    │
├────────────────────────────────────────────────────────────────┤
│ Breadcrumbs: Inicio > Mascotas > Nueva Mascota                 │
├────────────────────────────────────────────────────────────────┤
│                                                                │
│ ┌─────────────────────────────────────────────────────────┐   │
│ │ Formulario de Mascota                                    │   │
│ │ Campos marcados con * son obligatorios                   │   │
│ └─────────────────────────────────────────────────────────┘   │
│                                                                │
│ ┌─────────────────────────────────────────────────────────┐   │
│ │ Información Básica                                       │   │
│ │ ─────────────────────────────────────────────────────── │   │
│ │                                                          │   │
│ │ Nombre *                                                 │   │
│ │ [________________________________________]               │   │
│ │                                                          │   │
│ │ Especie *                   Sexo *                       │   │
│ │ [Perro              ▼]      [Macho          ▼]          │   │
│ │                                                          │   │
│ │ Raza (opcional)             Fecha de Nacimiento          │   │
│ │ [________________________]  [📅 DD/MM/AAAA]             │   │
│ │                                                          │   │
│ │ Peso (kg)                                                │   │
│ │ [________] kg                                            │   │
│ │                                                          │   │
│ └─────────────────────────────────────────────────────────┘   │
│                                                                │
│ ┌─────────────────────────────────────────────────────────┐   │
│ │ Propietario *                                            │   │
│ │ ─────────────────────────────────────────────────────── │   │
│ │                                                          │   │
│ │ Buscar propietario por nombre o DNI...                   │   │
│ │ [___________________________________________] [🔍]        │   │
│ │                                                          │   │
│ │ Seleccionado:                                            │   │
│ │ > Juan Pérez (DNI: 12345678) - Tel: +54 9 11 1234-5678 │   │
│ │                                                          │   │
│ └─────────────────────────────────────────────────────────┘   │
│                                                                │
│ ┌─────────────────────────────────────────────────────────┐   │
│ │ Foto (Opcional)                                          │   │
│ │ ─────────────────────────────────────────────────────── │   │
│ │                                                          │   │
│ │ [📎 Seleccionar archivo] Máx 5MB (JPG, PNG)             │   │
│ │ [Funcionalidad próximamente disponible]                  │   │
│ │                                                          │   │
│ └─────────────────────────────────────────────────────────┘   │
│                                                                │
│                                                                │
│ [Cancelar]                              [Guardar Mascota]     │
│                                         (ElevatedButton)       │
└────────────────────────────────────────────────────────────────┘
```

**Form Fields (Reactive Forms):**

| Field | Type | Validators | Default | Error Messages |
|-------|------|------------|---------|----------------|
| `nombre` | TextFormField | required, maxLength(50) | empty | "Nombre es requerido", "Máximo 50 caracteres" |
| `especie` | DropdownButtonFormField | required | Especie.perro | "Seleccione una especie" |
| `raza` | TextFormField | optional, maxLength(50) | null | "Máximo 50 caracteres" |
| `sexo` | DropdownButtonFormField | required | Sexo.macho | "Seleccione un sexo" |
| `fechaNacimiento` | DatePickerField | optional, maxDate(today) | null | "Fecha no puede ser futura" |
| `peso` | TextFormField (number) | optional, min(0.01), max(999.99) | null | "Peso debe ser positivo", "Máximo 999.99 kg" |
| `propietarioId` | SearchableDropdown | required | null | "Debe seleccionar un propietario" |
| `fotoPath` | FilePickerField | optional, maxSize(5MB) | null | "Archivo muy grande (máx 5MB)" |

**Validation Triggers:**
- **On blur**: Validate field when user leaves it
- **On submit**: Validate all fields before allowing submission
- **Real-time**: Show character count for nombre/raza
- **Async**: Validate propietarioId exists in database

**Form States:**
```dart
enum FormStatus {
  initial,      // Form not touched
  editing,      // User is filling form
  validating,   // Async validation in progress
  valid,        // All validations passed
  invalid,      // Has validation errors
  submitting,   // Form submitted, waiting for response
  success,      // Successfully saved
  error,        // Server/database error
}
```

#### Mobile Layout (<768px)

```
┌──────────────────────────┐
│ ← Nueva Mascota          │
├──────────────────────────┤
│ Campos con * requeridos  │
│                          │
│ Nombre *                 │
│ [____________________]   │
│                          │
│ Especie *                │
│ [Perro             ▼]    │
│                          │
│ Raza                     │
│ [____________________]   │
│                          │
│ Sexo *                   │
│ [Macho             ▼]    │
│                          │
│ Fecha de Nacimiento      │
│ [📅 DD/MM/AAAA]          │
│                          │
│ Peso (kg)                │
│ [____________________]   │
│                          │
│ Propietario *            │
│ [Buscar...         🔍]   │
│ > Juan Pérez             │
│                          │
│ Foto (próximamente)      │
│ [📎 Subir archivo]       │
│                          │
│                          │
│ [Cancelar]               │
│ [Guardar Mascota]        │
└──────────────────────────┘
```

**Adaptation Strategy:**
- Full-width fields
- Stacked layout (no side-by-side fields)
- Larger touch targets (48x48 minimum)
- Sticky bottom action bar
- Auto-scroll to first validation error

---

## User Scenarios (Given-When-Then)

### Scenario 1: Create New Mascota (Happy Path)

```gherkin
Feature: Create new mascota record
  As a receptionist
  I want to register a new mascota
  So that the patient is in the system for appointments

Scenario: Successfully create new mascota with all required fields
  Given: User is authenticated as "Recepcionista" role
  And: User is on Mascotas List page (/mascotas)
  And: Database has propietario "Juan Pérez" (id: "prop-001")
  
  When: User clicks "Nueva Mascota" button
  Then: System navigates to /mascotas/nueva
  And: Form displays with empty fields
  And: "Guardar Mascota" button is disabled (no data entered)
  
  When: User fills form fields:
    | Field               | Value                  |
    | Nombre              | "Max"                  |
    | Especie             | "Perro"                |
    | Raza                | "Golden Retriever"     |
    | Sexo                | "Macho"                |
    | Fecha Nacimiento    | 2020-01-15             |
    | Peso                | "25.5"                 |
    | Propietario         | Types "Juan"           |
  
  And: Propietario dropdown shows suggestions:
    - Juan Pérez (DNI: 12345678)
    - Juana Martínez (DNI: 87654321)
  
  And: User selects "Juan Pérez (DNI: 12345678)"
  
  Then: Form validates all fields (pass)
  And: "Guardar Mascota" button becomes enabled
  
  When: User clicks "Guardar Mascota"
  
  Then: System shows loading indicator
  And: System calls mascotaFormControllerProvider.createMascota()
  And: Controller generates:
    - id: UUID v4 (e.g., "masc-uuid-001")
    - fechaAlta: DateTime.now() (e.g., 2026-06-08T14:30:00)
    - estado: true
  And: Controller calls MascotaRepository.create(mascota)
  And: Repository saves to Drift database
  
  And: On success:
    - System navigates to /mascotas (list page)
    - System shows SnackBar: "Mascota registrada exitosamente"
    - "Max" appears at the top of the list
    - List refreshes automatically (stream updates)
  
  And: User sees new record:
    | Field       | Value                  |
    | Foto        | 🐕 (placeholder icon)  |
    | Nombre      | Max                    |
    | Especie     | Perro                  |
    | Sexo        | M                      |
    | Propietario | Juan Pérez             |
```

**Technical Flow:**
```
MascotaFormPage (UI)
  └─> mascotaFormControllerProvider.notifier.createMascota(mascota)
      └─> MascotaRepository.create(mascota)
          └─> MascotasDao.insertMascota(mascotaData)
              └─> Drift executes: INSERT INTO mascotas (...)
                  └─> IndexedDB transaction committed
                      └─> Stream updates (watchAllMascotas)
                          └─> mascotasListProvider emits new list
                              └─> MascotasListPage rebuilds with new data
```

---

### Scenario 2: Create Mascota with Validation Errors

```gherkin
Scenario: Form validation prevents submission with invalid data
  Given: User is on /mascotas/nueva
  And: Form is empty (initial state)
  
  When: User leaves "Nombre" field empty (blurs out)
  Then: Field shows error message: "Nombre es requerido"
  And: Field border turns red
  And: "Guardar Mascota" button remains disabled
  
  When: User enters Nombre: "Maximilian Alexander Golden Retriever Champion"
  Then: Character counter shows: "51/50" (exceeded)
  And: Field shows error: "Máximo 50 caracteres"
  
  When: User enters Peso: "-5.5"
  And: User blurs out of Peso field
  Then: Field shows error: "El peso debe ser positivo"
  
  When: User enters Peso: "1000.5"
  Then: Field shows error: "Máximo 999.99 kg"
  
  When: User selects Fecha Nacimiento: 2027-01-01 (future date)
  Then: Field shows error: "La fecha no puede ser futura"
  
  When: User clicks "Guardar Mascota" (with errors still present)
  Then: System prevents submission
  And: Form scrolls to first error field
  And: All error messages remain visible
  
  When: User fixes all errors:
    | Field            | Corrected Value        |
    | Nombre           | "Max"                  |
    | Peso             | "25.5"                 |
    | Fecha Nacimiento | 2020-01-15             |
  
  And: User selects Propietario: "Juan Pérez"
  
  Then: All error messages disappear
  And: "Guardar Mascota" button becomes enabled
  And: Form validation passes
  
  When: User clicks "Guardar Mascota"
  Then: Form submits successfully
  And: Navigation proceeds to /mascotas
```

**Validation Implementation (Reactive Forms):**
```dart
FormGroup({
  'nombre': FormControl<String>(
    validators: [
      Validators.required,
      Validators.maxLength(50),
    ],
  ),
  'peso': FormControl<double>(
    validators: [
      Validators.min(0.01),
      Validators.max(999.99),
    ],
  ),
  'fechaNacimiento': FormControl<DateTime>(
    validators: [
      Validators.maxDate(DateTime.now()),
    ],
  ),
  'propietarioId': FormControl<String>(
    validators: [
      Validators.required,
    ],
  ),
});
```

---

### Scenario 3: Edit Existing Mascota

```gherkin
Scenario: User updates mascota data with pre-filled form
  Given: User is on /mascotas
  And: Mascota "Max" exists with data:
    | Field            | Current Value          |
    | id               | "masc-001"             |
    | nombre           | "Max"                  |
    | especie          | Perro                  |
    | raza             | "Golden Retriever"     |
    | sexo             | Macho                  |
    | peso             | "25.5"                 |
    | propietarioId    | "prop-001"             |
  
  When: User clicks edit icon (✏) for "Max"
  
  Then: System navigates to /mascotas/masc-001/editar
  And: System calls mascotaDetailProvider("masc-001")
  And: Form loads with pre-filled values:
    | Field            | Pre-filled Value       |
    | Nombre           | "Max"                  |
    | Especie          | Perro (dropdown)       |
    | Raza             | "Golden Retriever"     |
    | Sexo             | Macho (dropdown)       |
    | Peso             | "25.5"                 |
    | Propietario      | Juan Pérez (selected)  |
  And: Breadcrumb shows: Inicio > Mascotas > Max > Editar
  
  When: User changes:
    | Field | From                  | To                               |
    | Peso  | "25.5"                | "26.0"                           |
    | Raza  | "Golden Retriever"    | "Golden Retriever Americano"     |
  
  And: User clicks "Guardar Mascota"
  
  Then: System validates all fields (pass)
  And: System calls mascotaFormControllerProvider.updateMascota(mascota)
  And: Controller calls MascotaRepository.update(mascota)
  And: Repository executes Drift UPDATE query
  
  And: On success:
    - System navigates back to /mascotas
    - System shows SnackBar: "Mascota actualizada exitosamente"
    - List refreshes with updated data
  
  And: User sees updated record:
    | Field | Updated Value                     |
    | Peso  | 26.0 kg                           |
    | Raza  | Golden Retriever Americano        |
```

**Technical Considerations:**
- `propietarioId` is **immutable** after creation (business rule)
- Form shows propietario name but disables dropdown in edit mode
- `fechaAlta` and `id` are never editable

---

### Scenario 4: Soft Delete Mascota

```gherkin
Scenario: User performs soft delete with confirmation dialog
  Given: User is on /mascotas
  And: "Solo Activas" checkbox is checked (default)
  And: Mascota "Max" exists with estado = true
  And: List shows "Max" in active mascotas
  
  When: User clicks delete icon (🗑) for "Max"
  
  Then: System shows confirmation dialog:
    ┌────────────────────────────────────┐
    │ ⚠ Confirmar Baja de Mascota        │
    ├────────────────────────────────────┤
    │ ¿Está seguro de dar de baja a Max? │
    │                                    │
    │ Esta acción se puede revertir      │
    │ desmarcando "Solo Activas".        │
    │                                    │
    │ [Cancelar]      [Confirmar Baja]  │
    └────────────────────────────────────┘
  
  When: User clicks "Cancelar"
  Then: Dialog closes
  And: No changes are made
  And: "Max" remains in list
  
  When: User clicks delete icon (🗑) again
  And: User clicks "Confirmar Baja"
  
  Then: System calls mascotaFormControllerProvider.deleteMascota("masc-001")
  And: Controller calls MascotaRepository.softDelete("masc-001")
  And: Repository executes:
    UPDATE mascotas 
    SET estado = false, 
        fecha_baja = '2026-06-08T14:30:00'
    WHERE id = 'masc-001'
  
  And: On success:
    - Dialog closes
    - System shows SnackBar: "Mascota dada de baja exitosamente"
    - "Max" disappears from list (filtered out by showInactive = false)
    - Total count decreases: "Total: 44" (was 45)
  
  When: User unchecks "Solo Activas"
  
  Then: System calls mascotasListProvider with showInactive = true
  And: List refreshes to show all mascotas (active + inactive)
  And: "Max" reappears with visual indicator:
    - Badge: "🔴 Inactiva"
    - Grayed-out card background
    - Delete icon replaced with "Reactivar" button
  And: Total count shows: "Total: 45 (44 activas, 1 inactiva)"
```

**UI State Transitions:**
```
Active Mascota (estado = true)
  ├─> Delete clicked → Confirmation Dialog
  │   ├─> Cancel → No change
  │   └─> Confirm → Soft delete → estado = false
  │                                 │
  │                                 └─> Removed from active list
  │                                     │
  │                                     └─> Appears in inactive list
  │
  └─> Inactive Mascota (estado = false)
      └─> Reactivar clicked → Confirmation Dialog
          └─> Confirm → Update estado = true, fechaBaja = null
```

---

### Scenario 5: Search Mascota by Nombre (Debounced)

```gherkin
Scenario: User searches for mascota with partial name match
  Given: User is on /mascotas
  And: Database contains mascotas:
    | id        | nombre    | especie |
    | masc-001  | Max       | Perro   |
    | masc-002  | Luna      | Gato    |
    | masc-003  | Kiwi      | Ave     |
    | masc-004  | Milo      | Perro   |
    | masc-005  | Bella     | Gato    |
    | masc-006  | Manchas   | Perro   |
  And: List currently shows all 6 mascotas
  
  When: User clicks on search bar
  Then: Keyboard focus moves to search input
  And: Placeholder text shows: "Buscar por nombre..."
  
  When: User types "m" (single character)
  Then: System does NOT trigger search yet (debounce)
  And: List remains showing all mascotas
  
  When: User types "ma" (300ms has NOT passed)
  Then: System still waits for debounce
  
  When: 300ms passes after last keystroke
  Then: System triggers search:
    - searchQueryProvider updates to "ma"
    - mascotasListProvider rebuilds
    - Calls MascotaRepository.searchByNombre("ma")
    - Repository executes:
      SELECT * FROM mascotas 
      WHERE LOWER(nombre) LIKE '%ma%' 
      AND estado = true
  
  And: List updates to show matching results:
    | nombre    | Reason for match       |
    | Max       | Contains "ma" prefix   |
    | Milo      | Contains "m" (partial) |
    | Manchas   | Contains "ma" prefix   |
  
  And: Result count updates: "Mostrando 3 de 6"
  And: Non-matching mascotas (Luna, Kiwi, Bella) are hidden
  
  When: User continues typing to "max"
  And: 300ms passes
  
  Then: System triggers new search with query "max"
  And: List filters to show only:
    | nombre |
    | Max    |
  And: Result count: "Mostrando 1 de 6"
  
  When: User clears search (clicks X icon or backspace all)
  Then: searchQueryProvider resets to ""
  And: List refreshes to show all mascotas again
  And: Result count: "Mostrando 6 de 6"
```

**Implementation Details:**
```dart
// Debounced search implementation
@riverpod
class SearchQueryController extends _$SearchQueryController {
  Timer? _debounceTimer;
  
  @override
  String build() => '';
  
  void updateQuery(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      state = query;
    });
  }
  
  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}

// List provider that reacts to search query
@riverpod
Stream<List<Mascota>> mascotasList(MascotasListRef ref) {
  final repo = ref.watch(mascotaRepositoryProvider);
  final searchQuery = ref.watch(searchQueryControllerProvider);
  final showInactive = ref.watch(showInactiveProvider);
  
  if (searchQuery.isNotEmpty) {
    // Drift query with LIKE operator
    return repo.searchByNombre(searchQuery, showInactive);
  } else {
    return repo.watchAll(activeOnly: !showInactive);
  }
}
```

---

### Scenario 6: Filter Mascotas by Propietario

```gherkin
Scenario: User filters list by propietario with lazy-loaded dropdown
  Given: User is on /mascotas
  And: Database contains:
    - 15 mascotas
    - 8 propietarios
  And: Propietario "Juan Pérez" (id: prop-001) owns:
    - Max (Perro)
    - Luna (Gato)
  
  When: User clicks "Propietario: Todos" dropdown
  
  Then: System lazy-loads propietarios list:
    - Shows loading indicator in dropdown
    - Calls propietariosListProvider
    - Repository executes: SELECT * FROM propietarios
  
  And: Dropdown displays options:
    ┌────────────────────────────┐
    │ Todos (15 mascotas)        │ ← Default, shows all
    ├────────────────────────────┤
    │ Juan Pérez (2 mascotas)    │
    │ María López (1 mascota)    │
    │ Pedro Sánchez (3 mascotas) │
    │ Ana Torres (1 mascota)     │
    │ ... (4 more)               │
    └────────────────────────────┘
  
  When: User selects "Juan Pérez (2 mascotas)"
  
  Then: propietarioFilterProvider updates to "prop-001"
  And: mascotasListProvider rebuilds
  And: System calls MascotaRepository.watchByPropietario("prop-001")
  And: Repository executes:
    SELECT * FROM mascotas 
    WHERE propietario_id = 'prop-001' 
    AND estado = true
  
  And: List updates to show only Juan's mascotas:
    | nombre | especie |
    | Max    | Perro   |
    | Luna   | Gato    |
  
  And: Filter chip appears above list:
    ┌──────────────────────────────┐
    │ Propietario: Juan Pérez  [X] │ ← Dismissible chip
    └──────────────────────────────┘
  
  And: Result count updates: "Mostrando 2 de 15"
  
  When: User clicks [X] on filter chip
  
  Then: propietarioFilterProvider resets to null
  And: List refreshes to show all mascotas
  And: Dropdown resets to "Todos"
  And: Result count: "Mostrando 15 de 15"
```

**Technical Implementation:**
```dart
@riverpod
Future<List<PropietarioOption>> propietarioOptions(
  PropietarioOptionsRef ref
) async {
  final repo = ref.watch(propietarioRepositoryProvider);
  final propietarios = await repo.getAll();
  
  // Count mascotas per propietario
  final options = await Future.wait(
    propietarios.map((p) async {
      final count = await repo.getMascotaCount(p.id);
      return PropietarioOption(
        id: p.id,
        nombre: p.nombre,
        mascotaCount: count,
      );
    }),
  );
  
  return options;
}
```

---

### Scenario 7: View Mascota Details

```gherkin
Scenario: User navigates to detail page to view comprehensive info
  Given: User is on /mascotas
  And: Mascota "Max" exists with complete data:
    | Field            | Value                       |
    | id               | masc-001                    |
    | nombre           | Max                         |
    | especie          | Perro                       |
    | raza             | Golden Retriever            |
    | sexo             | Macho                       |
    | peso             | 25.5 kg                     |
    | fechaNacimiento  | 2020-01-15                  |
    | fechaAlta        | 2020-02-01T10:00:00         |
    | estado           | true                        |
    | propietarioId    | prop-001                    |
  
  And: Propietario "Juan Pérez" (prop-001) has:
    | Field     | Value                      |
    | nombre    | Juan Pérez                 |
    | dni       | 12345678                   |
    | telefono  | +54 9 11 1234-5678         |
    | email     | juan.perez@example.com     |
    | direccion | Av. Rivadavia 1234, CABA   |
  
  When: User clicks on "Max" row in list (NOT action buttons)
  
  Then: System navigates to /mascotas/masc-001
  And: System shows loading skeleton while fetching data
  And: System calls mascotaDetailProvider("masc-001")
  And: Provider calls MascotaRepository.getWithPropietario("masc-001")
  And: Repository executes JOIN query:
    SELECT m.*, p.* 
    FROM mascotas m 
    INNER JOIN propietarios p ON m.propietario_id = p.id 
    WHERE m.id = 'masc-001'
  
  And: Page displays mascota details:
    - Photo: Placeholder avatar (200x200)
    - Nombre: Max
    - Especie: Perro
    - Raza: Golden Retriever
    - Sexo: Macho
    - Peso: 25.5 kg
    - Edad: 6 años 3 meses (calculated from fechaNacimiento)
    - Estado: 🟢 Activa
    - Fecha Alta: 01/02/2020
  
  And: Page displays propietario details:
    - Nombre: Juan Pérez
    - DNI: 12345678
    - Teléfono: +54 9 11 1234-5678 (clickable tel: link)
    - Email: juan.perez@example.com (clickable mailto: link)
    - Dirección: Av. Rivadavia 1234, CABA
  
  And: Page shows placeholder section:
    "📋 Historial de Atención - Próximamente disponible"
  
  And: Action buttons are visible:
    - [✏ Editar Mascota] (enabled if user has permission)
    - [🗑 Dar de Baja] (enabled if estado = true)
    - [← Volver a Lista]
  
  When: User clicks [← Volver a Lista]
  Then: System navigates back to /mascotas
  
  When: User clicks [✏ Editar Mascota]
  Then: System navigates to /mascotas/masc-001/editar
```

**Age Calculation Logic:**
```dart
extension MascotaAge on Mascota {
  String? get ageDescription {
    if (fechaNacimiento == null) return null;
    
    final today = DateTime.now();
    final birthDate = fechaNacimiento!;
    
    int years = today.year - birthDate.year;
    int months = today.month - birthDate.month;
    
    if (months < 0) {
      years--;
      months += 12;
    }
    
    if (years == 0) {
      return "$months meses";
    } else if (months == 0) {
      return "$years años";
    } else {
      return "$years años $months meses";
    }
  }
}
```

---

### Scenario 8: Toggle Active/Inactive View

```gherkin
Scenario: User toggles visibility of inactive mascotas
  Given: User is on /mascotas
  And: Database contains:
    | id        | nombre  | estado |
    | masc-001  | Max     | true   |
    | masc-002  | Luna    | true   |
    | masc-003  | Rex     | false  | ← Inactive (deceased)
    | masc-004  | Kiwi    | true   |
    | masc-005  | Toby    | false  | ← Inactive (transferred)
    | masc-006  | Bella   | true   |
  
  And: "Solo Activas" checkbox is CHECKED (default state)
  And: showInactiveProvider = false
  
  Then: List displays only active mascotas:
    | nombre | estado |
    | Max    | 🟢     |
    | Luna   | 🟢     |
    | Kiwi   | 🟢     |
    | Bella  | 🟢     |
  
  And: Total count shows: "Total: 4 activas"
  And: Inactive mascotas (Rex, Toby) are hidden
  
  When: User unchecks "Solo Activas"
  
  Then: showInactiveProvider updates to true
  And: mascotasListProvider rebuilds
  And: System calls MascotaRepository.watchAll(activeOnly: false)
  And: Repository executes:
    SELECT * FROM mascotas 
    ORDER BY estado DESC, nombre ASC
    -- Active first, then inactive, both alphabetically sorted
  
  And: List updates to show ALL mascotas:
    | nombre | estado | Visual Indicator        |
    | Bella  | 🟢     | Normal card             |
    | Kiwi   | 🟢     | Normal card             |
    | Luna   | 🟢     | Normal card             |
    | Max    | 🟢     | Normal card             |
    | Rex    | 🔴     | Grayed out, badge       |
    | Toby   | 🔴     | Grayed out, badge       |
  
  And: Total count updates: "Total: 6 (4 activas, 2 inactivas)"
  
  And: Inactive mascotas have special styling:
    - Background: Colors.grey[100]
    - Opacity: 0.6
    - Badge: "Inactiva" with red background
    - Delete icon replaced with "Reactivar" button
  
  When: User checks "Solo Activas" again
  
  Then: showInactiveProvider resets to false
  And: List filters back to active only
  And: Inactive mascotas disappear
  And: Total count: "Total: 4 activas"
```

**Stream Filtering Implementation:**
```dart
@riverpod
Stream<List<Mascota>> mascotasList(MascotasListRef ref) {
  final repo = ref.watch(mascotaRepositoryProvider);
  final showInactive = ref.watch(showInactiveProvider);
  
  return repo.watchAll(activeOnly: !showInactive).map((list) {
    // Sort: active first (estado DESC), then by nombre (ASC)
    list.sort((a, b) {
      if (a.estado == b.estado) {
        return a.nombre.compareTo(b.nombre);
      }
      return a.estado ? -1 : 1; // Active first
    });
    return list;
  });
}
```

---

## Navigation & Routing

### GoRouter Configuration

```dart
// lib/core/routing/app_router.dart

import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/mascotas',
    debugLogDiagnostics: true,
    
    routes: [
      // Root redirect
      GoRoute(
        path: '/',
        redirect: (context, state) => '/mascotas',
      ),
      
      // Mascotas List Page
      GoRoute(
        path: '/mascotas',
        name: 'mascotas-list',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const MascotasListPage(),
        ),
      ),
      
      // Create New Mascota
      GoRoute(
        path: '/mascotas/nueva',
        name: 'mascota-create',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const MascotaFormPage(
            mode: FormMode.create,
          ),
        ),
      ),
      
      // Mascota Detail (View)
      GoRoute(
        path: '/mascotas/:id',
        name: 'mascota-detail',
        pageBuilder: (context, state) {
          final mascotaId = state.pathParameters['id']!;
          return MaterialPage(
            key: state.pageKey,
            child: MascotaDetailPage(mascotaId: mascotaId),
          );
        },
      ),
      
      // Edit Existing Mascota
      GoRoute(
        path: '/mascotas/:id/editar',
        name: 'mascota-edit',
        pageBuilder: (context, state) {
          final mascotaId = state.pathParameters['id']!;
          return MaterialPage(
            key: state.pageKey,
            child: MascotaFormPage(
              mode: FormMode.edit,
              mascotaId: mascotaId,
            ),
          ),
        },
      ),
    ],
    
    // Error handling
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Error')),
      body: Center(
        child: Text('Ruta no encontrada: ${state.uri.path}'),
      ),
    ),
  );
});

enum FormMode { create, edit }
```

### Navigation Flows

```
┌─────────────────────────────────────────────────────┐
│              Navigation Flow Diagram                │
└─────────────────────────────────────────────────────┘

    /mascotas (List Page)
         │
         ├──> [+ Nueva Mascota] ──> /mascotas/nueva (Form)
         │                              │
         │                              ├──> [Guardar] ──> SUCCESS ──> /mascotas
         │                              └──> [Cancelar] ──────────────> /mascotas
         │
         ├──> [Click Row] ──> /mascotas/:id (Detail)
         │                         │
         │                         ├──> [Editar] ──> /mascotas/:id/editar (Form)
         │                         │                      │
         │                         │                      ├──> [Guardar] ──> SUCCESS ──> /mascotas
         │                         │                      └──> [Cancelar] ──────────────> /mascotas/:id
         │                         │
         │                         ├──> [Dar de Baja] ──> Confirm Dialog
         │                         │                         │
         │                         │                         ├──> [Confirmar] ──> SUCCESS ──> /mascotas
         │                         │                         └──> [Cancelar] ──────────────> (stay on detail)
         │                         │
         │                         └──> [← Volver] ──────────────────────────> /mascotas
         │
         └──> [✏ Edit Icon] ──> /mascotas/:id/editar (Form)
                                     │
                                     └──> (same as above)
```

### Programmatic Navigation Helpers

```dart
// lib/core/routing/navigation_extensions.dart

extension NavigationContext on BuildContext {
  // Navigate to list
  void goToMascotasList() {
    GoRouter.of(this).go('/mascotas');
  }
  
  // Navigate to create form
  void goToCreateMascota() {
    GoRouter.of(this).go('/mascotas/nueva');
  }
  
  // Navigate to detail
  void goToMascotaDetail(String mascotaId) {
    GoRouter.of(this).go('/mascotas/$mascotaId');
  }
  
  // Navigate to edit form
  void goToEditMascota(String mascotaId) {
    GoRouter.of(this).go('/mascotas/$mascotaId/editar');
  }
  
  // Pop (go back)
  void goBack() {
    if (GoRouter.of(this).canPop()) {
      GoRouter.of(this).pop();
    } else {
      goToMascotasList();
    }
  }
}
```

---

## Riverpod Providers Structure

### Provider Architecture Layers

```
┌────────────────────────────────────────────────────┐
│           UI LAYER (ConsumerWidget)                │
│  - MascotasListPage                                │
│  - MascotaDetailPage                               │
│  - MascotaFormPage                                 │
└────────────────────────────────────────────────────┘
                     │
                     │ watches / reads
                     ▼
┌────────────────────────────────────────────────────┐
│        STATE PROVIDERS (Riverpod)                  │
│                                                    │
│  ┌──────────────────────────────────────────────┐ │
│  │ UI State (ephemeral)                         │ │
│  │ - searchQueryProvider                        │ │
│  │ - propietarioFilterProvider                  │ │
│  │ - showInactiveProvider                       │ │
│  │ - paginationStateProvider                    │ │
│  └──────────────────────────────────────────────┘ │
│                                                    │
│  ┌──────────────────────────────────────────────┐ │
│  │ Data Providers (streams/futures)             │ │
│  │ - mascotasListProvider                       │ │
│  │ - mascotaDetailProvider (family)             │ │
│  │ - propietariosListProvider                   │ │
│  └──────────────────────────────────────────────┘ │
│                                                    │
│  ┌──────────────────────────────────────────────┐ │
│  │ Controller Providers (notifiers)             │ │
│  │ - mascotaFormControllerProvider              │ │
│  │ - mascotaDeleteControllerProvider            │ │
│  └──────────────────────────────────────────────┘ │
│                                                    │
│  ┌──────────────────────────────────────────────┐ │
│  │ Repository Providers (singletons)            │ │
│  │ - mascotaRepositoryProvider                  │ │
│  │ - propietarioRepositoryProvider              │ │
│  └──────────────────────────────────────────────┘ │
│                                                    │
│  ┌──────────────────────────────────────────────┐ │
│  │ Database Providers (singletons)              │ │
│  │ - appDatabaseProvider                        │ │
│  │ - mascotasDaoProvider                        │ │
│  └──────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────┘
```

### 1. Database & DAO Providers

```dart
// lib/core/data/database_provider.dart

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:drift/web.dart';
import '../database/app_database.dart';

part 'database_provider.g.dart';

/// Singleton provider for the Drift database instance
@Riverpod(keepAlive: true)
AppDatabase appDatabase(AppDatabaseRef ref) {
  final db = AppDatabase(
    WebDatabase.withStorage(
      DriftWebStorage.indexedDb('veteproyecto_db'),
    ),
  );
  
  // Cleanup on provider disposal
  ref.onDispose(() {
    db.close();
  });
  
  return db;
}

/// Singleton provider for MascotasDao
@Riverpod(keepAlive: true)
MascotasDao mascotasDao(MascotasDaoRef ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.mascotasDao;
}
```

### 2. Repository Providers

```dart
// lib/features/mascotas/data/providers/repository_provider.dart

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../repositories/mascota_repository_impl.dart';
import '../../domain/repositories/mascota_repository.dart';
import '../../../../core/data/database_provider.dart';

part 'repository_provider.g.dart';

/// Singleton provider for MascotaRepository
/// 
/// Provides access to mascota CRUD operations.
/// Dependencies: MascotasDao (for database access)
@Riverpod(keepAlive: true)
MascotaRepository mascotaRepository(MascotaRepositoryRef ref) {
  final dao = ref.watch(mascotasDaoProvider);
  return MascotaRepositoryImpl(dao);
}
```

### 3. UI State Providers (Ephemeral)

```dart
// lib/features/mascotas/presentation/providers/ui_state_providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Search query for mascota nombre filtering
/// Auto-disposes when no longer watched
final searchQueryProvider = StateProvider.autoDispose<String>((ref) {
  return '';
});

/// Selected propietario filter (null = show all)
final propietarioFilterProvider = StateProvider.autoDispose<String?>((ref) {
  return null;
});

/// Toggle for showing inactive mascotas
/// Default: false (only show active)
final showInactiveProvider = StateProvider.autoDispose<bool>((ref) {
  return false;
});

/// Pagination state
final paginationStateProvider = StateProvider.autoDispose<PaginationState>((ref) {
  return const PaginationState(
    currentPage: 1,
    itemsPerPage: 10,
  );
});

class PaginationState {
  final int currentPage;
  final int itemsPerPage;
  
  const PaginationState({
    required this.currentPage,
    required this.itemsPerPage,
  });
  
  int get offset => (currentPage - 1) * itemsPerPage;
}
```

### 4. Data Providers (Reactive Streams)

```dart
// lib/features/mascotas/presentation/providers/mascota_list_provider.dart

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../domain/entities/mascota.dart';
import '../../data/providers/repository_provider.dart';
import 'ui_state_providers.dart';

part 'mascota_list_provider.g.dart';

/// Reactive stream of mascotas list
/// 
/// Automatically reacts to changes in:
/// - searchQuery (debounced search)
/// - propietarioFilter (filter by owner)
/// - showInactive (include/exclude inactive)
/// 
/// Returns a Stream that emits new data when database changes
@riverpod
Stream<List<Mascota>> mascotasList(MascotasListRef ref) {
  final repo = ref.watch(mascotaRepositoryProvider);
  final searchQuery = ref.watch(searchQueryProvider);
  final propietarioFilter = ref.watch(propietarioFilterProvider);
  final showInactive = ref.watch(showInactiveProvider);
  
  // Priority 1: Propietario filter (overrides search)
  if (propietarioFilter != null) {
    return repo.watchByPropietario(
      propietarioFilter,
      includeInactive: showInactive,
    );
  }
  
  // Priority 2: Search query
  if (searchQuery.isNotEmpty) {
    return repo.searchByNombre(
      searchQuery,
      includeInactive: showInactive,
    );
  }
  
  // Priority 3: Default list (all or active only)
  if (showInactive) {
    return repo.watchAll();
  } else {
    return repo.watchActive();
  }
}

/// Total count of mascotas (for pagination)
@riverpod
Future<int> mascotasCount(MascotasCountRef ref) async {
  final repo = ref.watch(mascotaRepositoryProvider);
  final showInactive = ref.watch(showInactiveProvider);
  
  final result = await repo.count(includeInactive: showInactive);
  return result.fold(
    (failure) => 0,
    (count) => count,
  );
}
```

### 5. Detail Provider (Family)

```dart
// lib/features/mascotas/presentation/providers/mascota_detail_provider.dart

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../domain/entities/mascota.dart';
import '../../data/providers/repository_provider.dart';

part 'mascota_detail_provider.g.dart';

/// Fetches a single mascota by ID
/// 
/// Family provider: separate cache per mascotaId
/// Auto-disposes when page navigates away
@riverpod
Future<Mascota?> mascotaDetail(
  MascotaDetailRef ref,
  String mascotaId,
) async {
  final repo = ref.watch(mascotaRepositoryProvider);
  final result = await repo.getById(mascotaId);
  
  return result.fold(
    (failure) => null, // Handle error in UI
    (mascota) => mascota,
  );
}

/// Fetches mascota WITH joined propietario data
/// 
/// Used in detail page to show owner info
@riverpod
Future<MascotaWithPropietario?> mascotaWithPropietario(
  MascotaWithPropietarioRef ref,
  String mascotaId,
) async {
  final repo = ref.watch(mascotaRepositoryProvider);
  final result = await repo.getWithPropietario(mascotaId);
  
  return result.fold(
    (failure) => null,
    (data) => data,
  );
}
```

### 6. Form Controller Provider

```dart
// lib/features/mascotas/presentation/providers/mascota_form_controller.dart

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/mascota.dart';
import '../../data/providers/repository_provider.dart';

part 'mascota_form_controller.g.dart';

/// Controller for mascota form submission
/// 
/// Handles create, update, and soft delete operations.
/// Exposes AsyncValue state for loading/error/success UI.
@riverpod
class MascotaFormController extends _$MascotaFormController {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }
  
  /// Create new mascota
  Future<void> createMascota(MascotaFormData formData) async {
    state = const AsyncValue.loading();
    
    final mascota = Mascota(
      id: const Uuid().v4(), // Generate UUID
      nombre: formData.nombre,
      especie: formData.especie,
      raza: formData.raza,
      sexo: formData.sexo,
      fechaNacimiento: formData.fechaNacimiento,
      peso: formData.peso,
      fotoPath: formData.fotoPath,
      propietarioId: formData.propietarioId,
      fechaAlta: DateTime.now(), // Set current timestamp
      fechaBaja: null,
      estado: true, // Active by default
    );
    
    final repo = ref.read(mascotaRepositoryProvider);
    final result = await repo.create(mascota);
    
    state = result.fold(
      (failure) => AsyncValue.error(failure, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }
  
  /// Update existing mascota
  Future<void> updateMascota(
    String mascotaId,
    MascotaFormData formData,
  ) async {
    state = const AsyncValue.loading();
    
    // Fetch existing mascota to preserve immutable fields
    final repo = ref.read(mascotaRepositoryProvider);
    final existingResult = await repo.getById(mascotaId);
    
    final mascota = existingResult.fold(
      (failure) => throw Exception('Mascota not found'),
      (existing) => existing.copyWith(
        nombre: formData.nombre,
        especie: formData.especie,
        raza: formData.raza,
        sexo: formData.sexo,
        fechaNacimiento: formData.fechaNacimiento,
        peso: formData.peso,
        fotoPath: formData.fotoPath,
        // propietarioId is IMMUTABLE after creation
        // fechaAlta, id are also IMMUTABLE
      ),
    );
    
    final result = await repo.update(mascota);
    
    state = result.fold(
      (failure) => AsyncValue.error(failure, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }
  
  /// Soft delete mascota (set estado = false)
  Future<void> deleteMascota(String mascotaId) async {
    state = const AsyncValue.loading();
    
    final repo = ref.read(mascotaRepositoryProvider);
    final result = await repo.softDelete(mascotaId);
    
    state = result.fold(
      (failure) => AsyncValue.error(failure, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }
  
  /// Reactivate inactive mascota (set estado = true)
  Future<void> reactivateMascota(String mascotaId) async {
    state = const AsyncValue.loading();
    
    final repo = ref.read(mascotaRepositoryProvider);
    final result = await repo.reactivate(mascotaId);
    
    state = result.fold(
      (failure) => AsyncValue.error(failure, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }
}

/// Data class for form submission
class MascotaFormData {
  final String nombre;
  final Especie especie;
  final String? raza;
  final Sexo sexo;
  final DateTime? fechaNacimiento;
  final double? peso;
  final String? fotoPath;
  final String propietarioId;
  
  const MascotaFormData({
    required this.nombre,
    required this.especie,
    this.raza,
    required this.sexo,
    this.fechaNacimiento,
    this.peso,
    this.fotoPath,
    required this.propietarioId,
  });
  
  /// Extract from Reactive Forms FormGroup
  factory MascotaFormData.fromForm(Map<String, Object?> formValue) {
    return MascotaFormData(
      nombre: formValue['nombre'] as String,
      especie: formValue['especie'] as Especie,
      raza: formValue['raza'] as String?,
      sexo: formValue['sexo'] as Sexo,
      fechaNacimiento: formValue['fechaNacimiento'] as DateTime?,
      peso: formValue['peso'] as double?,
      fotoPath: formValue['fotoPath'] as String?,
      propietarioId: formValue['propietarioId'] as String,
    );
  }
}
```

### 7. Propietarios Provider (Mock for MVP)

```dart
// lib/features/mascotas/presentation/providers/propietarios_provider.dart

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../propietarios/domain/entities/propietario.dart';

part 'propietarios_provider.g.dart';

/// Fetches list of propietarios for dropdown
/// 
/// NOTE: This is a MOCK implementation for MVP phase.
/// Replace with actual PropietarioRepository when Propietarios module is implemented.
@riverpod
Future<List<Propietario>> propietariosList(PropietariosListRef ref) async {
  // TODO: Replace with real repository when available
  // final repo = ref.watch(propietarioRepositoryProvider);
  // return await repo.getAll();
  
  // Mock data for MVP
  await Future.delayed(const Duration(milliseconds: 500)); // Simulate network
  return [
    Propietario(
      id: 'prop-001',
      nombre: 'Juan Pérez',
      dni: '12345678',
      telefono: '+54 9 11 1234-5678',
      email: 'juan.perez@example.com',
      direccion: 'Av. Rivadavia 1234, CABA',
    ),
    Propietario(
      id: 'prop-002',
      nombre: 'María López',
      dni: '87654321',
      telefono: '+54 9 11 8765-4321',
      email: 'maria.lopez@example.com',
      direccion: 'Calle Falsa 123, CABA',
    ),
    Propietario(
      id: 'prop-003',
      nombre: 'Pedro Sánchez',
      dni: '11223344',
      telefono: '+54 9 11 1122-3344',
      email: 'pedro.sanchez@example.com',
      direccion: 'Av. Corrientes 5678, CABA',
    ),
  ];
}

/// Searchable propietarios for autocomplete dropdown
@riverpod
Future<List<Propietario>> propietariosSearch(
  PropietariosSearchRef ref,
  String query,
) async {
  if (query.isEmpty) return [];
  
  final allPropietarios = await ref.watch(propietariosListProvider.future);
  
  // Case-insensitive search in nombre or DNI
  return allPropietarios.where((p) {
    final lowerQuery = query.toLowerCase();
    return p.nombre.toLowerCase().contains(lowerQuery) ||
           p.dni.contains(query);
  }).toList();
}
```

---

## Reactive Forms Integration

### Form Structure Design

```dart
// lib/features/mascotas/presentation/pages/mascota_form_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../domain/entities/mascota.dart';
import '../providers/mascota_form_controller.dart';

class MascotaFormPage extends ConsumerStatefulWidget {
  final FormMode mode;
  final String? mascotaId; // Non-null for edit mode
  
  const MascotaFormPage({
    Key? key,
    required this.mode,
    this.mascotaId,
  }) : super(key: key);
  
  @override
  ConsumerState<MascotaFormPage> createState() => _MascotaFormPageState();
}

class _MascotaFormPageState extends ConsumerState<MascotaFormPage> {
  late final FormGroup form;
  
  @override
  void initState() {
    super.initState();
    
    // Initialize form based on mode
    if (widget.mode == FormMode.edit && widget.mascotaId != null) {
      _loadExistingMascota();
    } else {
      form = _buildForm(null);
    }
  }
  
  FormGroup _buildForm(Mascota? existing) {
    return FormGroup({
      'nombre': FormControl<String>(
        value: existing?.nombre ?? '',
        validators: [
          Validators.required,
          Validators.maxLength(50),
        ],
      ),
      'especie': FormControl<Especie>(
        value: existing?.especie ?? Especie.perro,
        validators: [Validators.required],
      ),
      'raza': FormControl<String>(
        value: existing?.raza,
        validators: [Validators.maxLength(50)],
      ),
      'sexo': FormControl<Sexo>(
        value: existing?.sexo ?? Sexo.macho,
        validators: [Validators.required],
      ),
      'fechaNacimiento': FormControl<DateTime>(
        value: existing?.fechaNacimiento,
        validators: [
          _MaxDateValidator(DateTime.now()),
        ],
      ),
      'peso': FormControl<double>(
        value: existing?.peso,
        validators: [
          Validators.min(0.01),
          Validators.max(999.99),
        ],
      ),
      'propietarioId': FormControl<String>(
        value: existing?.propietarioId ?? '',
        validators: [Validators.required],
      ),
      'fotoPath': FormControl<String>(
        value: existing?.fotoPath,
        // Optional field, no validators
      ),
    });
  }
  
  Future<void> _loadExistingMascota() async {
    final mascota = await ref.read(
      mascotaDetailProvider(widget.mascotaId!).future,
    );
    setState(() {
      form = _buildForm(mascota);
    });
  }
  
  Future<void> _onSubmit() async {
    // Mark all fields as touched to show errors
    form.markAllAsTouched();
    
    if (!form.valid) {
      // Scroll to first error
      _scrollToFirstError();
      return;
    }
    
    final formData = MascotaFormData.fromForm(form.value);
    final controller = ref.read(mascotaFormControllerProvider.notifier);
    
    if (widget.mode == FormMode.create) {
      await controller.createMascota(formData);
    } else {
      await controller.updateMascota(widget.mascotaId!, formData);
    }
    
    // Listen to controller state
    ref.listen<AsyncValue<void>>(
      mascotaFormControllerProvider,
      (previous, next) {
        next.when(
          data: (_) {
            // Success: navigate back with snackbar
            context.goToMascotasList();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  widget.mode == FormMode.create
                      ? 'Mascota registrada exitosamente'
                      : 'Mascota actualizada exitosamente',
                ),
                backgroundColor: Colors.green,
              ),
            );
          },
          loading: () {
            // Show loading indicator (handled in UI)
          },
          error: (error, stack) {
            // Show error snackbar
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: $error'),
                backgroundColor: Colors.red,
              ),
            );
          },
        );
      },
    );
  }
  
  void _scrollToFirstError() {
    // Find first invalid field and scroll to it
    final firstInvalidKey = form.controls.keys.firstWhere(
      (key) => form.control(key).invalid,
      orElse: () => '',
    );
    
    if (firstInvalidKey.isNotEmpty) {
      // TODO: Implement scroll to field
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mode == FormMode.create
              ? 'Nueva Mascota'
              : 'Editar Mascota',
        ),
      ),
      body: ReactiveForm(
        formGroup: form,
        child: _buildFormBody(),
      ),
    );
  }
  
  Widget _buildFormBody() {
    // Form UI implementation (deferred to tasks phase)
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Form fields will be implemented in tasks phase
        ],
      ),
    );
  }
}
```

### Custom Validators

```dart
// lib/core/forms/custom_validators.dart

import 'package:reactive_forms/reactive_forms.dart';

/// Validates that date is not in the future
class _MaxDateValidator extends Validator<dynamic> {
  final DateTime maxDate;
  
  const _MaxDateValidator(this.maxDate);
  
  @override
  Map<String, Object>? validate(AbstractControl<dynamic> control) {
    if (control.value == null) return null;
    
    if (control.value is! DateTime) {
      return {'invalidType': true};
    }
    
    final date = control.value as DateTime;
    if (date.isAfter(maxDate)) {
      return {
        'maxDate': {
          'maxDate': maxDate.toIso8601String(),
          'actual': date.toIso8601String(),
        },
      };
    }
    
    return null;
  }
}

/// Validates that value is a valid decimal number with max 2 decimal places
class DecimalValidator extends Validator<dynamic> {
  final int maxDecimalPlaces;
  
  const DecimalValidator({this.maxDecimalPlaces = 2});
  
  @override
  Map<String, Object>? validate(AbstractControl<dynamic> control) {
    if (control.value == null) return null;
    
    final value = control.value.toString();
    final parts = value.split('.');
    
    if (parts.length > 1 && parts[1].length > maxDecimalPlaces) {
      return {
        'maxDecimalPlaces': {
          'max': maxDecimalPlaces,
          'actual': parts[1].length,
        },
      };
    }
    
    return null;
  }
}
```

### Validation Error Messages

```dart
// lib/core/forms/validation_messages.dart

class ValidationMessages {
  static Map<String, String Function(Object)> get spanish => {
    ValidationMessage.required: (_) => 'Este campo es requerido',
    ValidationMessage.email: (_) => 'Email inválido',
    ValidationMessage.maxLength: (error) {
      final map = error as Map<String, dynamic>;
      return 'Máximo ${map['maxLength']} caracteres';
    },
    ValidationMessage.minLength: (error) {
      final map = error as Map<String, dynamic>;
      return 'Mínimo ${map['minLength']} caracteres';
    },
    ValidationMessage.min: (error) {
      final map = error as Map<String, dynamic>;
      return 'Valor mínimo: ${map['min']}';
    },
    ValidationMessage.max: (error) {
      final map = error as Map<String, dynamic>;
      return 'Valor máximo: ${map['max']}';
    },
    'maxDate': (error) {
      return 'La fecha no puede ser futura';
    },
    'maxDecimalPlaces': (error) {
      final map = error as Map<String, dynamic>;
      return 'Máximo ${map['max']} decimales';
    },
  };
}
```

---

## UI Components Specification

### Reusable Widgets

#### 1. MascotaCard

```dart
// lib/features/mascotas/presentation/widgets/mascota_card.dart

/// Displays mascota info in a card format
/// Used in list view (tablet/mobile) and search results
class MascotaCard extends StatelessWidget {
  final Mascota mascota;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  
  const MascotaCard({
    Key? key,
    required this.mascota,
    this.onTap,
    this.onEdit,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Photo avatar (40x40)
              _buildAvatar(),
              const SizedBox(width: 16),
              
              // Mascota info (flexible)
              Expanded(
                child: _buildInfo(),
              ),
              
              // Action buttons
              _buildActions(context),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 20,
      backgroundImage: mascota.fotoPath != null
          ? NetworkImage(mascota.fotoPath!)
          : null,
      child: mascota.fotoPath == null
          ? Text(_getEmojiIcon())
          : null,
    );
  }
  
  Widget _buildInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          mascota.nombre,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${mascota.especie.displayName} | ${mascota.sexo.displayName}',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
        if (mascota.peso != null)
          Text(
            '${mascota.peso!.toStringAsFixed(1)} kg',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
      ],
    );
  }
  
  Widget _buildActions(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.visibility),
          onPressed: onTap,
          tooltip: 'Ver detalle',
        ),
        if (onEdit != null)
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: onEdit,
            tooltip: 'Editar',
          ),
      ],
    );
  }
  
  String _getEmojiIcon() {
    switch (mascota.especie) {
      case Especie.perro:
        return '🐕';
      case Especie.gato:
        return '🐈';
      case Especie.ave:
        return '🦜';
      case Especie.reptil:
        return '🦎';
      case Especie.roedor:
        return '🐹';
      case Especie.otro:
        return '🐾';
    }
  }
}
```

#### 2. MascotaSearchBar

```dart
// lib/features/mascotas/presentation/widgets/mascota_search_bar.dart

/// Debounced search bar for mascota nombres
class MascotaSearchBar extends ConsumerStatefulWidget {
  const MascotaSearchBar({Key? key}) : super(key: key);
  
  @override
  ConsumerState<MascotaSearchBar> createState() => _MascotaSearchBarState();
}

class _MascotaSearchBarState extends ConsumerState<MascotaSearchBar> {
  final _controller = TextEditingController();
  Timer? _debounceTimer;
  
  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }
  
  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      ref.read(searchQueryProvider.notifier).state = query;
    });
  }
  
  void _clearSearch() {
    _controller.clear();
    ref.read(searchQueryProvider.notifier).state = '';
  }
  
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _onSearchChanged,
      decoration: InputDecoration(
        hintText: 'Buscar por nombre...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: _clearSearch,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
```

#### 3. PropietarioDropdown

```dart
// lib/features/mascotas/presentation/widgets/propietario_dropdown.dart

/// Searchable dropdown for propietario selection
class PropietarioDropdown extends ConsumerWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool enabled;
  
  const PropietarioDropdown({
    Key? key,
    this.value,
    required this.onChanged,
    this.enabled = true,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propietariosAsync = ref.watch(propietariosListProvider);
    
    return propietariosAsync.when(
      data: (propietarios) => DropdownButtonFormField<String>(
        value: value,
        onChanged: enabled ? onChanged : null,
        decoration: const InputDecoration(
          labelText: 'Propietario *',
          border: OutlineInputBorder(),
        ),
        items: [
          const DropdownMenuItem(
            value: null,
            child: Text('Seleccionar propietario...'),
          ),
          ...propietarios.map((p) => DropdownMenuItem(
            value: p.id,
            child: Text('${p.nombre} (DNI: ${p.dni})'),
          )),
        ],
      ),
      loading: () => const CircularProgressIndicator(),
      error: (err, stack) => Text('Error: $err'),
    );
  }
}
```

#### 4. ConfirmDeleteDialog

```dart
// lib/features/mascotas/presentation/widgets/confirm_delete_dialog.dart

/// Confirmation dialog for soft delete operation
class ConfirmDeleteDialog extends StatelessWidget {
  final String mascotaNombre;
  final VoidCallback onConfirm;
  
  const ConfirmDeleteDialog({
    Key? key,
    required this.mascotaNombre,
    required this.onConfirm,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning, color: Colors.orange),
          SizedBox(width: 8),
          Text('Confirmar Baja de Mascota'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '¿Está seguro de dar de baja a $mascotaNombre?',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          Text(
            'Esta acción se puede revertir desmarcando "Solo Activas".',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop();
            onConfirm();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
          ),
          child: const Text('Confirmar Baja'),
        ),
      ],
    );
  }
  
  /// Static helper to show dialog
  static Future<void> show(
    BuildContext context, {
    required String mascotaNombre,
    required VoidCallback onConfirm,
  }) {
    return showDialog(
      context: context,
      builder: (context) => ConfirmDeleteDialog(
        mascotaNombre: mascotaNombre,
        onConfirm: onConfirm,
      ),
    );
  }
}
```

---

## State Management Flow

### Complete Data Flow Diagram

```
┌────────────────────────────────────────────────────┐
│                  USER ACTION                       │
│  (tap button, type in search, select dropdown)    │
└────────────────────────────────────────────────────┘
                       │
                       ▼
┌────────────────────────────────────────────────────┐
│              ConsumerWidget                        │
│  ref.read(provider.notifier).method()              │
└────────────────────────────────────────────────────┘
                       │
                       ▼
┌────────────────────────────────────────────────────┐
│         Riverpod Provider (Notifier)               │
│  - Updates local state                             │
│  - Calls repository method                         │
└────────────────────────────────────────────────────┘
                       │
                       ▼
┌────────────────────────────────────────────────────┐
│           Repository (Domain Layer)                │
│  - Validates business rules                        │
│  - Calls DAO method                                │
└────────────────────────────────────────────────────┘
                       │
                       ▼
┌────────────────────────────────────────────────────┐
│              DAO (Data Layer)                      │
│  - Executes Drift query                            │
│  - Returns Stream or Future                        │
└────────────────────────────────────────────────────┘
                       │
                       ▼
┌────────────────────────────────────────────────────┐
│          Drift Database (IndexedDB)                │
│  - Writes to IndexedDB                             │
│  - Emits stream update                             │
└────────────────────────────────────────────────────┘
                       │
                       ▼
┌────────────────────────────────────────────────────┐
│      Stream Provider (mascotasListProvider)        │
│  - Receives new data from stream                   │
│  - Notifies all listeners                          │
└────────────────────────────────────────────────────┘
                       │
                       ▼
┌────────────────────────────────────────────────────┐
│         ConsumerWidget.build() Rebuilds            │
│  - New data rendered in UI                         │
│  - Loading states cleared                          │
└────────────────────────────────────────────────────┘
```

### AsyncValue Patterns for Loading/Error/Data

```dart
// Pattern 1: Stream Provider (List Page)
@override
Widget build(BuildContext context, WidgetRef ref) {
  final mascotasAsync = ref.watch(mascotasListProvider);
  
  return mascotasAsync.when(
    data: (mascotas) {
      if (mascotas.isEmpty) {
        return _buildEmptyState();
      }
      return _buildMascotasList(mascotas);
    },
    loading: () => const Center(
      child: CircularProgressIndicator(),
    ),
    error: (error, stack) => Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text('Error: $error'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref.refresh(mascotasListProvider),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    ),
  );
}

// Pattern 2: Future Provider (Detail Page)
@override
Widget build(BuildContext context, WidgetRef ref) {
  final mascotaAsync = ref.watch(mascotaDetailProvider(widget.mascotaId));
  
  return Scaffold(
    appBar: AppBar(
      title: mascotaAsync.maybeWhen(
        data: (mascota) => Text(mascota?.nombre ?? 'Mascota'),
        orElse: () => const Text('Cargando...'),
      ),
    ),
    body: mascotaAsync.when(
      data: (mascota) {
        if (mascota == null) {
          return _buildNotFoundState();
        }
        return _buildDetailView(mascota);
      },
      loading: () => _buildLoadingSkeleton(),
      error: (error, stack) => _buildErrorState(error),
    ),
  );
}

// Pattern 3: Notifier Provider (Form Submission)
final formState = ref.watch(mascotaFormControllerProvider);

ElevatedButton(
  onPressed: formState.isLoading ? null : _onSubmit,
  child: formState.isLoading
      ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : const Text('Guardar Mascota'),
)
```

---

## Error Handling & Loading States

### Error Categories

| Error Type | UI Response | User Action |
|------------|-------------|-------------|
| **Network Timeout** | Snackbar: "Conexión lenta. Reintentando..." | Auto-retry 3x |
| **Validation Error** | Inline field error messages | Fix form and resubmit |
| **Not Found (404)** | Empty state: "Mascota no encontrada" | Return to list |
| **Permission Denied** | Snackbar: "No tiene permisos" | Dismiss, disable action |
| **Database Error** | Error screen with retry button | Manual retry |
| **Unexpected Error** | Error dialog with stack trace (dev mode) | Report bug |

### Loading States

```dart
// Skeleton loader for detail page
Widget _buildLoadingSkeleton() {
  return Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Photo skeleton
        Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(100),
            ),
          ),
        ),
        const SizedBox(height: 16),
        
        // Text skeletons
        _buildTextSkeleton(width: 150, height: 24),
        const SizedBox(height: 8),
        _buildTextSkeleton(width: 200, height: 18),
        const SizedBox(height: 8),
        _buildTextSkeleton(width: 100, height: 18),
      ],
    ),
  );
}

Widget _buildTextSkeleton({required double width, required double height}) {
  return Shimmer.fromColors(
    baseColor: Colors.grey[300]!,
    highlightColor: Colors.grey[100]!,
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
      ),
    ),
  );
}
```

---

## Next Steps

### Implementation Tasks Breakdown

The following will be decomposed into detailed tasks in the **sdd-tasks** phase:

1. **Core Infrastructure (Priority: Critical)**
   - Set up Riverpod code generation
   - Configure GoRouter with routes
   - Create responsive breakpoints utility
   - Implement database providers

2. **List Page (Priority: High)**
   - MascotasListPage UI (desktop/tablet/mobile)
   - MascotaCard widget
   - Search bar with debounce
   - Pagination controls
   - Filter dropdown (propietario)
   - Active/Inactive toggle

3. **Detail Page (Priority: High)**
   - MascotaDetailPage UI (responsive)
   - Age calculation utility
   - Status badge component
   - Action buttons with permissions

4. **Form Page (Priority: Critical)**
   - MascotaFormPage UI (responsive)
   - Reactive Forms integration
   - Custom validators
   - Propietario searchable dropdown
   - Form submission flow

5. **Providers & State Management (Priority: Critical)**
   - Repository providers
   - List stream provider
   - Detail future provider
   - Form controller notifier
   - UI state providers

6. **Testing (Priority: High)**
   - Unit tests for providers
   - Widget tests for components
   - Integration tests for flows
   - Golden tests for responsive layouts

7. **Accessibility (Priority: Medium)**
   - Semantic labels
   - Keyboard navigation
   - Screen reader support
   - High contrast mode

8. **Performance Optimization (Priority: Low)**
   - List virtualization (lazy loading)
   - Image caching
   - Provider auto-dispose tuning

---

## Open Questions

- [ ] **Photo Upload:** Should we implement photo upload in MVP, or defer to future iteration? Current design shows placeholder.
- [ ] **Pagination Strategy:** Infinite scroll vs page numbers? Mobile uses infinite scroll, desktop uses pages. Is this acceptable?
- [ ] **Propietario Module Dependency:** When will Propietario module be available? Currently using mock data.
- [ ] **Accessibility Compliance:** Do we need WCAG 2.1 AA compliance for MVP, or can we defer some improvements?
- [ ] **Offline Behavior:** How should the app behave when IndexedDB quota is full? Show warning? Auto-cleanup?

---

## Design Approval Checklist

- [x] Responsive layouts defined for 3 breakpoints
- [x] 8 user scenarios documented in Given-When-Then format
- [x] GoRouter routes configured
- [x] Riverpod provider architecture documented
- [x] Reactive Forms structure defined
- [x] UI components specified
- [x] State management flow clarified
- [x] Error handling strategy defined
- [ ] Accessibility requirements defined (deferred to tasks)
- [ ] Performance benchmarks defined (deferred to tasks)

---

**Status:** Ready for Tasks Phase  
**Next Artifact:** `06-tasks.md` (decomposition into implementable units)
