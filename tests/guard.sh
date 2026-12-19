#!/usr/bin/env bash
# Pruebas de actions/git/solo-desde-rama/scripts/comprobar.sh.
set -uo pipefail

script="$(dirname "$0")/../actions/git/solo-desde-rama/scripts/comprobar.sh"
fallos=0

caso() {
  local nombre="$1" esperado="$2" head="$3" origenes="$4" head_repo="${5-a/b}"
  HEAD="$head" BASE=main ORIGENES="$origenes" HEAD_REPO="$head_repo" REPO=a/b "$script" > /dev/null 2>&1
  local codigo=$?
  if [ "$codigo" -ne "$esperado" ]; then
    echo "FALLA: $nombre (salida $codigo, se esperaba $esperado)"
    fallos=$((fallos + 1))
  fi
}

lista=$'next\nhotfix/*'
caso "next pasa" 0 next "$lista"
caso "hotfix/algo pasa" 0 hotfix/algo "$lista"
caso "hotfix/a/b pasa" 0 hotfix/a/b "$lista"
caso "una rama cualquiera falla" 1 feat/x "$lista"
caso "un fork falla" 1 next "$lista" fork/b
caso "hotfixx no coincide con hotfix/*" 1 hotfixx "$lista"
caso "hotfix/ vacío no coincide con hotfix/*" 1 hotfix/ "$lista"
caso "next2 no coincide con next" 1 next2 "$lista"
caso "lista vacía falla" 1 next ""
caso "líneas en blanco y espacios se ignoran" 0 next $'\n  next  \n'
caso "un * solo acepta cualquier rama" 0 feat/x '*'
caso "un * solo no acepta una rama vacía" 1 "" '*'
caso "fuera de un PR (sin repo de origen) falla" 1 next "$lista" ""
caso "fuera de un PR (sin rama) falla" 1 "" "$lista"

[ "$fallos" -eq 0 ] && echo "guard: todos los casos pasan"
exit "$fallos"
