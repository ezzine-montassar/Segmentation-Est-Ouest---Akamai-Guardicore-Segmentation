# Matrice des flux

> Sources : **Livrable IV** §1.1.4, §1.1.7 et §2.1

La matrice compte **10 flux autorisés** pour le périmètre `App:PortailRH` ; tout le reste est
interdit. Elle est d'abord **théorique**, puis confrontée à ce que **Reveal observe
réellement** : chaque écart est soit ajouté après justification, soit bloqué.

> Version exploitable en tableur : [matrice-flux.csv](matrice-flux.csv)

Format d'une entrée :
`ID ; Source ; Processus source ; Destination ; Processus destination ; Protocole/Port ; Justification métier ; Action cible`

## Flux autorisés

### F01 — Accès au portail web
- **Source** : `App:PortailRH` + `Role:Client` — processus `msedge.exe`, `chrome.exe`, `powershell.exe`
- **Destination** : `App:PortailRH` + `Role:Serveur` — processus `System` (http.sys / IIS)
- **Protocole/Port** : TCP 80
- **Justification** : accès au portail web (HTTP) — consultation de l'annuaire RH
- **Action** : `Allow` → règle `R01`

### F02 — Partage de fichiers DocumentsRH
- **Source** : `App:PortailRH` + `Role:Client` — processus `explorer.exe`, `System`
- **Destination** : `App:PortailRH` + `Role:Serveur` — processus `System`
- **Protocole/Port** : TCP 445
- **Justification** : dépôt et consultation des documents RH
- **Action** : `Allow` → règle `R02`

### F03 — Administration à distance (RDP)
- **Source** : toute source **sauf** `192.0.2.120` et `192.0.2.122` — dont l'hôte
  Parrot Linux et `cl-rh01` — processus `mstsc.exe`, `xfreerdp`, `Remmina`
- **Destination** : `App:PortailRH` (`srv-rh01` et `cl-rh01`) — processus
  `svchost.exe` (TermService)
- **Protocole/Port** : TCP 3389 et UDP 3389
- **Justification** : administration à distance des VM
- **Action** : `Allow` → règle `R03`

### F04 — Résolution de noms (DNS)
- **Source** : `App:PortailRH` — processus `svchost.exe` (Dnscache)
- **Destination** : DNS `192.0.2.2` et `1.1.1.1`
- **Protocole/Port** : UDP/TCP 53
- **Justification** : résolution de noms interne et Internet
- **Action** : `Allow` → règle `R04`

### F05 — Synchronisation horaire (NTP)
- **Source** : `App:PortailRH` — processus `svchost.exe` (W32Time)
- **Destination** : source NTP, via la passerelle
- **Protocole/Port** : UDP 123
- **Justification** : synchronisation horaire
- **Action** : `Allow` → règle `R04`

### F06 — Adressage dynamique (DHCP)
- **Source** : `App:PortailRH` — processus `svchost.exe` (Dhcp)
- **Destination** : DHCP `192.0.2.1` et diffusion `255.255.255.255`
- **Protocole/Port** : UDP 68 → 67, et réponses 67 → 68
- **Justification** : obtention et renouvellement d'adresse IP
- **Action** : `Allow` → règle `R05`

### F07 — Accès Internet
- **Source** : `App:PortailRH` — navigateur, `svchost.exe` (Windows Update)
- **Destination** : Internet (adresses publiques), via la passerelle `192.0.2.1`
- **Protocole/Port** : TCP 80 et 443
- **Justification** : mises à jour et accès Internet
- **Action** : `Allow` → règle `R06`

### F08 — Authentification dans le domaine
- **Source** : `App:PortailRH` — services Windows (Netlogon, Kerberos, W32Time)
- **Destination** : contrôleur de domaine du domaine LABDOM
- **Protocole/Port** : TCP/UDP 53, 88, 389, 464 ; TCP 135, 445, 3268 ; TCP 49152–65535 ;
  UDP 123
- **Justification** : ouverture de session et stratégies des comptes de domaine
- **Action** : `Allow` → règle `R07`

### F09 — Agents vers l'agrégateur
- **Source** : `App:PortailRH` (agents) — processus agent Guardicore
- **Destination** : `App:Guardicore` + `Role:Agregateur` (`192.0.2.131`)
- **Protocole/Port** : TCP 443
- **Justification** : remontée des flux et réception de la politique
- **Action** : `Allow` — **à ne jamais bloquer** → règle `R08`

