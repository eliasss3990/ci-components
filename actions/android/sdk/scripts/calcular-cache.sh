#!/usr/bin/env bash
# Calcula las rutas y la clave del caché a partir de $PAQUETES y las deja en $GITHUB_OUTPUT.
# Debe correr después de setup-android, que fija ANDROID_HOME.
set -euo pipefail

: "${ANDROID_HOME:?ANDROID_HOME no está definido; falta preparar el SDK antes}"
[ -d "$ANDROID_HOME" ] || { echo "::error::No existe $ANDROID_HOME"; exit 1; }

read -r -d '' -a lista <<< "$PAQUETES" || true
[ "${#lista[@]}" -gt 0 ] || { echo "::error::La entrada 'paquetes' está vacía"; exit 1; }

rutas=""
for p in "${lista[@]}"; do
  [[ "$p" =~ ^[A-Za-z0-9._\;-]+$ ]] || { echo "::error::Paquete no válido: '$p'"; exit 1; }
  rutas+="${ANDROID_HOME}/${p//;//}"$'\n'
done
clave=$(printf '%s\n' "${lista[@]}" | sort | sha256sum | cut -c1-16)

{
  echo "rutas<<EOF"
  printf '%s' "$rutas"
  echo "EOF"
  echo "clave=android-sdk-${RUNNER_OS:-x}-${RUNNER_ARCH:-x}-$clave"
} >> "$GITHUB_OUTPUT"
