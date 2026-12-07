-- =====================================================================
-- App de tickets de TI · Esquema inicial
-- Supabase (Postgres 15+). Se aplica con: supabase db reset / migration up
-- =====================================================================

-- ---------- Tipos ----------
create type public.rol_usuario   as enum ('usuario', 'tecnico', 'admin');
create type public.estado_ticket as enum ('abierto', 'en_proceso', 'en_espera', 'resuelto', 'cerrado');
create type public.prioridad     as enum ('baja', 'media', 'alta', 'urgente');

-- ---------- Perfiles (1 por cuenta de Microsoft 365) ----------
create table public.perfiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  nombre        text not null default '',
  correo        text not null,
  departamento  text,
  rol           public.rol_usuario not null default 'usuario',
  creado_en     timestamptz not null default now()
);

-- Crea el perfil automáticamente la primera vez que alguien inicia sesión
create or replace function public.crear_perfil()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.perfiles (id, nombre, correo)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name', ''),
    coalesce(new.email, '')
  );
  return new;
end $$;

create trigger al_crear_usuario
  after insert on auth.users
  for each row execute function public.crear_perfil();

-- ¿El usuario actual es técnico o admin?
create or replace function public.es_staff()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.perfiles
    where id = auth.uid() and rol in ('tecnico', 'admin')
  );
$$;

-- ---------- Categorías ----------
create table public.categorias (
  id          smallint generated always as identity primary key,
  nombre      text not null unique,
  descripcion text,
  activa      boolean not null default true
);

-- ---------- Tickets ----------
create table public.tickets (
  id              bigint generated always as identity primary key,   -- folio visible
  titulo          text not null check (char_length(titulo) between 3 and 150),
  descripcion     text not null,
  categoria_id    smallint references public.categorias (id),
  prioridad       public.prioridad not null default 'media',
  estado          public.estado_ticket not null default 'abierto',
  solicitante_id  uuid not null references public.perfiles (id),
  tecnico_id      uuid references public.perfiles (id),
  creado_en       timestamptz not null default now(),
  actualizado_en  timestamptz not null default now(),
  tomado_en       timestamptz,
  resuelto_en     timestamptz,
  cerrado_en      timestamptz
);
create index on public.tickets (solicitante_id);
create index on public.tickets (tecnico_id);
create index on public.tickets (estado);

-- ---------- Comentarios ----------
create table public.comentarios (
  id         bigint generated always as identity primary key,
  ticket_id  bigint not null references public.tickets (id) on delete cascade,
  autor_id   uuid not null references public.perfiles (id),
  cuerpo     text not null,
  interno    boolean not null default false,   -- notas solo visibles para TI
  creado_en  timestamptz not null default now()
);
create index on public.comentarios (ticket_id);

-- ---------- Adjuntos (archivo en Storage, bucket "adjuntos") ----------
create table public.adjuntos (
  id             bigint generated always as identity primary key,
  ticket_id      bigint not null references public.tickets (id) on delete cascade,
  comentario_id  bigint references public.comentarios (id) on delete cascade,
  subido_por     uuid not null references public.perfiles (id),
  ruta           text not null unique,          -- "<ticket_id>/<uuid>-<nombre>"
  nombre_archivo text not null,
  tipo_mime      text,
  tamano_bytes   bigint,
  creado_en      timestamptz not null default now()
);
create index on public.adjuntos (ticket_id);

-- ---------- Historial (auditoría y disparador de correos) ----------
create table public.historial (
  id            bigint generated always as identity primary key,
  ticket_id     bigint not null references public.tickets (id) on delete cascade,
  actor_id      uuid references public.perfiles (id),
  evento        text not null,                  -- creado | estado | asignado | prioridad
  valor_previo  text,
  valor_nuevo   text,
  creado_en     timestamptz not null default now()
);
create index on public.historial (ticket_id);

-- ---------- Triggers de tickets ----------
create or replace function public.antes_de_actualizar_ticket()
returns trigger language plpgsql as $$
begin
  new.actualizado_en := now();
  if new.estado is distinct from old.estado then
    if new.estado = 'resuelto' then new.resuelto_en := now(); end if;
    if new.estado = 'cerrado'  then new.cerrado_en  := now(); end if;
  end if;
  return new;
end $$;

create trigger tickets_antes_update
  before update on public.tickets
  for each row execute function public.antes_de_actualizar_ticket();

create or replace function public.registrar_historial()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    insert into public.historial (ticket_id, actor_id, evento, valor_nuevo)
    values (new.id, auth.uid(), 'creado', new.estado::text);
  else
    if new.estado is distinct from old.estado then
      insert into public.historial (ticket_id, actor_id, evento, valor_previo, valor_nuevo)
      values (new.id, auth.uid(), 'estado', old.estado::text, new.estado::text);
    end if;
    if new.tecnico_id is distinct from old.tecnico_id then
      insert into public.historial (ticket_id, actor_id, evento, valor_previo, valor_nuevo)
      values (new.id, auth.uid(), 'asignado', old.tecnico_id::text, new.tecnico_id::text);
    end if;
    if new.prioridad is distinct from old.prioridad then
      insert into public.historial (ticket_id, actor_id, evento, valor_previo, valor_nuevo)
      values (new.id, auth.uid(), 'prioridad', old.prioridad::text, new.prioridad::text);
    end if;
  end if;
  return new;
end $$;

create trigger tickets_historial
  after insert or update on public.tickets
  for each row execute function public.registrar_historial();

