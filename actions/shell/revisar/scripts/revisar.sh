#!/usr/bin/env bash
# Resuelve los patrones de $ARCHIVOS dentro de $DIRECTORIO y corre shellcheck sobre todos los archivos.
set -euo pipefail
set -f

if [[ ! "$SEVERIDAD" =~ ^(error|warning|info|style)$ ]]; then
  echo "::error::La entrada 'severidad' debe ser error, warning, info o style: '$SEVERIDAD'."
  exit 1
fi
cd -- "$DIRECTORIO"

lista=()
hay_patrones=false
while IFS= read -r patron; do
  patron="${patron%$'\r'}"
  patron="${patron#"${patron%%[![:space:]]*}"}"
  patron="${patron%"${patron##*[![:space:]]}"}"
  [ -n "$patron" ] || continue
  hay_patrones=true
  mapfile -t encontrados < <(set +f; compgen -G "$patron" || true)
  if [ "${#encontrados[@]}" -eq 0 ]; then
    echo "::error::El patrón '$patron' no coincide con ningún archivo."
    exit 1
  fi
  lista+=("${encontrados[@]}")
done <<< "$ARCHIVOS"

if ! $hay_patrones; then
  echo "::error::La entrada 'archivos' está vacía."
  exit 1
fi
shellcheck --severity="$SEVERIDAD" -- "${lista[@]}"
