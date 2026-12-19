#!/usr/bin/env bash
# Corre $INSTALAR, luego $COMANDOS y, si no está vacío, $AUDITAR; cada fase en su grupo del log.
set -euo pipefail

fase() {
  local nombre="$1" comandos="$2"
  [ -n "$comandos" ] || return 0
  echo "::group::$nombre"
  if ! bash -eo pipefail -c "$comandos"; then
    echo "::endgroup::"
    echo "::error::Falló la fase '$nombre'"
    exit 1
  fi
  echo "::endgroup::"
}

fase "Instalar" "${INSTALAR:-}"
fase "Comandos" "${COMANDOS:-}"
fase "Auditoría" "${AUDITAR:-}"
