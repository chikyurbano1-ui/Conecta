#!/usr/bin/env bash
# Ejecuta las migraciones y pruebas en una base vacía.
# Uso: DATABASE_URL=postgres://... ./supabase/tests/run.sh   (NUNCA la base real)
set -euo pipefail
cd "$(dirname "$0")/.."
for f in tests/00_simulacion_supabase.sql migrations/*.sql tests/01_seguridad.sql; do
  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -o /dev/null -f "$f"
done
echo "TODAS LAS PRUEBAS PASARON"
