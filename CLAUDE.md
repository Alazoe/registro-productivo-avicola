# Registro Productivo Avícola

## Stack
- **Frontend:** vanilla JS + HTML en un único archivo por app — sin frameworks, sin bundler, sin npm
- **Backend:** Supabase — PostgreSQL + Row Level Security + Edge Functions (Deno/TypeScript)
- **Email:** Resend API vía Edge Function `alerta-produccion`
- **Deploy:** GitHub Pages desde rama `main` → `avivet.cl/registro-productivo-avicola/`

## Esquema de la base
Tablas, columnas y errores ya ocurridos: @docs/ESQUEMA.md. Antes de escribir SQL o una consulta con columnas nuevas, revisarlo; si una migración cambia una tabla, actualizarlo en el mismo commit.

## Estructura
```
src/curvas.js          ← curvas de postura y pctEsperado (app y dashboard; subir ?v=N si cambia)
src/shared.js          ← común a producción y módulo (Supabase, sesión, resolverOwner, hoy/fmtFecha/toast)
src/supabase/          ← app nueva: una URL, todos los productores, auth real
migrations/            ← migraciones SQL numeradas + ledger (README.md); schema_migrations registra lo aplicado
supabase/functions/    ← Edge Functions (alerta-produccion, aviso-invitacion)
src/avicolas/<nombre>/ ← apps GAS heredadas: una URL por productor (en mantención)
dashboard.html         ← Monitor de Producción del asesor (Supabase): todos los productores, resumen semanal/mensual, exportación
```

## Reglas IMPORTANTES
- NUNCA agregar frameworks, librerías npm ni bundlers. La app es vanilla JS por decisión de diseño. (Chart.js y sus plugins por CDN sí se usan: el dashboard carga `chartjs-plugin-annotation` para la banda y las notas de la curva de postura.)
- Los KPIs se calculan siempre client-side en `index.html`. No hay API intermediaria.
- Las Edge Functions (TypeScript Deno) viven en `supabase/functions/<nombre>/index.ts` (fuente de verdad). Se despliegan pegando ese archivo en el Dashboard → Edge Functions, o con `scripts/deploy-functions.sh` (Supabase CLI, opcional).
- Cambios de base de datos: SIEMPRE como migración numerada en `migrations/NNN_nombre.sql` (idempotente, con guarda de orden y auto-registro en `schema_migrations`; ver `migrations/README.md`). Nunca SQL suelto en otras carpetas.
- El módulo de bodega NO descarga `registros`: los agregados (stock por tamaño, cuadre, alimento) los calcula la función SQL `stock_resumen` (`migrations/009_stock_resumen.sql`, security invoker → RLS aplica). Si cambias columnas que entran en esos totales, actualiza la función, no el JS. `p_hoy` se pasa desde el cliente en hora local.
- `src/shared.js` se carga con `<script src="../shared.js?v=N">` DESPUÉS de supabase-js y ANTES del script de la app. Si cambias shared.js, sube el `?v=N` en las dos apps para que el navegador no use la copia en caché. Las funciones de sesión, `resolverOwner`, `hoy`, `fmtFecha` y `toast` viven SOLO ahí: no las redeclares en una app (el CI lo detecta).
- Antes de subir cambios a las apps, correr `python3 scripts/validar-apps.py` (es lo mismo que corre el CI en cada PR). Si falla, el PR queda en rojo.
- NUNCA incluir la `SUPABASE_KEY` (anon key) como secreto — es pública por diseño de Supabase RLS.

## No obvio
- Fechas SIEMPRE en hora local: `d.toLocaleDateString('en-CA')` (YYYY-MM-DD). NUNCA `toISOString().slice(0,10)` para fechas de negocio — es UTC y en Chile desde ~21:00 devuelve el día siguiente (marcaba lotes al día como atrasados). `toISOString()` solo para timestamps (`updated_at`).
- El dashboard usa las políticas RLS `vet_admin_lotes` / `vet_admin_registros` (SELECT para el correo del asesor). Las políticas `*_read_public` (`USING (true)`) se eliminaron: rompían el aislamiento entre productores.
- `verificarAlertas()` es fire-and-forget: se llama sin `await` en `guardarRegistro`. Si falla, queda en `console.warn` sin interrumpir el flujo.
- RLS en Supabase garantiza aislamiento: cada usuario ve y modifica solo sus propios `lotes` y `registros`.
- El remitente de email (`ALERTA_FROM`) debe ser un dominio verificado en Resend. `onboarding@resend.dev` solo funciona en modo test de Resend.
- GitHub Pages sirve la raíz del repo públicamente — no incluir archivos con credenciales reales.

## Alertas por email
Edge Function `alerta-produccion` activa desde 2026-04-29. Secrets ya configurados en Supabase:
- `RESEND_API_KEY` ✅
- `ALERTA_EMAIL` → `andres.lazomv@outlook.com` ✅
- `ALERTA_FROM` → `alertas@avivet.cl` ✅

Condiciones que disparan alerta: mortalidad > 0,30% del lote, o caída de postura > 3% en un día.

## Líneas genéticas disponibles
Hy-line Brown, Lohmann Brown, Bovans Brown, ISA Brown — curvas de postura en `src/curvas.js` (app y dashboard). Una línea sin curva (Nick Brown, ISA, Bovans) o una semana fuera de la tabla muestra «sin curva»; no se compara contra otra línea.
