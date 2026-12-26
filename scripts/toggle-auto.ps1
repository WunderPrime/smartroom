# toggle-auto.ps1 : active / désactive l'allumage automatique du PC par le Wi-Fi.
# À placer sur la Surface dans C:\wol\toggle-auto.ps1
# Chaque appel inverse l'état. Le fichier auto-off.flag présent = désactivé.
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = 'Stop'
$flag = 'C:\wol\auto-off.flag'
try {
    if (Test-Path $flag) {
        Remove-Item $flag
        Write-Output "Allumage par Wi-Fi ACTIVÉ ✅"
    } else {
        New-Item -ItemType File -Path $flag | Out-Null
        Write-Output "Allumage par Wi-Fi DÉSACTIVÉ ⛔"
    }
} catch {
    Write-Output "Erreur, rien n'a changé : $($_.Exception.Message)"
}
