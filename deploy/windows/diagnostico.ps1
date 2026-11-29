# Mirador La Capilla · diagnóstico del PC de caja.
# Doble clic en DIAGNOSTICO.cmd. Revisa servidor, versión web, firewall y red, y guarda el informe
# en el escritorio («Diagnostico Mirador.txt») para enviarlo a soporte. No cambia nada.

$port = 3000
$taskName = 'Mirador La Capilla - Servidor'
$lines = New-Object System.Collections.Generic.List[string]
function Add([string]$status, [string]$text) {
  $line = '[{0}] {1}' -f $status, $text
  $lines.Add($line)
  $color = @{ OK = 'Green'; MAL = 'Red'; AVISO = 'Yellow'; INFO = 'Gray' }[$status]
  Write-Host $line -ForegroundColor $color
}

Write-Host 'Mirador La Capilla · diagnóstico' -ForegroundColor Cyan
Add INFO ("Fecha: {0:yyyy-MM-dd HH:mm}  Equipo: {1}  Usuario: {2}" -f (Get-Date), $env:COMPUTERNAME, $env:USERNAME)
Add INFO ("Windows: {0}" -f (Get-CimInstance Win32_OperatingSystem).Caption)

# Instalación
$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
$root = $null
if (-not $task) { Add MAL 'No existe la tarea de arranque automático: ejecuta INSTALAR.cmd.' }
else {
  Add INFO ("Tarea: estado {0}; acción: {1} {2}" -f $task.State, $task.Actions[0].Execute, $task.Actions[0].Arguments)
  if ($task.Actions[0].Arguments -match '"([^"]+\\deploy\\windows)\\') { $root = Split-Path (Split-Path $Matches[1]) }
}
if (-not $root) { $root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }
Add INFO "Carpeta de instalación: $root ($($root.Length) caracteres)"
if ($root -ne 'C:\MiradorLaCapilla') { Add AVISO 'No está en C:\MiradorLaCapilla: vuelve a ejecutar el INSTALAR.cmd del paquete nuevo.' }

# Node
$node = Get-Command node -ErrorAction SilentlyContinue
if ($node) { Add OK ("Node.js {0}" -f (& node --version)) } else { Add MAL 'Node.js no está instalado.' }

# Versión web en disco
$dist = Join-Path $root 'app\dist'
$index = Join-Path $dist 'index.html'
if (-not (Test-Path $index)) { Add MAL "Falta $index" }
else {
  $files = @(Get-ChildItem $dist -Recurse -File -ErrorAction SilentlyContinue)
  $fonts = @($files | Where-Object { $_.Extension -eq '.ttf' })
  Add INFO "Versión web: $($files.Count) archivos, $($fonts.Count) fuentes"
  $webZip = Join-Path $root 'app\web.zip'
  if (Test-Path $webZip) {
    $expected = @(tar.exe -t -f $webZip | Where-Object { $_ -notmatch '/$' }).Count
    if ($files.Count -lt $expected) { Add MAL "Faltan archivos de la versión web: $($files.Count) de $expected." } else { Add OK 'Versión web completa.' }
  }
  if ($fonts.Count -lt 5) { Add MAL 'Faltan fuentes o iconos: la app se verá sin estilos. Reinstala con el paquete nuevo.' }
}

# Servidor
$listen = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue
if ($listen) { Add OK ("Servidor escuchando en {0}:{1}" -f ($listen.LocalAddress -join ','), $port) } else { Add MAL "Nadie escucha en el puerto ${port}: el servidor no está corriendo." }
try {
  $info = Invoke-RestMethod "http://localhost:$port/info" -TimeoutSec 5
  if ($info.web) { Add OK "Servidor responde (versión $($info.version)) y sirve la versión web." } else { Add MAL 'El servidor responde pero no encuentra la versión web.' }
  $html = (Invoke-WebRequest "http://localhost:$port/" -UseBasicParsing -TimeoutSec 5).Content
  foreach ($m in [regex]::Matches($html, '(?:href|src)="(/_expo/[^"]+)"')) {
    $u = $m.Groups[1].Value
    try { $r = Invoke-WebRequest "http://localhost:$port$u" -UseBasicParsing -Method Head -TimeoutSec 5; Add OK "$u → $($r.StatusCode) $($r.Headers['Content-Type'])" }
    catch { Add MAL "$u no carga: $($_.Exception.Message)" }
  }
} catch { Add MAL "El servidor no responde en http://localhost:$port ($($_.Exception.Message))" }

# Red y firewall
foreach ($p in Get-NetConnectionProfile -ErrorAction SilentlyContinue) {
  $st = if ($p.NetworkCategory -eq 'Public') { 'AVISO' } else { 'OK' }
  Add $st ("Red «{0}» ({1}): {2}" -f $p.Name, $p.InterfaceAlias, $p.NetworkCategory)
}
$ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' }
foreach ($ip in $ips) { Add INFO ("IP {0} ({1}) → http://{0}:{2}" -f $ip.IPAddress, $ip.InterfaceAlias, $port) }
$rule = Get-NetFirewallRule -DisplayName 'Mirador La Capilla (puerto 3000)' -ErrorAction SilentlyContinue
if (-not $rule) { Add MAL 'No existe la regla de firewall del puerto 3000.' }
else {
  $addr = ($rule | Get-NetFirewallAddressFilter).RemoteAddress -join ','
  $st = if ($rule.Enabled -eq 'True' -and "$($rule.Profile)" -match 'Public|Any') { 'OK' } else { 'MAL' }
  Add $st ("Regla de firewall: activa={0}, perfiles={1}, remotos={2}" -f $rule.Enabled, $rule.Profile, $addr)
}
foreach ($b in Get-NetFirewallRule -Direction Inbound -Action Block -Enabled True -ErrorAction SilentlyContinue | Where-Object { ($_ | Get-NetFirewallApplicationFilter).Program -match 'node' }) {
  Add MAL ("Regla que BLOQUEA a Node.js: {0} ({1})" -f $b.DisplayName, $b.Profile)
}
foreach ($fw in Get-NetFirewallProfile -ErrorAction SilentlyContinue) { Add INFO ("Firewall {0}: activo={1}" -f $fw.Name, $fw.Enabled) }
foreach ($av in Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue) { Add INFO "Antivirus: $($av.displayName)" }
foreach ($fw in Get-CimInstance -Namespace root/SecurityCenter2 -ClassName FirewallProduct -ErrorAction SilentlyContinue) { Add AVISO "Firewall de otro fabricante: $($fw.displayName) (puede bloquear a los celulares)" }

# Últimas líneas del registro
$log = Get-ChildItem (Join-Path $root 'logs') -Filter 'servidor-*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1
if ($log) {
  $lines.Add(''); $lines.Add("--- Últimas líneas de $($log.Name) ---")
  Get-Content $log.FullName -Tail 25 -Encoding UTF8 | Where-Object { $_ -notmatch '[█▄▀]' } | ForEach-Object { $lines.Add($_) }
}

$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Diagnostico Mirador.txt'
[System.IO.File]::WriteAllLines($out, $lines, (New-Object System.Text.UTF8Encoding($true)))
Write-Host ''
Write-Host "Informe guardado en: $out" -ForegroundColor Cyan
