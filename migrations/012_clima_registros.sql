-- ══ 012_clima_registros ══ (orden obligatorio: requiere 011_vet_admin_pesajes) ══════════════
do $$ begin
  if to_regclass('public.schema_migrations') is null then
    raise exception 'Falta la tabla schema_migrations: aplica primero migrations/000_ledger.sql';
  end if;
  if not exists (select 1 from schema_migrations where version = '011_vet_admin_pesajes') then
    raise exception 'Aplica primero migrations/011_vet_admin_pesajes.sql (las migraciones van en orden)';
  end if;
end $$;

-- ══ CLIMA DEL DÍA EN REGISTROS ═══════════════════════════════════════════
-- Temperatura máxima/mínima (°C) y humedad relativa (%) del galpón ese día.
-- Las llena la sincronización desde Odoo (La Campestre: poultry.daily.record temp_max/temp_min;
-- Avícola Clarita: poultry.environment.entry max_temp/min_temp/humidity_pct). La app aún no las pide.
-- Null = sin dato (no 0). El Monitor de Producción las cruza con postura y consumo.
alter table registros add column if not exists temp_max numeric;
alter table registros add column if not exists temp_min numeric;
alter table registros add column if not exists humedad  numeric;

insert into schema_migrations (version) values ('012_clima_registros') on conflict (version) do nothing;
