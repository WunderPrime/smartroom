# pc-status.ps1 : dit si le PC gaming est allumé (son serveur SSH répond) et à quelle adresse.
# À placer sur la Surface dans C:\wol\pc-status.ps1
# Sortie : "ON <ip>" ou "OFF". Avec -IpSeule : seulement l'adresse, ou rien.
param(
    [string]$Mac = "AA-BB-CC-DD-EE-FF",
    [string]$Reseau = "192.168.1",
    [int]$Port = 22,
    [switch]$IpSeule
)

function Get-IpDuPc {
    @(Get-NetNeighbor -AddressFamily IPv4 -LinkLayerAddress $Mac -ErrorAction SilentlyContinue |
      Where-Object { $_.IPAddress -like "$Reseau.*" } |
      Select-Object -ExpandProperty IPAddress -Unique)
}

function Test-Pc([string]$Ip) {
    $tcp = New-Object System.Net.Sockets.TcpClient
    try { return ($tcp.ConnectAsync($Ip, $Port).Wait(1500) -and $tcp.Connected) }
    catch { return $false }
    finally { $tcp.Dispose() }
}

$trouve = Get-IpDuPc | Where-Object { Test-Pc $_ } | Select-Object -First 1
if (-not $trouve) {
    # Adresse inconnue ou changée : on interroge tout le réseau, puis on cherche la carte du PC
    $pings = 1..254 | ForEach-Object { (New-Object System.Net.NetworkInformation.Ping).SendPingAsync("$Reseau.$_", 1000) }
    try { [void][System.Threading.Tasks.Task]::WaitAll($pings, 4000) } catch { }
    $trouve = Get-IpDuPc | Where-Object { Test-Pc $_ } | Select-Object -First 1
}

if ($IpSeule) { $sortie = "$trouve" }   # vide si le PC est éteint : le raccourci teste « has any value »
elseif (-not $trouve) { $sortie = "OFF" }
else { $sortie = "ON $trouve" }
# Sans retour à la ligne : le raccourci iPhone utilise l'adresse telle quelle
[Console]::Write($sortie)
