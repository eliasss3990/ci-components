#!/usr/bin/env bash
# Falla si el PR no sale de este repositorio o su rama no coincide con ningún patrón de $ORIGENES.
set -euo pipefail
set -f

if [ -z "$HEAD_REPO" ] || [ -z "$HEAD" ]; then
  echo "::error::Esta acción solo funciona en eventos pull_request."
  exit 1
fi
if [ "$HEAD_REPO" != "$REPO" ]; then
  echo "::error::El PR viene del repositorio '$HEAD_REPO'; solo se aceptan ramas de '$REPO'."
  exit 1
fi

coincide() {
  local patron="$1"
  # shellcheck disable=SC2053
  [[ "$HEAD" == $patron ]] || return 1
  [[ "$patron" == *'*' && "$HEAD" == "${patron%\*}" ]] && return 1
  return 0
}

hay_patrones=false
while IFS= read -r patron; do
  patron="${patron#"${patron%%[![:space:]]*}"}"
  patron="${patron%"${patron##*[![:space:]]}"}"
  [ -n "$patron" ] || continue
  hay_patrones=true
  if coincide "$patron"; then
    exit 0
  fi
done <<< "$ORIGENES"

if ! $hay_patrones; then
  echo "::error::La entrada 'origenes' está vacía."
  exit 1
fi
echo "::error::A '$BASE' solo se llega desde: $(tr '\n' ' ' <<< "$ORIGENES")(este PR viene de '$HEAD')."
exit 1
