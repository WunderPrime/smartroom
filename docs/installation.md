# Installation

Les scripts tournent sur le relais, une machine Windows toujours allumée et reliée au même réseau que le PC et la PS5.

## 1. Préparer le PC

1. Activer le Wake-on-LAN dans le BIOS et dans les propriétés de la carte Ethernet.
2. Désactiver le démarrage rapide de Windows et la mise en économie d'énergie de la carte.
3. Installer le serveur OpenSSH de Windows.
4. Relier le PC en Ethernet et noter l'adresse MAC de la carte (`getmac /v`).

## 2. Préparer le relais

1. Installer le serveur OpenSSH et n'autoriser le port 22 que depuis le réseau local et Tailscale.
2. Copier les fichiers de `scripts/` dans `C:\wol`. Les garder en UTF-8 avec BOM, sinon PowerShell 5.1 affiche mal les accents.
3. Remplacer les valeurs d'exemple :

| Script | À remplacer |
|---|---|
| `wake-pc.ps1` | `$Mac`, `$Broadcast` |
| `pc-status.ps1` | `$Mac`, `$Reseau` |
| `wake-ps5.ps1` | `$HostId`, `$TeleIp`, `$TeleMac` et l'adresse de diffusion `192.168.1.255` |

## 3. Associer la PS5

1. Sur la console, activer Remote Play, puis l'allumage par le réseau dans les réglages du mode repos.
2. Associer la console une fois avec [playactor](https://github.com/dhleong/playactor).
3. Placer la clé obtenue (`user-credential`) dans `C:\wol\ps5-cle.txt`.

Cette clé permet de réveiller la console : elle ne doit jamais être publiée. Le `.gitignore` l'exclut.

## 4. Créer les raccourcis iPhone

Chaque raccourci utilise l'action **Exécuter un script via SSH**, avec une clé SSH. Il faut ajouter la clé publique de l'iPhone sur le relais et sur le PC.

| Raccourci | Machine | Script |
|---|---|---|
| Allumer le PC | Relais | `powershell -ExecutionPolicy Bypass -File C:\wol\wake-pc.ps1` |
| Arrivée à la maison | Relais | `powershell -ExecutionPolicy Bypass -File C:\wol\wake-pc.ps1 -Auto` |
| Activer ou couper l'arrivée | Relais | `powershell -ExecutionPolicy Bypass -File C:\wol\toggle-auto.ps1` |
| Allume ma Play | Relais | `powershell -ExecutionPolicy Bypass -File C:\wol\wake-ps5.ps1` |

Le nom du raccourci est aussi la phrase à dire à Siri. « Arrivée à la maison » se lance avec une automatisation Wi-Fi.

### Éteindre le PC

Ce raccourci a deux étapes :

1. Sur le relais, demander l'adresse du PC :

   ```bat
   powershell -ExecutionPolicy Bypass -File C:\wol\pc-status.ps1 -IpSeule
   ```

2. Si le résultat contient une valeur, l'utiliser comme hôte de la seconde action SSH :

   ```bat
   if /I "%COMPUTERNAME%"=="MON-PC" (shutdown /s /t 10) else (echo Refus : cette machine n'est pas le PC gaming.)
   ```

Remplacer `MON-PC` par le nom du PC. Ce test évite d'éteindre une autre machine si l'adresse est fausse.

## 5. Tester

```powershell
C:\wol\pc-status.ps1        # ON <ip> ou OFF
C:\wol\wake-ps5.ps1 -Etat   # affiche l'état sans réveiller la console
```

Le PC peut mettre une à deux minutes à répondre en SSH après son démarrage.
