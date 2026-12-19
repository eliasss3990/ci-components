#!/usr/bin/env bash
# Pruebas de actions/yaml/validar/scripts/validar.sh.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/actions/yaml/validar/scripts/validar.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/p/uno" "$tmp/p/dos"
printf 'a: 1\nb:\n  - x\n  - y\n' > "$tmp/p/uno/bueno.yml"
printf -- '---\na: 1\n---\nb: 2\n' > "$tmp/p/uno/multi.yml"
printf 'a: [sin cerrar\n' > "$tmp/p/dos/malo.yml"
printf 'a: 1\n\tb: 2\n' > "$tmp/p/dos/tabulado.yml"
printf '\xff\xfe\n' > "$tmp/p/dos/binario.yml"
fallos=0
codigo=0

fallo() { echo "FALLA: $1"; fallos=$((fallos + 1)); }
correr() { ARCHIVOS="$1" DIRECTORIO="${2-$tmp/p}" "$script" > "$tmp/salida" 2>&1; codigo=$?; }

correr 'uno/*.yml'; [ "$codigo" -eq 0 ] || fallo "YAML válido y de varios documentos (salió con $codigo)"
correr $'uno/bueno.yml\n  uno/multi.yml  \r\n'; [ "$codigo" -eq 0 ] || fallo "varios patrones con blancos"
correr 'dos/malo.yml'; [ "$codigo" -eq 1 ] || fallo "YAML roto debe fallar (salió con $codigo)"
grep -q 'file=dos/malo.yml' "$tmp/salida" || fallo "no dijo qué archivo está roto: $(cat "$tmp/salida")"
correr 'dos/tabulado.yml'; [ "$codigo" -eq 1 ] || fallo "tabulación inválida debe fallar"
correr 'dos/binario.yml'; [ "$codigo" -eq 1 ] || fallo "un archivo que no es texto debe fallar"
correr 'uno/*.yml
dos/malo.yml'; [ "$codigo" -eq 1 ] || fallo "si uno de varios falla, falla"
grep -q 'file=uno' "$tmp/salida" && fallo "no debe acusar a los archivos buenos"
correr 'nada/*.yml'; [ "$codigo" -eq 1 ] || fallo "patrón sin coincidencias debe fallar"
grep -q "nada/\*.yml' no coincide" "$tmp/salida" || fallo "no dijo qué patrón no coincidió"
correr ''; [ "$codigo" -eq 1 ] || fallo "entrada vacía debe fallar"
correr '*.yml' "$tmp/p/uno"; [ "$codigo" -eq 0 ] || fallo "patrón relativo a working-directory"

[ "$fallos" -eq 0 ] && echo "yaml-validar: todos los casos pasan"
exit "$fallos"
