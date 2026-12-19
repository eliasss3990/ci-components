#!/usr/bin/env bash
# Falla si el PR no sale de la rama $ORIGEN de este mismo repositorio.
set -euo pipefail

if [ "$HEAD_REPO" != "$REPO" ]; then
  echo "::error::El PR viene del repositorio '$HEAD_REPO'; solo se aceptan ramas de '$REPO'."
  exit 1
fi
if [ "$HEAD" != "$ORIGEN" ]; then
  echo "::error::A '$BASE' solo se llega desde '$ORIGEN' (este PR viene de '$HEAD')."
  exit 1
fi
