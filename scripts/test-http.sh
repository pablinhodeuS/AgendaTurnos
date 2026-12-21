#!/usr/bin/env bash
# Comprueba códigos HTTP y marcadores de contenido, incluyendo recursos y 404.
set -euo pipefail
base="http://localhost:8080"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
check() {
  local route="$1" expected="$2" marker="${3:-}"
  local code
  code=$(curl --silent --show-error --max-time 5 -o "$tmp" -w '%{http_code}' "$base$route")
  echo "GET $route -> HTTP $code (esperado: $expected)"
  [[ "$code" == "$expected" ]]
  if [[ -n "$marker" ]]; then
    grep -Fq -- "$marker" "$tmp"
    echo "Contenido verificado: $marker"
  fi
}
check / 200 AgendaTurnos
check / 200 Especialidades
check / 200 'Solicitud de hora médica'
check /estilos.css 200 '--ink'
check /app.js 200 schedules
check /verificacion.html 200 AGENDA_TURNOS_OK
check /ruta-inexistente 404
echo "Pruebas HTTP completadas correctamente"
