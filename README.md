# AgendaTurnos

Portal web estático de información y solicitud de horas médicas simuladas. Nginx sirve los recursos HTML, CSS y JavaScript; no hay API, almacenamiento de datos, ni reservas reales.

## Requisitos
- Docker Desktop iniciado en modo Linux containers y Docker Compose v2 (con soporte de `--wait`).
- Git y una cuenta de GitHub para la parte CI/CD.
- En Windows: PowerShell y curl.exe.

## Ejecución local
Desde la carpeta que contiene Dockerfile y compose.yaml:

```powershell
docker compose config
docker compose up -d --build --wait
docker compose ps
curl.exe -i http://localhost:8080/verificacion.html
```

Abre http://localhost:8080 y http://localhost:8080/verificacion.html. La segunda ruta debe devolver HTTP 200 y contener `AGENDA_TURNOS_OK`. El healthcheck consulta esa misma ruta desde dentro del contenedor. El puerto solo está publicado en la interfaz local.

## Monitoreo reproducible (Windows)
Cierra las pestañas del portal antes de medir para evitar solicitudes adicionales. El script inicia un contenedor limpio, registra una primera instantánea, realiza 20 solicitudes consecutivas al endpoint, registra otra instantánea, espera 30 segundos y registra la tercera. Después realiza accesos controlados a /, /verificacion.html y /ruta-inexistente (404 esperado). Mantiene activo el servicio para capturas posteriores.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\monitoreo.ps1
```

El parámetro Bypass afecta solo al proceso hijo; no modifica la política del equipo. Los textos y muestras reales se guardan en `evidencias/<fecha-hora>/`. Para capturas, abre los archivos 01-inicio.txt, 02-despues-de-carga.txt, 03-reposo.txt, solicitudes.csv, logs.txt y terminal.txt. También puedes reproducir:

```powershell
docker logs --timestamps agendaturnos-web
docker stats --no-stream agendaturnos-web
curl.exe -i http://localhost:8080/
curl.exe -i http://localhost:8080/verificacion.html
curl.exe -i http://localhost:8080/ruta-inexistente
```

No presentes estas mediciones como reales hasta ejecutar los comandos. Si un comando falla, conserva el diagnóstico sin afirmar que fue exitoso. Los healthchecks periódicos pueden aparecer durante el reposo. Al terminar:

```powershell
docker compose down --remove-orphans
```

## GitHub Actions
Los jobs `build → test → deploy` transfieren la imagen creada, etiquetada con el SHA del commit, mediante un artefacto. Las pruebas validan contenido de la página, CSS, JS, verificación HTTP 200 con marcador y ruta inexistente 404. El deploy solo se ejecuta para push en main con test exitoso; usa Docker Compose en un runner temporal y finaliza el contenedor al terminar.

### Publicar y evidenciar un pull request y un push
1. Crea un repositorio **público vacío** desde GitHub, sin README, gitignore ni licencia iniciales.
2. Abre PowerShell desde esta carpeta y reemplaza URL_DEL_REPOSITORIO por la URL HTTPS real del repositorio recién creado.

```powershell
git init -b main
git add .
git commit -m "Implementar AgendaTurnos y pipeline CI/CD"
git remote add origin URL_DEL_REPOSITORIO
git push -u origin main
```

3. Espera a que el primer workflow finalice; revisa la pestaña Actions. Luego crea una rama y un cambio versionado:

```powershell
git switch -c mejora-mensaje
Add-Content -Path README.md -Value "`nLa disponibilidad se verifica en /verificacion.html."
git add README.md
git commit -m "Documentar verificacion del servicio"
git push -u origin mejora-mensaje
```

4. En GitHub, crea un pull request de `mejora-mensaje` hacia `main`. Captura el historial y el detalle con build/test exitosos y deploy omitido. Cuando estén verdes, realiza merge del PR.
5. El merge genera un push a main. Espera y captura el workflow exitoso con los tres jobs y los steps de deploy (Compose, estado, URL de verificación y limpieza).
6. Abre los logs de cada job, guarda los artefactos de diagnóstico si son necesarios. Comprueba el enlace del repositorio desde una ventana privada sin autenticar.
7. Actualiza tu copia local antes de comprimir: `git switch main`, `git pull`. Elimina del comprimido .git, evidencias, caché y cualquier archivo de credenciales; no publiques datos personales.

Si hay fallas, conserva el log, identifica la causa, corrige el archivo correspondiente y ejecuta nuevamente. No uses datos de otros repositorios ni capturas de ejemplos como evidencia propia.

## Estructura
- `web/`: interfaz estática y ruta de verificación.
- `Dockerfile`: imagen con Nginx.
- `compose.yaml`: servicio local, puerto y healthcheck.
- `.github/workflows/ci-cd.yml`: pipeline comentado.
- `scripts/test-http.sh`: pruebas automatizadas de HTTP y contenido.
- `scripts/monitoreo.ps1`: recolección real de métricas y logs.

## Seguridad
El proyecto no requiere tokens, contraseñas ni información de pacientes. El repositorio no debe contener .env, archivos de credenciales ni evidencias con información sensible.
