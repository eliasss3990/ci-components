#!/usr/bin/env bash
# Pruebas de actions/android/sdk/scripts/calcular-cache.sh.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/actions/android/sdk/scripts/calcular-cache.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fallos=0

# caso <nombre> <código esperado> <paquetes> [RUNNER_OS] [ANDROID_HOME]
caso() {
  local nombre="$1" esperado="$2" paquetes="$3" os="${4-Linux}" home="${5-$tmp}"
  : > "$tmp/out"
  ANDROID_HOME="$home" RUNNER_OS="$os" RUNNER_ARCH=X64 PAQUETES="$paquetes" GITHUB_OUTPUT="$tmp/out" "$script" > /dev/null 2>&1
  local codigo=$?
  [ "$codigo" -eq "$esperado" ] || { echo "FALLA: $nombre (salida $codigo, se esperaba $esperado)"; fallos=$((fallos + 1)); }
}
rutas() { sed -n '/^rutas<</,/^EOF/p' "$tmp/out" | grep -c "^$tmp/"; }
clave() { sed -n 's/^clave=//p' "$tmp/out"; }

caso "una línea" 0 "platforms;android-35 build-tools;35.0.0"
[ "$(rutas)" -eq 2 ] || { echo "FALLA: una línea debía dar 2 rutas"; fallos=$((fallos + 1)); }

caso "varias líneas" 0 $'platforms;android-35\nbuild-tools;35.0.0'
[ "$(rutas)" -eq 2 ] || { echo "FALLA: dos líneas debían dar 2 rutas, dio $(rutas)"; fallos=$((fallos + 1)); }

caso "el orden no cambia la clave" 0 "build-tools;35.0.0 platforms;android-35"
otra=$(clave)
caso "misma lista" 0 "platforms;android-35 build-tools;35.0.0"
[ "$(clave)" = "$otra" ] || { echo "FALLA: el orden cambió la clave"; fallos=$((fallos + 1)); }

caso "otro sistema operativo" 0 "platforms;android-35 build-tools;35.0.0" macOS
[ "$(clave)" != "$otra" ] || { echo "FALLA: la clave no depende del sistema operativo"; fallos=$((fallos + 1)); }

caso "entrada vacía" 1 " "
caso "paquete con *" 1 "platforms;a*"
caso "ANDROID_HOME inexistente" 1 "platforms;android-35" Linux "$tmp/no-existe"

[ "$fallos" -eq 0 ] && echo "android-sdk: todos los casos pasan"
exit "$fallos"
