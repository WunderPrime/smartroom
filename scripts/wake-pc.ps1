# wake-pc.ps1 : envoie un paquet Wake-on-LAN ("magic packet") au PC gaming.
# À placer sur la Surface dans C:\wol\wake-pc.ps1
# Usage : powershell -ExecutionPolicy Bypass -File C:\wol\wake-pc.ps1 [-Mac AA-BB-CC-DD-EE-FF]

param(
    # >>> Remplace par l'adresse MAC de la carte Ethernet du PC gaming <<<
    [string]$Mac = "AA-BB-CC-DD-EE-FF",
    # Adresse de diffusion : 255.255.255.255 marche presque partout.
    # Tu peux mettre celle de ton réseau, ex. 192.168.1.255
    [string]$Broadcast = "192.168.1.255",
    [int]$Port = 9,
    # -Auto : appel par l'automatisation d'arrivée ; ne fait rien entre minuit et 8 h
    [switch]$Auto
)

# Sortie en UTF-8 pour que les accents s'affichent bien sur l'iPhone
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

if ($Auto -and (Test-Path 'C:\wol\auto-off.flag')) {
    # Allumage par Wi-Fi désactivé avec toggle-auto.ps1
    exit 0
}

if ($Auto -and (Get-Date).Hour -lt 8) {
    # La nuit : on ne réveille pas le PC et on n'écrit rien (donc pas de notification)
    exit 0
}

$hex = ($Mac -replace '[^0-9A-Fa-f]', '')
if ($hex.Length -ne 12) {
    Write-Output "Adresse MAC invalide : '$Mac'"
    exit 1
}

$macBytes = [byte[]]::new(6)
for ($i = 0; $i -lt 6; $i++) {
    $macBytes[$i] = [Convert]::ToByte($hex.Substring($i * 2, 2), 16)
}

# Paquet magique : 6 x 0xFF puis 16 répétitions de l'adresse MAC (102 octets)
$packet = [byte[]]((,0xFF * 6) + ($macBytes * 16))

$udp = New-Object System.Net.Sockets.UdpClient
try {
    $udp.EnableBroadcast = $true
    $ip = [System.Net.IPAddress]::Parse($Broadcast)
    # On envoie 3 fois, sur les ports 9 et 7, pour être sûr que ça passe
    foreach ($p in @($Port, 7)) {
        for ($n = 0; $n -lt 3; $n++) {
            [void]$udp.Send($packet, $packet.Length, (New-Object System.Net.IPEndPoint($ip, $p)))
        }
    }
    Write-Output "Signal de réveil envoyé au PC ($Mac)."
}
finally {
    $udp.Close()
}
