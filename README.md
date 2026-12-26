# Smartroom

Allumer et éteindre mon PC gaming, et réveiller ma PS5 et la télé, à la voix avec Siri ou d'un appui sur l'iPhone.

Le projet ne passe par aucun service domotique payant : une Surface Pro 8 allumée en permanence sert de relais, et l'iPhone lui parle en SSH.

## Ce que ça fait

| Action | Déclencheur | Résultat |
|---|---|---|
| Allumer le PC | Raccourci iPhone ou Siri | Le PC démarre par Wake-on-LAN |
| Éteindre le PC | Raccourci iPhone ou Siri | Arrêt propre de Windows |
| Bonne nuit | Raccourci iPhone ou Siri | Éteint le PC seulement s'il est allumé |
| Arrivée à la maison | L'iPhone rejoint le Wi-Fi | Le PC démarre, sauf entre minuit et 8 h |
| Activer ou couper l'arrivée automatique | Raccourci, même en 5G | Inverse le réglage |
| Allumer la PS5 | « Allume ma Play » | La PS5 sort du mode repos et la télé s'allume sur la bonne source |

L'extinction de la PS5 n'est pas gérée : seul le réveil l'est.

## Comment ça marche

```mermaid
flowchart LR
    iPhone["iPhone (Siri, Raccourcis)"] -->|SSH| Surface["Surface Pro 8 (relais)"]
    Surface -->|Wake-on-LAN| PC["PC gaming"]
    Surface -->|"Réveil Remote Play, UDP 9302"| PS5
    PS5 -->|HDMI-CEC| TV["Télé"]
    iPhone -->|"SSH : arrêt de Windows"| PC
```

L'iPhone ne peut pas réveiller lui-même une machine éteinte de façon pratique. Il demande donc à la Surface de lancer un script, et c'est elle qui envoie le signal sur le réseau local.

Hors de la maison, l'iPhone joint la Surface par [Tailscale](https://tailscale.com), un réseau privé chiffré. Aucun port n'est ouvert sur la box.

## Contenu

| Fichier | Rôle |
|---|---|
| [`scripts/wake-pc.ps1`](scripts/wake-pc.ps1) | Allume le PC. Avec `-Auto`, respecte les heures de nuit et le réglage d'arrivée |
| [`scripts/pc-status.ps1`](scripts/pc-status.ps1) | Dit si le PC est allumé et trouve son adresse IP |
| [`scripts/toggle-auto.ps1`](scripts/toggle-auto.ps1) | Active ou coupe l'allumage à l'arrivée |
| [`scripts/wake-ps5.ps1`](scripts/wake-ps5.ps1) | Réveille la PS5, puis vérifie la télé |
| [`docs/installation.md`](docs/installation.md) | Installation et réglage des raccourcis iPhone |

## Problèmes rencontrés

**L'adresse du PC changeait.** Après une coupure de courant, la box lui donnait une autre IP et l'extinction échouait. `pc-status.ps1` le retrouve maintenant par l'adresse MAC de sa carte réseau.

**Le raccourci a éteint la mauvaise machine.** Une adresse mal réglée a coupé la Surface au lieu du PC. La commande vérifie désormais le nom de la machine avant tout arrêt.

**La PS5 ignore le Wake-on-LAN classique.** Il faut lui envoyer le signal de réveil de Remote Play, avec une clé obtenue en associant la console une seule fois.

**La télé s'allumait sur la mauvaise source.** Le signal envoyé à la télé arrivait avant celui de la PS5. Le script laisse maintenant 12 secondes au HDMI-CEC et n'envoie son propre signal que si la télé est encore éteinte.

## Limites connues

- Après une coupure de courant, le PC doit être démarré puis éteint une fois à la main avant de répondre de nouveau au réveil.
- La PS5 doit être en mode repos, pas complètement éteinte.
- L'extinction du PC ne fonctionne qu'à la maison.

## Technologies

PowerShell, OpenSSH, Wake-on-LAN, Raccourcis iOS et Siri, Tailscale, HDMI-CEC.

## Confidentialité

Les adresses, les identifiants et le nom du PC sont des exemples. La clé de la PS5 et les clés SSH ne sont pas dans ce dépôt.