-- ---------- "Tomar" un ticket (atómico: solo uno de los técnicos lo gana) ----------
create or replace function public.tomar_ticket(p_ticket_id bigint)
returns boolean language plpgsql security definer set search_path = '' as $$
declare filas int;
begin
  if not public.es_staff() then
    raise exception 'Solo el personal de TI puede tomar tickets';
  end if;

  update public.tickets
     set tecnico_id = auth.uid(),
         estado     = 'en_proceso',
         tomado_en  = now()
   where id = p_ticket_id
     and tecnico_id is null
     and estado = 'abierto';

  get diagnostics filas = row_count;
  return filas = 1;   -- false = otro técnico ya lo tomó
end $$;

-- =====================================================================
-- Seguridad a nivel de fila (RLS)
-- =====================================================================
alter table public.perfiles    enable row level security;
alter table public.categorias  enable row level security;
alter table public.tickets     enable row level security;
alter table public.comentarios enable row level security;
alter table public.adjuntos    enable row level security;
alter table public.historial   enable row level security;

-- Perfiles: todos los usuarios internos pueden ver nombres; cada quien edita
-- solo su nombre/departamento (el rol solo lo cambia un admin).
create policy "ver perfiles" on public.perfiles
  for select to authenticated using (true);
create policy "editar mi perfil" on public.perfiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
revoke update on public.perfiles from authenticated;
grant update (nombre, departamento) on public.perfiles to authenticated;

-- Solo un admin puede cambiar el rol de alguien (usuario / tecnico / admin)
create or replace function public.asignar_rol(p_usuario uuid, p_rol public.rol_usuario)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.perfiles where id = auth.uid() and rol = 'admin') then
    raise exception 'Solo un administrador puede cambiar roles';
  end if;
  update public.perfiles set rol = p_rol where id = p_usuario;
end $$;
grant execute on function public.asignar_rol(uuid, public.rol_usuario) to authenticated;

-- Categorías: lectura para todos, cambios solo TI
create policy "ver categorias" on public.categorias
  for select to authenticated using (true);
create policy "TI administra categorias" on public.categorias
  for all to authenticated using (public.es_staff()) with check (public.es_staff());

-- Tickets
create policy "ver tickets" on public.tickets
  for select to authenticated
  using (solicitante_id = auth.uid() or public.es_staff());
create policy "crear ticket propio" on public.tickets
  for insert to authenticated
  with check (solicitante_id = auth.uid() and tecnico_id is null and estado = 'abierto');
create policy "TI actualiza tickets" on public.tickets
  for update to authenticated
  using (public.es_staff()) with check (public.es_staff());

-- Comentarios: el usuario ve y escribe comentarios públicos de sus tickets;
-- TI ve y escribe todo, incluidas notas internas.
create policy "ver comentarios" on public.comentarios
  for select to authenticated
  using (
    public.es_staff()
    or (not interno and exists (
      select 1 from public.tickets t where t.id = ticket_id and t.solicitante_id = auth.uid()))
  );
create policy "escribir comentarios" on public.comentarios
  for insert to authenticated
  with check (
    autor_id = auth.uid() and (
      public.es_staff()
      or (not interno and exists (
        select 1 from public.tickets t where t.id = ticket_id and t.solicitante_id = auth.uid()))
    )
  );

-- Adjuntos (metadatos)
create policy "ver adjuntos" on public.adjuntos
  for select to authenticated
  using (public.es_staff() or exists (
    select 1 from public.tickets t where t.id = ticket_id and t.solicitante_id = auth.uid()));
create policy "subir adjuntos" on public.adjuntos
  for insert to authenticated
  with check (subido_por = auth.uid() and (public.es_staff() or exists (
    select 1 from public.tickets t where t.id = ticket_id and t.solicitante_id = auth.uid())));

-- Historial
create policy "ver historial" on public.historial
  for select to authenticated
  using (public.es_staff() or exists (
    select 1 from public.tickets t where t.id = ticket_id and t.solicitante_id = auth.uid()));

grant execute on function public.tomar_ticket(bigint) to authenticated;

-- =====================================================================
-- Storage: bucket privado para adjuntos (máx. 10 MB por archivo)
-- =====================================================================
insert into storage.buckets (id, name, public, file_size_limit)
values ('adjuntos', 'adjuntos', false, 10485760)
on conflict (id) do nothing;

create policy "leer archivos de mis tickets" on storage.objects
  for select to authenticated
  using (bucket_id = 'adjuntos' and (
    public.es_staff() or exists (
      select 1 from public.tickets t
      where t.id::text = split_part(name, '/', 1) and t.solicitante_id = auth.uid())));

create policy "subir archivos a mis tickets" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'adjuntos' and (
    public.es_staff() or exists (
      select 1 from public.tickets t
      where t.id::text = split_part(name, '/', 1) and t.solicitante_id = auth.uid())));

-- =====================================================================
-- Tiempo real: el panel de TI escucha tickets y comentarios nuevos
-- =====================================================================
alter publication supabase_realtime add table public.tickets, public.comentarios;

-- =====================================================================
-- Datos iniciales
-- =====================================================================
insert into public.categorias (nombre, descripcion) values
  ('Equipo de cómputo',          'Computadoras, monitores, teclados, mouse'),
  ('Software',                   'Instalación o fallas de programas'),
  ('Red e internet',             'Sin conexión, Wi-Fi, VPN'),
  ('Correo y Microsoft 365',     'Outlook, Teams, OneDrive, SharePoint'),
  ('Accesos y contraseñas',      'Altas, bajas, desbloqueos, permisos'),
  ('Impresoras',                 'Impresión, escaneo, consumibles'),
  ('Otro',                       'Cualquier otra solicitud');
