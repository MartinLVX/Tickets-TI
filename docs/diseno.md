# App de tickets de TI · Diseño (paso 1)

## Roles
| Rol | Qué puede hacer |
|---|---|
| **Usuario** (~200) | Crear tickets, ver solo los suyos, comentar, adjuntar archivos |
| **Técnico** (3) | Ver todos los tickets, recibir avisos en tiempo real, tomar tickets, cambiar estado/prioridad, notas internas |
| **Admin** | Lo mismo que técnico + asignar roles y administrar categorías |

Todos entran con su cuenta de Microsoft 365. El primer inicio de sesión crea su perfil como *usuario*; un admin promueve a los técnicos.

## Flujo de un ticket
`abierto` → (un técnico lo toma) → `en_proceso` ⇄ `en_espera` (esperando al usuario) → `resuelto` → `cerrado`

"Tomar" es atómico: si dos técnicos pulsan a la vez, solo uno lo obtiene y el otro ve "ya fue tomado".

## Pantallas
**Para usuarios**
1. **Inicio de sesión** – un solo botón "Entrar con Microsoft".
2. **Nuevo ticket** – título, categoría, prioridad, descripción, adjuntos (arrastrar y soltar, máx. 10 MB c/u).
3. **Mis tickets** – lista con folio, estado (color), técnico asignado y última actualización.
4. **Detalle del ticket** – conversación con TI, adjuntos e historial de cambios.

**Para TI**
5. **Panel de TI** – tres columnas: *Sin asignar* · *Mis tickets* · *Todos*. Los tickets nuevos aparecen al instante con sonido y notificación del navegador. Filtros por categoría, prioridad y estado.
6. **Detalle (vista TI)** – botón **Tomar**, cambio de estado/prioridad, respuesta pública o nota interna.
7. **Administración** – usuarios y roles, categorías.

## Notificaciones
- **Tiempo real (TI):** Supabase Realtime sobre la tabla `tickets` y `comentarios`.
- **Correo:** al usuario cuando su ticket es tomado, cambia de estado o recibe respuesta; a TI cuando el usuario comenta. Se envían desde la tabla `historial` con una Edge Function usando la cuenta de Microsoft 365 (Graph API) — se configura en el paso 3.

## Base de datos
Archivo: `supabase/migrations/20261207000000_esquema_inicial.sql`

Tablas: `perfiles`, `categorias`, `tickets`, `comentarios`, `adjuntos`, `historial`. Bucket privado `adjuntos` en Storage. Seguridad por fila (RLS): cada usuario solo ve sus tickets; las notas internas solo las ve TI.

Probado en Postgres 16: un usuario crea un ticket y solo ve los suyos; un usuario no puede tomar tickets ni cambiarse el rol; de dos técnicos que toman el mismo ticket solo uno lo obtiene; el historial registra creación, cambio de estado y asignación.

## Tecnología
- **Next.js** (React) + Tailwind para la interfaz.
- **Supabase** (Postgres, Auth con Azure/Entra ID, Storage, Realtime) corriendo local con Docker; después se mueve igual a su servidor.
