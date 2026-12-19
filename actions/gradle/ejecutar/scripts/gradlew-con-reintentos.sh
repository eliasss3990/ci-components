#!/usr/bin/env bash
# Corre ./gradlew con los argumentos recibidos (o los de $ARGUMENTOS) y repite si falló la descarga de una
# dependencia o del wrapper. Variables: REINTENTOS_MAXIMOS (3) y REINTENTOS_ESPERA (30 s, × el número de intento).
set -uo pipefail

if [ "$#" -eq 0 ]; then
  read -r -d '' -a argumentos <<< "${ARGUMENTOS:-}" || true
  set -- "${argumentos[@]}"
fi

# entero >= $2 (los ceros a la izquierda se leen en base 10); si no, el valor por defecto $3
numero() { [[ "$1" =~ ^[0-9]+$ ]] && [ $((10#$1)) -ge "$2" ] && echo $((10#$1)) || echo "$3"; }
maximo=$(numero "${REINTENTOS_MAXIMOS:-3}" 1 3)
espera=$(numero "${REINTENTOS_ESPERA:-30}" 0 30)
registro=$(mktemp) || exit 1
trap 'rm -f "$registro"' EXIT

# Se exige un mensaje de descarga (o el wrapper) Y un estado o causa de red.
descarga='Could not (GET|HEAD|download)|org\.gradle\.wrapper'
estado='Received status code (429|5[0-9][0-9])|Server returned HTTP response code: (429|5[0-9][0-9]) for URL'
causa='Read timed out|Connect timed out|Connection timed out|Connection reset|Connection refused|Broken pipe|terminated the handshake|SSLHandshakeException|SSL peer shut down|Unexpected end of file from server|Premature end of Content-Length|UnknownHostException|Temporary failure in name resolution|Name or service not known|Software caused connection abort'

# Solo se mira el resumen de fallas de Gradle (desde «FAILURE:») o la excepción del wrapper, no lo que imprimieron las pruebas.
resumen() {
  if grep -q '^FAILURE:' "$registro"; then
    sed -n '/^FAILURE:/,$p' "$registro"
  elif grep -q 'org\.gradle\.wrapper' "$registro"; then
    cat "$registro"
  fi
}
falla_de_red() {
  local texto
  texto=$(resumen)
  grep -qiE "$descarga" <<<"$texto" && { grep -qiE "$estado" <<<"$texto" || grep -qiE "$causa" <<<"$texto"; }
}

for ((intento = 1; intento <= maximo; intento++)); do
  ./gradlew "$@" 2>&1 | tee "$registro"
  codigo=${PIPESTATUS[0]}
  if [ "$codigo" -eq 0 ]; then
    exit 0
  fi
  if [ "$intento" -lt "$maximo" ] && falla_de_red; then
    pausa=$((espera * intento))
    echo "::warning::Gradle falló por la red (intento $intento de $maximo); se reintenta en ${pausa} s"
    sleep "$pausa"
  else
    exit "$codigo"
  fi
done
