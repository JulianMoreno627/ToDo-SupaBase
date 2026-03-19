# TWO_DO

Aplicación de gestión de tareas en Flutter utilizando **Clean Architecture** y **Supabase**.

---

## Configuración de variables de entorno

1. Crea un archivo `.env` en la raíz del proyecto.
2. Rellena los valores:

   ```text
   SUPABASE_URL=https://TU-PROJECT-REF.supabase.co
   SUPABASE_ANON_KEY=TU-ANON-KEY-AQUI
   ```

   - `SUPABASE_URL`: en Supabase Dashboard → Project Settings → API → Project URL.
   - `SUPABASE_ANON_KEY`: en Supabase Dashboard → Project Settings → API → Project API keys → `anon` (public).

3. Asegúrate de que el archivo `.env` **no** se suba al repositorio (ya está añadido a `.gitignore`).

---

## Arrancar la app

```bash
flutter pub get
flutter run
```

---

## Estructura del proyecto

```
lib/
 ├── main.dart
 ├── core/
 │    └── theme/
 │         └── app_colors.dart
 ├── features/
 │    ├── models/
 │    │    └── task_model.dart
 │    └── repositories/
 │         └── task_repository.dart
 └── presentation/
      ├── screens/
      │    ├── home_screen.dart
      │    └── add_task_screen.dart
      └── widgets/
           └── task_card.dart
```

---

## Base de datos: tabla `tasks` en Supabase

### Script para crear la tabla

Ejecuta este script en el **SQL Editor** de Supabase:

```sql
-- Extensión UUID
create extension if not exists "uuid-ossp";

-- Tabla tasks
create table public.tasks (
  id             uuid primary key default uuid_generate_v4(),
  title          text not null,
  description    text,
  time_label     text,
  category       text default 'Healthy',
  is_completed   boolean default false,
  scheduled_date date default current_date,
  file_url       text,
  created_at     timestamp with time zone default now() not null
);

-- Índice por fecha (mejora el rendimiento de consultas por día)
create index if not exists idx_tasks_scheduled_date on public.tasks (scheduled_date);

-- Políticas RLS (permite todo a usuarios anónimos — apto para desarrollo)
alter table public.tasks enable row level security;

create policy "Allow all for anon"
  on public.tasks
  for all
  using (true)
  with check (true);
```

### Script de ejemplo para insertar tareas

```sql
insert into public.tasks (title, time_label, category, scheduled_date)
values
  ('Morning Workout',  '8 A.M',  'Healthy',   current_date),
  ('Reading Book',     '10 A.M', 'Education', current_date),
  ('Job Tasks',        '11 A.M', 'Job',        current_date),
  ('Eating Breakfast', '6 A.M',  'Healthy',   current_date);
```

---

## Supabase Storage: bucket `task-files`

La app permite adjuntar archivos (imágenes, PDFs, documentos) a cada tarea.
Los archivos se suben al bucket `task-files` y su URL pública se guarda en la columna `file_url`.

### Crear el bucket

1. Ve a **Storage** → **New bucket**.
2. Nombre: `task-files`.
3. Activa **Public bucket** ✅ y guarda.

### Política de acceso al bucket

Ejecuta en el **SQL Editor**:

```sql
create policy "Public access task-files"
  on storage.objects
  for all
  using ( bucket_id = 'task-files' )
  with check ( bucket_id = 'task-files' );
```

---

## Dependencias principales (`pubspec.yaml`)

| Paquete | Versión | Uso |
|---|---|---|
| `supabase_flutter` | ^2.5.0 | Conexión con Supabase (DB + Storage) |
| `flutter_dotenv` | ^5.1.0 | Carga de variables de entorno |
| `file_picker` | ^8.1.2 | Selector de archivos del dispositivo |
| `google_fonts` | ^6.2.1 | Tipografías |
| `intl` | ^0.19.0 | Formateo de fechas |

---

## Funcionalidades

| Funcionalidad | Descripción |
|---|---|
| 📋 Tareas del día | Lista las tareas programadas para hoy |
| 📊 Progreso semanal | Círculo de progreso con tareas completadas / pendientes |
| ✅ Completar tarea | Checkbox animado, actualiza en Supabase |
| 🗑️ Eliminar tarea | Desliza a la izquierda (swipe) para eliminar |
| ➕ Añadir tarea | Formulario con título, descripción, fecha, categoría y archivo |
| 📎 Adjuntar archivo | Abre el explorador, muestra preview y sube a Supabase Storage |
| 🔄 Pull to refresh | Desliza hacia abajo para recargar las tareas |
| 📂 Vista All Tasks | Tab 2: lista todas las tareas de la semana |
| 📈 Estadísticas | Tab 3: métricas de tareas completadas y pendientes |

---

## Validaciones del formulario

Al agregar una tarea, los siguientes campos son **obligatorios**:

- **Título** — no puede estar vacío.
- **Fecha** — debe seleccionarse en el calendario antes de confirmar.

Si alguno falta, el campo se marca en rojo y se muestra un mensaje de error.

---

## Capturas de pantalla

| Home | Agregar tarea |
|---|---|
| Círculo progreso semanal + lista de hoy | Formulario con validaciones y adjunto |