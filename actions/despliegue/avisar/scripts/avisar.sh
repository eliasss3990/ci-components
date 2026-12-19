#!/usr/bin/env bash
# Dispara el workflow $WORKFLOW de $REPOSITORIO con los parámetros de $PARAMETROS.
set -euo pipefail
set -f

if [[ ! "$REPOSITORIO" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ || "$REPOSITORIO" =~ (^|/)\.+(/|$) ]]; then
  echo "::error::La entrada 'repositorio' debe ser 'propietario/nombre': '$REPOSITORIO'."
  exit 1
fi
if [[ ! "$WORKFLOW" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*\.ya?ml$ ]]; then
  echo "::error::La entrada 'workflow' debe ser un archivo .yml o .yaml: '$WORKFLOW'."
  exit 1
fi
if [ -z "${GH_TOKEN:-}" ]; then
  echo "::error::Falta 'token'."
  exit 1
fi

campos=(-f "ref=$RAMA")
while IFS= read -r linea; do
  linea="${linea%$'\r'}"
  [ -n "${linea//[[:space:]]/}" ] || continue
  if [[ ! "$linea" =~ ^[A-Za-z0-9_-]+= ]]; then
    echo "::error::Cada parámetro debe ser 'clave=valor': '$linea'."
    exit 1
  fi
  campos+=(-f "inputs[${linea%%=*}]=${linea#*=}")
done <<< "$PARAMETROS"

gh api --method POST "repos/$REPOSITORIO/actions/workflows/$WORKFLOW/dispatches" "${campos[@]}"
echo "Aviso enviado a $REPOSITORIO ($WORKFLOW@$RAMA)."
