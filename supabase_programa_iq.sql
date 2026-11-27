-- ============================================================
-- Programa IQ · Tabla quirúrgica Oftalmología HGGB
-- Pegar completo en Supabase → SQL Editor → Run
-- Crea las tablas compartidas, seguridad (solo usuarios con login),
-- tiempo real y un registro de quién hizo cada cambio.
-- ============================================================

-- 1) Pacientes programados (una fila por paciente en la tabla del día)
create table if not exists public.iq_rows (
  id          text primary key,
  fecha       date not null,
  pab         text not null,               -- MB OFTA, CMA 01, CMA 02...
  pos         int  not null default 0,     -- orden dentro del pabellón (#)
  data        jsonb not null,              -- todos los campos de la fila
  updated_at  timestamptz not null default now(),
  updated_by  text
);
create index if not exists iq_rows_fecha_idx on public.iq_rows (fecha);

-- 2) Pabellones abiertos por día (para que ambos vean MB OFTA, CMA 01, CMA 02...)
create table if not exists public.iq_blocks (
  fecha       date not null,
  pab         text not null,
  area        text not null default 'CMA',
  orden       int  not null default 0,
  def         jsonb not null default '{}'::jsonb,  -- cirujano/ayudante "para todos"
  updated_at  timestamptz not null default now(),
  updated_by  text,
  primary key (fecha, pab)
);

-- 3) Registro de cambios (quién agregó, movió, editó o eliminó)
create table if not exists public.iq_log (
  id       bigint generated always as identity primary key,
  at       timestamptz not null default now(),
  email    text,
  accion   text,
  fecha    date,
  pab      text,
  row_id   text,
  paciente text,
  detalle  text
);
create index if not exists iq_log_at_idx on public.iq_log (at desc);

-- Marca automática de fecha y usuario
create or replace function public.iq_touch() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.updated_at := now();
  new.updated_by := coalesce(auth.jwt() ->> 'email', new.updated_by);
  return new;
end $$;

drop trigger if exists iq_rows_touch on public.iq_rows;
create trigger iq_rows_touch before insert or update on public.iq_rows
for each row execute function public.iq_touch();
drop trigger if exists iq_blocks_touch on public.iq_blocks;
create trigger iq_blocks_touch before insert or update on public.iq_blocks
for each row execute function public.iq_touch();

-- Registro automático de cada cambio
create or replace function public.iq_audit() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record; acc text; det text := null;
begin
  if tg_op = 'DELETE' then r := old; acc := 'eliminó';
  elsif tg_op = 'INSERT' then r := new; acc := 'agregó';
  else
    r := new;
    if old.pos is distinct from new.pos or old.pab is distinct from new.pab or old.fecha is distinct from new.fecha then
      acc := 'movió';
      det := format('%s #%s → %s %s #%s', old.fecha, old.pos, new.fecha, new.pab, new.pos);
    elsif old.data is distinct from new.data then acc := 'editó';
    else return null; end if;
  end if;
  insert into public.iq_log(email, accion, fecha, pab, row_id, paciente, detalle)
  values (auth.jwt() ->> 'email', acc, r.fecha, r.pab, r.id, r.data ->> 'nombre', det);
  return null;
end $$;

drop trigger if exists iq_rows_audit on public.iq_rows;
create trigger iq_rows_audit after insert or update or delete on public.iq_rows
for each row execute function public.iq_audit();

-- Seguridad: solo usuarios con sesión iniciada pueden leer y escribir
alter table public.iq_rows   enable row level security;
alter table public.iq_blocks enable row level security;
alter table public.iq_log    enable row level security;

drop policy if exists "iq_rows usuarios" on public.iq_rows;
create policy "iq_rows usuarios" on public.iq_rows
  for all to authenticated using (true) with check (true);

drop policy if exists "iq_blocks usuarios" on public.iq_blocks;
create policy "iq_blocks usuarios" on public.iq_blocks
  for all to authenticated using (true) with check (true);

drop policy if exists "iq_log leer" on public.iq_log;
create policy "iq_log leer" on public.iq_log
  for select to authenticated using (true);
-- (nadie escribe el registro a mano: lo llena el trigger)

revoke all on public.iq_rows, public.iq_blocks, public.iq_log from anon;

-- Tiempo real (los cambios de un computador aparecen en el otro al instante)
alter table public.iq_rows   replica identity full;
alter table public.iq_blocks replica identity full;
do $$ begin
  begin alter publication supabase_realtime add table public.iq_rows;   exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.iq_blocks; exception when duplicate_object then null; end;
end $$;
