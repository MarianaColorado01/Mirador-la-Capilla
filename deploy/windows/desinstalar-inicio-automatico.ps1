# Mirador La Capilla · quita el arranque automático y el acceso directo.
# No borra la base de datos (server\data) ni las copias (server\backups).
#   powershell -ExecutionPolicy Bypass -File deploy\windows\desinstalar-inicio-automatico.ps1

$taskName = 'Mirador La Capilla - Servidor'
if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
  Stop-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
  Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
  Write-Host "Tarea programada eliminada: $taskName"
}

# Detiene el servidor si sigue escuchando en el puerto.
$port = if ($env:PORT) { [int]$env:PORT } else { 3000 }
Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue |
  ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }

$shortcut = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Mirador La Capilla.url'
if (Test-Path $shortcut) { Remove-Item $shortcut; Write-Host 'Acceso directo eliminado.' }
Write-Host 'Listo. La base de datos y las copias siguen en server\data y server\backups.'
