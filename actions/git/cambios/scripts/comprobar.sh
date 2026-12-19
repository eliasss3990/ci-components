#!/usr/bin/env bash
# Escribe cambio=true|false en $GITHUB_OUTPUT según si los archivos del PR coinciden con $PATRONES.
# Ante cualquier duda (sin PR, API caída, lista vacía o de 3000 o más líneas, sin patrones) escribe true.
set -uo pipefail

salida() { echo "cambio=$1" >> "$GITHUB_OUTPUT"; }
todo() { echo "$1: se corre todo."; salida true; exit 0; }

[ -n "${PR:-}" ] || todo "No es un pull request"

patrones=$(grep -v '^[[:space:]]*$' <<< "${PATRONES:-}" | paste -sd'|' -) || true
[ -n "$patrones" ] || todo "No hay patrones"

archivos=$(gh api "repos/$REPO/pulls/$PR/files" --paginate --jq '.[] | .filename, (.previous_filename // empty)') \
  || todo "No se pudo leer la lista de archivos"
[ -n "$archivos" ] || todo "Lista vacía"
# la API entrega como máximo 3000 archivos: con esa cantidad la lista puede estar truncada
[ "$(wc -l <<< "$archivos")" -lt 3000 ] || todo "Lista posiblemente truncada"

if grep -qE -- "($patrones)" <<< "$archivos"; then
  echo "Algún archivo coincide: cambio=true."
  salida true
else
  echo "Ningún archivo coincide: cambio=false."
  salida false
fi
