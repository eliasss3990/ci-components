#!/usr/bin/env bash
# Resuelve los patrones de $ARCHIVOS dentro de $DIRECTORIO y comprueba que cada archivo parsee como YAML.
set -euo pipefail
set -f
cd -- "$DIRECTORIO"

lista=()
hay_patrones=false
while IFS= read -r patron; do
  patron="${patron%$'\r'}"
  patron="${patron#"${patron%%[![:space:]]*}"}"
  patron="${patron%"${patron##*[![:space:]]}"}"
  [ -n "$patron" ] || continue
  hay_patrones=true
  mapfile -t encontrados < <(set +f; compgen -G "$patron" || true)
  if [ "${#encontrados[@]}" -eq 0 ]; then
    echo "::error::El patrón '$patron' no coincide con ningún archivo."
    exit 1
  fi
  lista+=("${encontrados[@]}")
done <<< "$ARCHIVOS"

if ! $hay_patrones; then
  echo "::error::La entrada 'archivos' está vacía."
  exit 1
fi
python3 -I - "${lista[@]}" <<'PY'
import sys, yaml
malos = 0
for ruta in sys.argv[1:]:
    try:
        with open(ruta, encoding="utf-8") as f:
            list(yaml.safe_load_all(f))
    except (yaml.YAMLError, UnicodeDecodeError) as e:
        print(f"::error file={ruta}::{str(e).splitlines()[0]}")
        malos += 1
sys.exit(1 if malos else 0)
PY
