#!/usr/bin/env bash
# Pruebas de actions/despliegue/avisar/scripts/avisar.sh con un gh falso.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/actions/despliegue/avisar/scripts/avisar.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
cat > "$tmp/bin/gh" <<'FAKE'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$REGISTRO_LLAMADA"
exit 0
FAKE
chmod +x "$tmp/bin/gh"
fallos=0
codigo=0

correr() {
  : > "$tmp/llamada"
  PATH="$tmp/bin:$PATH" REGISTRO_LLAMADA="$tmp/llamada" \
    REPOSITORIO="${REPOSITORIO-dueno/infra}" WORKFLOW="${WORKFLOW-desplegar.yml}" RAMA="${RAMA-main}" \
    PARAMETROS="${PARAMETROS-}" GH_TOKEN="${GH_TOKEN-t}" "$script" > /dev/null 2>&1
  codigo=$?
}

fallo() { echo "FALLA: $1"; fallos=$((fallos + 1)); }

# un argumento por línea: la llamada esperada se escribe igual
llamada_es() {
  local nombre="$1"; shift
  [ "$(cat "$tmp/llamada")" = "$(printf '%s\n' "$@")" ] || fallo "$nombre (llamada: $(paste -sd'|' "$tmp/llamada"))"
}

acepta() {
  correr
  [ "$codigo" -eq 0 ] || fallo "$1 (salió con $codigo)"
}

rechaza() {
  correr
  [ "$codigo" -eq 1 ] || fallo "$1 (salió con $codigo, se esperaba 1)"
  [ ! -s "$tmp/llamada" ] || fallo "$1 (llamó a gh con una entrada inválida)"
}

base=(api --method POST repos/dueno/infra/actions/workflows/desplegar.yml/dispatches -f ref=main)

acepta "caso base"
llamada_es "llamada base" "${base[@]}"

PARAMETROS=$'app=mi-app\n\nversion=1.2.3=x\r' acepta "con parámetros"
llamada_es "llamada con parámetros" "${base[@]}" -f 'inputs[app]=mi-app' -f 'inputs[version]=1.2.3=x'

PARAMETROS=$'a=x y\nb=$(id)\nc=*\nd=@/etc/passwd\ne=`id`' acepta "valores con caracteres especiales"
llamada_es "los valores llegan tal cual, uno por argumento" "${base[@]}" \
  -f 'inputs[a]=x y' -f "inputs[b]=\$(id)" -f 'inputs[c]=*' -f 'inputs[d]=@/etc/passwd' -f "inputs[e]=\`id\`"

RAMA=release acepta "rama propia"
llamada_es "rama propia" api --method POST repos/dueno/infra/actions/workflows/desplegar.yml/dispatches -f ref=release

for r in sin-barra a/b/c ../.. ./x x/.. ../x x/. "a b/c" "" "/x" "x/"; do
  REPOSITORIO="$r" rechaza "repositorio inválido '$r'"
done
for w in ../x.yml desplegar.sh .yml ..yml "a/b.yml" "" "a b.yml"; do
  WORKFLOW="$w" rechaza "workflow inválido '$w'"
done
acepta_yaml() { WORKFLOW=desplegar.yaml acepta "workflow .yaml"; }
acepta_yaml
GH_TOKEN="" rechaza "sin token"
PARAMETROS="sin-igual" rechaza "parámetro sin '='"
PARAMETROS="=vacio" rechaza "parámetro sin clave"
PARAMETROS="a b=1" rechaza "clave con espacio"

[ "$fallos" -eq 0 ] && echo "avisar: todos los casos pasan"
exit "$fallos"
