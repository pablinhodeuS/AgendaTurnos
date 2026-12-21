# Ejecutar desde Windows PowerShell en la carpeta raíz del proyecto.
# Se recrea únicamente el servicio de AgendaTurnos y se conservan datos en evidencias/.
# Deja el portal activo al final para obtener las capturas del navegador.
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$dest = Join-Path (Get-Location) ('evidencias\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $dest -Force | Out-Null
function RunDocker {
  param([string[]]$Arguments)
  & docker @Arguments
  if ($LASTEXITCODE -ne 0) { throw "Docker fallo: $($Arguments -join ' ')" }
}
function Sample {
  param([string]$Name)
  Write-Host ("`n=== {0} | {1} ===" -f $Name, (Get-Date -Format o))
  $lines = & docker stats --no-stream agendaturnos-web
  if ($LASTEXITCODE -ne 0) { throw 'No se pudo obtener docker stats' }
  @("Fecha: $(Get-Date -Format o)", 'docker stats --no-stream agendaturnos-web') + @($lines) |
    Tee-Object -FilePath (Join-Path $dest "$Name.txt")
}
function Request {
  param([string]$Route, [int]$Expected, [string]$Label)
  $url = "http://localhost:8080$Route"
  $body = Join-Path $dest "$Label-body.html"
  $result = & curl.exe --silent --show-error --max-time 10 --output $body --write-out '%{http_code};%{time_total}' $url
  $exit = $LASTEXITCODE
  $line = "$(Get-Date -Format o);$Label;$Route;$result;$exit"
  Add-Content -Path (Join-Path $dest 'solicitudes.csv') -Value $line
  Write-Host "$Label GET $Route => $result (codigo curl: $exit)"
  if ($exit -ne 0 -or ($result -split ';')[0] -ne "$Expected") { throw "Respuesta inesperada en $Route" }
  if ($Route -eq '/verificacion.html' -and -not (Select-String -Path $body -SimpleMatch 'AGENDA_TURNOS_OK' -Quiet)) { throw 'Falta marcador de verificacion' }
}
Start-Transcript -Path (Join-Path $dest 'terminal.txt')
try {
  "fecha;prueba;ruta;http;segundos;codigo_curl" | Set-Content (Join-Path $dest 'solicitudes.csv')
  Write-Host "=== Construccion y arranque limpio ==="
  RunDocker -Arguments @('compose','down','--remove-orphans')
  RunDocker -Arguments @('compose','up','-d','--build','--wait','--wait-timeout','60')
  RunDocker -Arguments @('compose','ps')
  Sample -Name '01-inicio'
  Write-Host "`n=== Carga: 20 solicitudes consecutivas ==="
  1..20 | ForEach-Object { Request -Route '/verificacion.html' -Expected 200 -Label ('carga-{0:D2}' -f $_) }
  Sample -Name '02-despues-de-carga'
  Write-Host "`n=== Reposo: 30 segundos sin carga del script; healthcheck sigue activo ==="
  Start-Sleep -Seconds 30
  Sample -Name '03-reposo'
  Write-Host "`n=== Accesos controlados para analizar logs ==="
  Request -Route '/' -Expected 200 -Label 'pagina'
  Request -Route '/verificacion.html' -Expected 200 -Label 'verificacion'
  Request -Route '/ruta-inexistente' -Expected 404 -Label 'inexistente'
  Write-Host "`n=== Respuesta de verificacion ==="
  Get-Content (Join-Path $dest 'verificacion-body.html') | Select-String 'AGENDA_TURNOS_OK'
  Write-Host "`n=== docker logs --timestamps agendaturnos-web ==="
  # Ejecuta en cmd para fusionar stdout y stderr de docker logs sin perder registros de error.
  $log = cmd.exe /d /c "docker logs --timestamps agendaturnos-web 2>&1"
  if ($LASTEXITCODE -ne 0) { throw 'No se pudieron obtener los logs' }
  $log | Tee-Object -FilePath (Join-Path $dest 'logs.txt')
  Write-Host "`n=== Estado final ==="
  RunDocker -Arguments @('compose','ps')
  Write-Host "Evidencias guardadas en: $dest"
  Write-Host "El portal queda disponible en http://localhost:8080"
} finally {
  Stop-Transcript
}
