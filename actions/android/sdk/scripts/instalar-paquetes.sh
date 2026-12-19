#!/usr/bin/env bash
# Acepta las licencias e instala los paquetes de $PAQUETES con sdkmanager.
set -euo pipefail

read -r -d '' -a lista <<< "$PAQUETES" || true
# El SIGPIPE de `yes` al cerrar sdkmanager no es un error.
yes | sdkmanager --licenses > /dev/null || true
sdkmanager "${lista[@]}" > /dev/null