### F10 — Accès au serveur de management
- **Source** : `App:PortailRH` (`cl-rh01`, `srv-rh01`) — navigateur, agent Guardicore
- **Destination** : `App:Guardicore` + `Role:Management` (`192.0.2.130`)
- **Protocole/Port** : TCP 443
- **Justification** : management de la solution (console Centra et échanges avec le serveur
  de management)
- **Action** : `Allow` — **à ne jamais bloquer** → règle `R09`

## Flux à bloquer

### X01 — Flux depuis les machines du binôme
- **Source** : `192.0.2.120` et `192.0.2.122` — tous processus
- **Destination** : `App:PortailRH` (toutes les machines) — tous processus
- **Protocole/Port** : **tous, y compris RDP**
- **Justification** : absence de relation métier avec l'autre périmètre
- **Action** : `Alert` puis `Block` → règle `R12`

### X02 — Serveur vers poste client
- **Source** : `App:PortailRH` + `Role:Serveur` — tous processus
- **Destination** : `App:PortailRH` + `Role:Client` — tous processus
- **Protocole/Port** : tous **sauf** 3389
- **Justification** : **un serveur n'initie pas de connexion vers un poste client**
- **Action** : `Alert` puis `Block` → règle `R11`

### X03 — Ports non autorisés
- **Source** : toutes les sources — tous processus
- **Destination** : `App:PortailRH` — tous processus
- **Protocole/Port** : ports non listés — notamment **135, 139, 443, 1433, 5985, 5986**
- **Justification** : réduction de la surface d'attaque
- **Action** : `Alert` puis `Block` → règle `R11`

> [!NOTE]
> Les ports 135, 139, 1433 et 5985 sont des **exemples** de services Windows souvent exposés
> et exploités lors d'un mouvement latéral. Tout port non autorisé reste bloqué par la règle
> `R11` — la liste n'a donc pas besoin d'être exhaustive.

## Vue de synthèse

| Type | Source → Destination | Ports | Réf. | Décision |
|---|---|---|---|---|
| Application | `cl-rh01` → `srv-rh01` | TCP 80, 445 | F01, F02 / R01, R02 | **Autorisé** |
| Administration | Toute source sauf machines du binôme → `srv-rh01`, `cl-rh01` | TCP/UDP 3389 | F03 / R03 | **Autorisé** |
| Infrastructure | périmètre → DNS (`192.0.2.2`, `1.1.1.1`) | UDP/TCP 53 | F04 / R04 | **Autorisé** |
| Infrastructure | périmètre → source NTP via la passerelle | UDP 123 | F05 / R04 | **Autorisé** |
| Infrastructure | périmètre ↔ DHCP (`192.0.2.1`) | UDP 67/68 | F06 / R05 | **Autorisé** |
| Sortie Internet | périmètre → Internet via `192.0.2.1` | TCP 80, 443 | F07 / R06 | **Autorisé** |
| Infrastructure | périmètre → contrôleur de domaine LABDOM | TCP/UDP 53, 88, 389, 464 ; TCP 135, 445, 3268, 49152–65535 ; UDP 123 | F08 / R07 | **Autorisé** |
| Guardicore | périmètre → agrégateur (`192.0.2.131`) | TCP 443 | F09 / R08 | **Autorisé** |
| Guardicore | périmètre → Centra (`192.0.2.130`) | TCP 443 | F10 / R09 | **Autorisé** |
| Guardicore | agrégateur → Centra | — | géré par l'encadrant | **Autorisé** |
| Isolation | machines du binôme → périmètre, **y compris RDP** | tous | X01 / R12 | **Bloqué** |
| Isolation | `srv-rh01` → `cl-rh01` (hors RDP) | tous | X02 / R11 | **Bloqué** |
| Filtrage | tout → `srv-rh01` | 135, 139, 443, 1433, 5985 et ports non listés | X03 / R11 | **Bloqué** |

## Flux ajoutés après observation

La phase d'alerte a révélé des flux légitimes **absents de la matrice théorique** — c'est
exactement son rôle.

| Flux | Découverte | Traitement |
|---|---|---|
| **Windows Delivery Optimization** (TCP 7680) | Distribution pair-à-pair des mises à jour Windows entre machines du réseau. N'apparaît dans aucune documentation applicative, et **bidirectionnel**. | Deux règles d'autorisation : `R13-1` (réception) et `R13-2` (transmission) |
| **Flux sortants vers les machines du binôme** | Le blocage initial ne couvrait que le sens entrant : une connexion RDP **depuis** le périmètre vers une machine du binôme réussissait toujours. | Règle `R15` en `Override Block` |

---

**Suite** → [Schéma d'étiquetage](schema-labels.md) · [Politique de segmentation](politique-segmentation.md)
