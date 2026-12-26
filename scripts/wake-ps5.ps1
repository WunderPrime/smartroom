# wake-ps5.ps1 : réveille la PS5 (en mode repos) par le réseau.
# La clé d'association est lue dans C:\wol\ps5-cle.txt (ne pas partager ce fichier).
# -Etat : affiche seulement l'état de la console, sans la réveiller.
# -TeleSeule : envoie seulement le signal d'allumage à la télé (pour tester).
param([switch]$Etat, [switch]$TeleSeule)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$HostId = 'IDENTIFIANT_PS5'
$Port = 9302
$Version = '00030010'
$TeleIp = '192.168.1.50'
$TeleMac = '11-22-33-44-55-66'   # Samsung 43" Crystal UHD (secours du HDMI-CEC)

$udp = New-Object System.Net.Sockets.UdpClient 0
$udp.EnableBroadcast = $true
$udp.Client.ReceiveTimeout = 700

function Send-Ps5([string]$Texte, [string]$Ip) {
    $b = [System.Text.Encoding]::ASCII.GetBytes($Texte)
    [void]$udp.Send($b, $b.Length, (New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Parse($Ip), $Port)))
}

# Wake-on-LAN vers la télé ; une erreur ici ne doit jamais bloquer la PS5
function Send-Tele {
    try {
        $mac = [byte[]]($TeleMac -split '-' | ForEach-Object { [Convert]::ToByte($_, 16) })
        $paquet = [byte[]]((,0xFF * 6) + ($mac * 16))
        $dest = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Parse('192.168.1.255'), 9)
        for ($k = 0; $k -lt 3; $k++) { [void]$udp.Send($paquet, $paquet.Length, $dest); Start-Sleep -Milliseconds 100 }
    } catch { }
}

function Test-Tele {
    try { return ((Invoke-RestMethod "http://${TeleIp}:8001/api/v2/" -TimeoutSec 2).device.PowerState -eq 'on') } catch { return $false }
}

# La PS5 doit allumer la télé elle-même (HDMI-CEC), sinon la télé démarre sur une
# autre source. Le signal réseau ne part que si elle est encore éteinte après 12 s.
function Wait-Tele {
    $fin = (Get-Date).AddSeconds(12)
    while ((Get-Date) -lt $fin) { if (Test-Tele) { return }; Start-Sleep -Milliseconds 700 }
    Send-Tele
}

# Cherche la console par son identifiant : marche même si son IP change
function Find-Ps5([int]$Essais) {
    for ($i = 0; $i -lt $Essais; $i++) {
        Send-Ps5 "SRCH * HTTP/1.1`ndevice-discovery-protocol-version:$Version`n" '192.168.1.255'
        try {
            while ($true) {
                $ep = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
                $r = [System.Text.Encoding]::ASCII.GetString($udp.Receive([ref]$ep))
                if ($r -match "host-id:$HostId") {
                    return @{ Ip = $ep.Address.ToString(); Allumee = ($r -match '^HTTP/1\.1 200') }
                }
            }
        } catch { }
    }
    return $null
}

try {
    if ($TeleSeule) { Send-Tele; Write-Output 'Signal envoyé à la télé.'; exit 0 }
    $ps5 = Find-Ps5 5
    if (-not $ps5) { Write-Output "Je ne trouve pas la PS5. Elle est peut-être complètement éteinte au lieu d'être en mode repos."; exit 0 }
    if ($Etat) { Write-Output ("PS5 {0} : {1}" -f $ps5.Ip, $(if ($ps5.Allumee) { 'allumée' } else { 'mode repos' })); exit 0 }
    if ($ps5.Allumee) { if (-not (Test-Tele)) { Send-Tele }; Write-Output 'La PS5 est déjà allumée.'; exit 0 }
    if (-not (Test-Path 'C:\wol\ps5-cle.txt')) { Write-Output "La PS5 n'est pas encore associée."; exit 0 }
    $cle = (Get-Content 'C:\wol\ps5-cle.txt' -Raw).Trim()
    $msg = "WAKEUP * HTTP/1.1`napp-type:r`nauth-type:R`nclient-type:vr`nmodel:w`nuser-credential:$cle`ndevice-discovery-protocol-version:$Version`n"
    for ($n = 0; $n -lt 15; $n++) {
        if ($n -lt 3) { Send-Ps5 $msg $ps5.Ip }
        Start-Sleep -Milliseconds 800
        $e = Find-Ps5 1
        if ($e -and $e.Allumee) { Wait-Tele; Write-Output 'La PS5 est allumée.'; exit 0 }
    }
    Write-Output "Signal envoyé, mais la PS5 ne s'est pas réveillée."
}
finally { $udp.Close() }
