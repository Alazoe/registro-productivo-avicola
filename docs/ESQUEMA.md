# Esquema de Supabase (schema `public`)

Leído de la base real el 27-11-2026 (information_schema + pg_constraint). `!` = NOT NULL. Si cambias una tabla con una migración, actualiza este archivo en el mismo commit.

## Errores que ya ocurrieron
- `productores` **no tiene `id`**: su clave es `user_id` (error real: `column p.id does not exist`). Se une con `lotes.user_id = productores.user_id`.
- `lotes` **no tiene `productor_id` ni `aves_inicio`**: el dueño es `user_id`, las aves iniciales son `n_aves` y `productor` es solo texto.
- La tabla de lotes se llama `lotes`, no `lotes_produccion`.

## Tablas

**lotes** — id uuid! · nombre text! · fecha_nac date! · n_aves integer · linea_genetica text · activo boolean · user_id uuid! · created_at timestamptz · productor text · ubicacion_id uuid

**registros** (diario por lote; UNIQUE lote_id+fecha) — id uuid! · lote_id uuid! · fecha date! · semana_vida integer · n_aves integer · mortalidad integer · kg_alimento numeric · n_huevos integer · chico · mediano · grande · xl · super_xl · jumbo · sucios · rotos · trizados · sangre (integer) · kg_por_ave numeric · pct_postura numeric · pct_esperado numeric · diferencia numeric · observaciones text · temp_max numeric · temp_min numeric · humedad numeric (°C/%, null = sin dato; desde Odoo, migración 012) · user_id uuid! · created_at timestamptz

**pesajes** — id uuid! · lote_id uuid! · semana integer! · fecha date · n_aves integer · promedio_kg numeric · cv_pct numeric · uniformidad numeric · rango_min numeric · rango_max numeric · fuera_rango integer · metodo text · pesos_raw text · user_id uuid! · created_at timestamptz

**productores** — user_id uuid! (PK) · nombre text! · updated_at timestamptz

**ubicaciones** — id uuid! · nombre text! · user_id uuid! · created_at timestamptz

**user_config** — user_id uuid! · config jsonb! · updated_at timestamptz

**equipo** (UNIQUE dueno_id+email_invitado) — id uuid! · dueno_id uuid! · email_invitado text! · rol text! · activo boolean! · created_at timestamptz

**notas_dia** (UNIQUE user_id+fecha) — id uuid! · user_id uuid! · fecha date! · texto text! · updated_at timestamptz

**ventas** — id uuid! · fecha date! · cliente text · bandejas numeric · sueltos integer · huevos_total integer! · precio_bandeja numeric · total_clp numeric · observaciones text · user_id uuid! · created_at timestamptz · tamano text · cajas numeric

**pedidos** — id uuid! · fecha_pedido date! · fecha_entrega date · cliente text · bandejas numeric · sueltos integer · huevos_total integer! · precio_bandeja numeric · total_clp numeric · estado text! · venta_id uuid · observaciones text · user_id uuid! · created_at timestamptz · tamano text · cajas numeric

**ajustes_stock** — id uuid! · fecha date! · tipo text! · huevos integer! · motivo text · user_id uuid! · created_at timestamptz · tamano text

**proveedores** — id uuid! · nombre text! · telefono text · user_id uuid! · created_at timestamptz

**alimento_recepciones** — id uuid! · fecha date! · proveedor_id uuid · lote text · kg numeric! · sacos numeric · precio_kg numeric · total_clp numeric · n_documento text · observaciones text · user_id uuid! · created_at timestamptz

**alimento_ajustes** — id uuid! · fecha date! · tipo text! · kg numeric! · motivo text · user_id uuid! · created_at timestamptz

**schema_migrations** — version text! · applied_at timestamptz!

**auditorias_bioseguridad** (de la app auditoria-sag en avivet-repo, mismo proyecto) — id uuid! · created_at timestamptz · establecimiento text! · responsable text · email text · telefono text · rubro text! (engorda | ponedora_a | ponedora_b | traspatio) · fecha_auditoria date · respuestas jsonb! · puntaje_global numeric · puntajes_seccion jsonb · items_cumple · items_no_cumple · items_na (integer) · con_evidencias boolean! · observaciones jsonb! · fotos jsonb!

## Relaciones
- `registros.lote_id`, `pesajes.lote_id` → `lotes.id` (ON DELETE CASCADE: borrar un lote borra sus registros y pesajes).
- `lotes.ubicacion_id` → `ubicaciones.id`; `pedidos.venta_id` → `ventas.id`; `alimento_recepciones.proveedor_id` → `proveedores.id` (todas SET NULL).
- `user_id` / `dueno_id` → `auth.users.id` en todas las tablas de productor.

## Funciones
- `stock_resumen(p_owner uuid, p_desde date, p_hasta date, p_hoy date)` — agregados de bodega (ver migración 009).
- `tiene_acceso(owner uuid)` — usada por las políticas RLS para dueño y equipo.
