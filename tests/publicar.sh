#!/usr/bin/env bash
# Pruebas de actions/docker/publicar/scripts/publicar.sh con un docker falso.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/actions/docker/publicar/scripts/publicar.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
cat > "$tmp/bin/docker" <<'FAKE'
#!/usr/bin/env bash
echo "$*" >> "$REGISTRO_LLAMADAS"
[ "$1" = login ] && cat > "$REGISTRO_STDIN"
[ "$1" = image ] && [ "$2" = inspect ] && echo "ghcr.io/a/b@sha256:abc123"
exit 0
FAKE
chmod +x "$tmp/bin/docker"
fallos=0
codigo=0

correr() {
  : > "$tmp/llamadas"; : > "$tmp/stdin"; : > "$tmp/salida"
  PATH="$tmp/bin:$PATH" REGISTRO_LLAMADAS="$tmp/llamadas" REGISTRO_STDIN="$tmp/stdin" GITHUB_OUTPUT="$tmp/salida" \
    IMAGEN="${IMAGEN-Dueno/App}" VERSION="${VERSION-1.2.3}" CONTEXTO="${CONTEXTO-.}" ARCHIVO="${ARCHIVO-}" \
    ARGUMENTOS="${ARGUMENTOS-}" REGISTRO="${REGISTRO-ghcr.io}" USUARIO=u TOKEN="${TOKEN-secreto}" SUBIR="${SUBIR-true}" PLATAFORMA="${PLATAFORMA-}" \
    "$script" > /dev/null 2>&1
  codigo=$?
}

fallo() { echo "FALLA: $1"; fallos=$((fallos + 1)); }

contiene() {
  grep -qF -- "$3" "$2" || fallo "$1 (no aparece '$3')"
}

acepta() {
  correr
  [ "$codigo" -eq 0 ] || fallo "$1 (salió con $codigo)"
}

rechaza() {
  correr
  [ "$codigo" -eq 1 ] || fallo "$1 (salió con $codigo, se esperaba 1)"
  [ ! -s "$tmp/llamadas" ] || fallo "$1 (llamó a docker con una entrada inválida)"
}

IMAGEN=Dueno/App acepta "caso base"
contiene "la imagen va en minúsculas" "$tmp/llamadas" "--tag ghcr.io/dueno/app:1.2.3"
contiene "build con la etiqueta" "$tmp/llamadas" "build --file ./Dockerfile --tag ghcr.io/dueno/app:1.2.3 -- ."
contiene "login por stdin" "$tmp/llamadas" "login ghcr.io --username u --password-stdin"
contiene "push" "$tmp/llamadas" "push ghcr.io/dueno/app:1.2.3"
contiene "cierra la sesión" "$tmp/llamadas" "logout ghcr.io"
[ "$(cat "$tmp/stdin")" = secreto ] || fallo "el token no entró por stdin"
grep -q secreto "$tmp/llamadas" && fallo "el token aparece en los argumentos"
contiene "salida referencia" "$tmp/salida" "referencia=ghcr.io/dueno/app:1.2.3"
contiene "salida repositorio sin etiqueta" "$tmp/salida" "repositorio=ghcr.io/dueno/app"
contiene "salida digest" "$tmp/salida" "digest=sha256:abc123"

SUBIR=false TOKEN="" acepta "sin subir no pide token"
grep -qE '^(login|push|logout)' "$tmp/llamadas" && fallo "sin subir no debe iniciar sesión ni subir"
contiene "sin subir el digest queda vacío" "$tmp/salida" "digest="

ARGUMENTOS=$'A=1\n\n  \nB=dos palabras\r' acepta "argumentos de build"
contiene "argumento A" "$tmp/llamadas" "--build-arg A=1"
contiene "argumento con espacios" "$tmp/llamadas" "--build-arg B=dos palabras"
ARGUMENTOS="TOKEN" rechaza "un argumento sin '=' tomaría el valor del entorno"
ARGUMENTOS="1A=x" rechaza "un argumento que empieza con número"
ARGUMENTOS="=x" rechaza "un argumento sin clave"

CONTEXTO=server ARCHIVO=docker/Otro acepta "archivo y contexto propios"
contiene "archivo y contexto propios" "$tmp/llamadas" "build --file docker/Otro --tag ghcr.io/dueno/app:1.2.3 -- server"
CONTEXTO=-x acepta "un contexto con guion no se toma como opción"
contiene "contexto tras --" "$tmp/llamadas" "-- -x"

for nombre in a--b a__b a.b a-b/c_d/e.f; do
  IMAGEN="$nombre" acepta "imagen válida $nombre"
done
for nombre in "" "a/.b" "a/" "/a" "a:latest" "a b" "-a" "a-" "a//b" "a..b"; do
  IMAGEN="$nombre" rechaza "imagen inválida '$nombre'"
done
for v in "" "1 2" "-x" ".x" "$(printf 'a%.0s' $(seq 1 129))"; do
  VERSION="$v" rechaza "versión inválida '${v:0:12}'"
done
for r in "" "x/y" "-x" $'x\ndigest=sha256:fake' "ghcr.io:" "GHCR.io"; do
  REGISTRO="$r" rechaza "registro inválido '${r:0:12}'"
done
REGISTRO=localhost:5000 acepta "registro con puerto"
PLATAFORMA=linux/arm64 acepta "plataforma propia"
contiene "build para otra plataforma" "$tmp/llamadas" "buildx build --platform linux/arm64 --load --file ./Dockerfile --tag ghcr.io/dueno/app:1.2.3 -- ."
contiene "sube la imagen de otra plataforma" "$tmp/llamadas" "push ghcr.io/dueno/app:1.2.3"
PLATAFORMA="" acepta "sin plataforma usa docker build"
grep -q buildx "$tmp/llamadas" && fallo "sin plataforma no debe usar buildx"
for p in "linux/arm64,linux/amd64" "arm64" "linux/" "windows/amd64" "linux/arm64 x" $'linux/arm64\nx'; do
  PLATAFORMA="$p" rechaza "plataforma inválida '${p:0:12}'"
done
TOKEN="" rechaza "subir sin token"

[ "$fallos" -eq 0 ] && echo "publicar: todos los casos pasan"
exit "$fallos"
