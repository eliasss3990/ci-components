#!/usr/bin/env bash
# Construye la imagen y, si SUBIR es "true", inicia sesión y la sube.
set -euo pipefail
set -f

nombre="${IMAGEN,,}"
salida="${GITHUB_OUTPUT:-/dev/null}"
credencial="$TOKEN"
unset TOKEN

if [[ ! "$VERSION" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$ ]]; then
  echo "::error::La entrada 'version' no es una etiqueta válida: '$VERSION'."
  exit 1
fi
if [[ ! "$nombre" =~ ^[a-z0-9]+((\.|__|_|-+)[a-z0-9]+)*(/[a-z0-9]+((\.|__|_|-+)[a-z0-9]+)*)*$ ]]; then
  echo "::error::La entrada 'imagen' no es un nombre válido: '$IMAGEN'."
  exit 1
fi
if [[ ! "$REGISTRO" =~ ^[a-z0-9]+([.-][a-z0-9]+)*(:[0-9]+)?$ ]]; then
  echo "::error::La entrada 'registro' no es un host válido: '$REGISTRO'."
  exit 1
fi
if [ -n "$PLATAFORMA" ] && [[ ! "$PLATAFORMA" =~ ^linux/[a-z0-9]+(/v[0-9]+)?$ ]]; then
  echo "::error::La entrada 'plataforma' debe ser una sola, como 'linux/arm64': '$PLATAFORMA'."
  exit 1
fi
if [ "$SUBIR" = true ] && [ -z "$credencial" ]; then
  echo "::error::Falta 'token' para subir la imagen."
  exit 1
fi

build_args=()
while IFS= read -r linea; do
  linea="${linea%$'\r'}"
  [ -n "${linea//[[:space:]]/}" ] || continue
  if [[ ! "$linea" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then
    echo "::error::Cada argumento de build debe ser 'CLAVE=valor': '$linea'."
    exit 1
  fi
  build_args+=(--build-arg "$linea")
done <<< "$ARGUMENTOS"

referencia="$REGISTRO/$nombre:$VERSION"
archivo="${ARCHIVO:-$CONTEXTO/Dockerfile}"

if [ -n "$PLATAFORMA" ]; then
  docker buildx build --platform "$PLATAFORMA" --load --file "$archivo" --tag "$referencia" ${build_args[@]+"${build_args[@]}"} -- "$CONTEXTO"
else
  docker build --file "$archivo" --tag "$referencia" ${build_args[@]+"${build_args[@]}"} -- "$CONTEXTO"
fi

digest=""
if [ "$SUBIR" = true ]; then
  trap 'docker logout "$REGISTRO" > /dev/null 2>&1 || true' EXIT
  docker login "$REGISTRO" --username "$USUARIO" --password-stdin <<< "$credencial"
  docker push "$referencia"
  repo_digest="$(docker image inspect --format '{{index .RepoDigests 0}}' "$referencia")"
  digest="${repo_digest#*@}"
fi

{
  echo "referencia=$referencia"
  echo "repositorio=$REGISTRO/$nombre"
  echo "digest=$digest"
} >> "$salida"
