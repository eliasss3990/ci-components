#!/usr/bin/env bash
# Pruebas de actions/shell/revisar/scripts/revisar.sh con un shellcheck falso.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/actions/shell/revisar/scripts/revisar.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/proy/bin" "$tmp/proy/tests" "$tmp/proy/con espacio"
cat > "$tmp/bin/shellcheck" <<'FAKE'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$LLAMADA"
exit "${SALIDA_SHELLCHECK:-0}"
FAKE
chmod +x "$tmp/bin/shellcheck"
touch "$tmp/proy/bin/a.sh" "$tmp/proy/bin/b.sh" "$tmp/proy/tests/t.sh" "$tmp/proy/con espacio/c d.sh"
export LLAMADA="$tmp/llamada"
fallos=0
codigo=0

fallo() { echo "FALLA: $1"; fallos=$((fallos + 1)); }
correr() { # <patrones> [severidad] [directorio]
  : > "$LLAMADA"
  PATH="$tmp/bin:$PATH" ARCHIVOS="$1" SEVERIDAD="${2-style}" DIRECTORIO="${3-$tmp/proy}" "$script" > "$tmp/salida" 2>&1
  codigo=$?
}
llamada() { paste -sd'|' "$LLAMADA"; }

correr 'bin/*.sh'
[ "$codigo" -eq 0 ] || fallo "caso base (salió con $codigo)"
[ "$(llamada)" = "--severity=style|--|bin/a.sh|bin/b.sh" ] || fallo "argumentos: $(llamada)"

correr $'bin/*.sh\n\n  tests/*.sh  \r\n' warning
[ "$(llamada)" = "--severity=warning|--|bin/a.sh|bin/b.sh|tests/t.sh" ] || fallo "varios patrones, blancos y CR: $(llamada)"

correr 'con espacio/*.sh'
[ "$(llamada)" = "--severity=style|--|con espacio/c d.sh" ] || fallo "nombres con espacio: $(llamada)"

correr 'bin/*.sh' style "$tmp/proy/bin"; [ "$codigo" -eq 1 ] || fallo "el patrón se resuelve desde working-directory (salió con $codigo)"
correr '*.sh' style "$tmp/proy/bin"; [ "$codigo" -eq 0 ] || fallo "patrón relativo a working-directory (salió con $codigo)"

correr 'bin/*.sh
nada/*.sh'
[ "$codigo" -eq 1 ] || fallo "un patrón sin coincidencias debe fallar (salió con $codigo)"
grep -q "nada/\*.sh' no coincide" "$tmp/salida" || fallo "no dijo qué patrón no coincidió"
[ ! -s "$LLAMADA" ] || fallo "con un patrón sin coincidencias no debe correr shellcheck"
correr ''; [ "$codigo" -eq 1 ] || fallo "entrada vacía debe fallar"
correr $'  \n\n'; [ "$codigo" -eq 1 ] || fallo "solo blancos debe fallar"
for s in "" "Style" "todo" "error;ls"; do correr 'bin/*.sh' "$s"; [ "$codigo" -eq 1 ] || fallo "severidad inválida '$s'"; done
SALIDA_SHELLCHECK=1 correr 'bin/*.sh'; [ "$codigo" -eq 1 ] || fallo "si shellcheck falla, la acción falla (salió con $codigo)"
correr '../x' style "$tmp/proy/bin"; [ "$codigo" -eq 1 ] || fallo "un patrón fuera de la carpeta sin coincidencias falla"

[ "$fallos" -eq 0 ] && echo "shell-revisar: todos los casos pasan"
exit "$fallos"
