#!/usr/bin/env bash
# Pruebas de actions/git/cambios/scripts/comprobar.sh con un `gh` falso.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/actions/git/cambios/scripts/comprobar.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
cat > "$tmp/bin/gh" <<'GH'
#!/usr/bin/env bash
[ -z "${FAKE_GH_FALLA:-}" ] || exit 1
printf '%s' "${FAKE_GH_SALIDA:-}"
GH
chmod +x "$tmp/bin/gh"
fallos=0

# caso <nombre> <esperado> <archivos> [patrones] [pr] [falla]
caso() {
  local nombre="$1" esperado="$2" archivos="$3" patrones="${4-^app/}" pr="${5-7}" falla="${6:-}"
  : > "$tmp/out"
  PATH="$tmp/bin:$PATH" FAKE_GH_SALIDA="$archivos" FAKE_GH_FALLA="$falla" \
    PATRONES="$patrones" PR="$pr" REPO=a/b GITHUB_OUTPUT="$tmp/out" "$script" > /dev/null 2>&1
  local obtenido
  obtenido=$(sed -n 's/^cambio=//p' "$tmp/out")
  if [ "$obtenido" != "$esperado" ]; then
    echo "FALLA: $nombre (salió '$obtenido', se esperaba '$esperado')"
    fallos=$((fallos + 1))
  fi
}

caso "un archivo coincide" true $'app/Main.kt\nserver/x.ts\n'
caso "ninguno coincide" false $'server/x.ts\ndocs/a.md\n'
caso "coincide con la segunda línea de patrones" true $'build.gradle.kts\n' $'^app/\n^build\\.gradle\\.kts$'
caso "el ancla evita falsos positivos" false $'docs/app/x.md\n'
caso "un renombrado desde un patrón cuenta" true $'server/nuevo.ts\napp/viejo.kt\n'
caso "la API falla" true "" "^app/" 7 1
caso "lista vacía" true ""
caso "sin PR" true $'server/x.ts\n' "^app/" ""
caso "sin patrones" true $'server/x.ts\n' ""
caso "patrones solo con líneas en blanco" true $'server/x.ts\n' $'\n  \n'
caso "3000 líneas puede estar truncada" true "$(seq 1 3000 | sed 's|^|server/|')"$'\n'
caso "2999 líneas sin coincidencia" false "$(seq 1 2999 | sed 's|^|server/|')"$'\n'
caso "una regex inválida corre todo" true $'app/Main.kt\n' '^app/('
caso "CRLF en los patrones se ignora" true $'app/Main.kt\n' $'^app/\r'
caso "espacios alrededor del patrón se ignoran" true $'app/Main.kt\n' '  ^app/  '

[ "$fallos" -eq 0 ] && echo "cambios: todos los casos pasan"
exit "$fallos"
