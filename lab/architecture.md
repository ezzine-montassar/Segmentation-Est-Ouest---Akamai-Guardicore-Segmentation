# Architecture du réseau de test

> Sources : **Livrable IV** §1.1 et **Livrable V** §1.1

## Topologie

Six machines sur un seul LAN commuté — `192.0.2.0/24`, un commutateur.

```mermaid
flowchart TB
    INET(["Internet"])
    GW["Passerelle / DHCP<br/>192.0.2.1"]
    DNS["DNS interne<br/>192.0.2.2"]
    DNSP["DNS public Cloudflare<br/>1.1.1.1"]

    subgraph GC["Infrastructure Guardicore"]
        CEN["Centra — management<br/>192.0.2.130<br/>App:Guardicore · Role:Management"]
        AGG["Agrégateur<br/>192.0.2.131<br/>App:Guardicore · Role:Agregateur"]
    end

    subgraph P1["Périmètre App:PortailRH — Owner:EquipeA"]
        CL["cl-rh01<br/>192.0.2.119<br/>Env:Lab · Role:Client"]
        SRV["srv-rh01<br/>192.0.2.121<br/>Env:Lab · Role:Serveur"]
    end

    subgraph P2["Périmètre du binôme — boîtes noires"]
        CLA["cl-tiers<br/>192.0.2.120"]
        SRVA["srv-tiers<br/>192.0.2.122"]
    end

    PARROT["Hôte d'administration<br/>Parrot Linux<br/>client RDP"]

    CL -- "F01 TCP 80<br/>F02 TCP 445" --> SRV
    PARROT -- "F03 RDP 3389" --> SRV
    PARROT -- "F03 RDP 3389" --> CL
    CL --> AGG
    SRV --> AGG
    AGG --> CEN
    CL -. "F10 TCP 443" .-> CEN
    SRV -. "F10 TCP 443" .-> CEN
    CL --> GW
    SRV --> GW
    GW --> INET
    CL --> DNS
    SRV --> DNS
    CL -. "X01 bloqué<br/>dans les deux sens" .-x CLA
    SRV -. "X01 bloqué" .-x SRVA
```

## Inventaire

| Nom | Rôle | Adresse IP | Labels Guardicore |
|---|---|---|---|
| **Passerelle / DHCP** | Routeur du LAN, sortie Internet, serveur DHCP | `192.0.2.1` | Désigné par IP |
| **DNS interne** | Résolution de noms | `192.0.2.2` | Désigné par IP |
| **DNS public** | Résolution de noms Internet (Cloudflare) | `1.1.1.1` | Désigné par IP |
| **Centra** | Serveur de management | `192.0.2.130` | `App:Guardicore`, `Role:Management` |
| **Agrégateur** | Agrégateur | `192.0.2.131` | `App:Guardicore`, `Role:Agregateur` |
| **cl-rh01** | Poste utilisateur / admin | `192.0.2.119` | `Env:Lab`, `App:PortailRH`, `Role:Client`, `Owner:EquipeA` |
| **srv-rh01** | Serveur web + SQL + fichiers | `192.0.2.121` | `Env:Lab`, `App:PortailRH`, `Role:Serveur`, `Owner:EquipeA` |
| **cl-tiers** | Machine cliente (boîte noire) | `192.0.2.120` | Géré par l'autre binôme |
| **srv-tiers** | Serveur (boîte noire) | `192.0.2.122` | Géré par l'autre binôme |
| **Hôte Parrot Linux** | Poste d'administration (client RDP) | — | Désigné par IP |
| **Contrôleur de domaine LABDOM** | Authentification et stratégies du domaine | voir note ci-dessous | Désigné par IP |
| **Commutateur** | Commutateur LAN | — | — |

> [!NOTE]
> **Incohérence relevée dans les livrables, à trancher.** Le tableau d'inventaire du
> livrable IV indique le contrôleur de domaine LABDOM en `198.51.100.2`, alors que la règle
> `R07` (livrables IV et V) le place en `192.0.2.2` — soit la même adresse que le DNS
> interne, ce qui est cohérent avec un contrôleur de domaine Active Directory assurant aussi
> le rôle DNS.
>
> L'adresse réelle se vérifie sur chaque machine avec :
> ```powershell
> nltest /dsgetdc:LABDOM
> ```
> Si le contrôleur est bien en `198.51.100.2`, il est hors du LAN `192.0.2.0/24` et les
> flux `F08` traversent la passerelle — ce qui ne change pas la règle, mais change la lecture
> de la carte Reveal.

## L'application de test : PortailRH

Un **portail RH interne** : site web hébergé sur IIS, connecté à une base de données SQL
Server et à un partage de fichiers. Il a été choisi parce qu'il génère **quatre familles de
flux réseau** distinctes : web, base de données, transfert de fichiers et administration.

### Besoins fonctionnels

- Les employés consultent l'annuaire RH via un navigateur (`http://192.0.2.121/rh`).
- Le site lit les données dans la base `RH_DB` (table `Employes`).
- Les employés déposent et consultent des documents sur le partage réseau
  `\\192.0.2.121\DocumentsRH`.
- Un administrateur gère le serveur à distance via **RDP**, et la base de données via
  **SSMS** — en local sur le serveur, dans une session RDP.

### Composants installés

| Machine | Rôle métier | Logiciels | Ports en écoute |
|---|---|---|---|
| **srv-rh01** (Windows Server) | Serveur web, base de données et fichiers | IIS avec ASP classique, SQL Server 2022 Express, SSMS, rôle Serveur de fichiers, agent Guardicore | TCP 80, 1433 *(écoute locale uniquement)*, 445, 3389 |
| **cl-rh01** (Windows 10) | Poste utilisateur et poste d'administration | Navigateur web, client RDP, agent Guardicore | Aucun port métier en écoute |

### Services exposés par srv-rh01

| Service | Port | Processus Windows | Composant | Consommé par |
|---|---|---|---|---|
| Portail web IIS | TCP 80 | `System` (http.sys), `w3wp.exe` | Portail RH | Navigateur de `cl-rh01` |
| SQL Server Express | TCP 1433 | `sqlservr.exe` | `RH_DB` | Site IIS et SSMS, **en local sur le serveur — aucun accès réseau** |
| Partage SMB | TCP 445 | `System` | `DocumentsRH` | Explorateur de `cl-rh01` |
| Bureau à distance | TCP/UDP 3389 | `svchost.exe` (TermService) | — | Client RDP de l'hôte Parrot (principal) et de `cl-rh01` (secours) |

## Exigences de sécurité — ce que la segmentation doit garantir

1. **Seul `cl-rh01`** peut joindre le portail web (TCP 80) et le partage (445) de
   `srv-rh01`.
2. **La base SQL (1433) n'est joignable par aucune machine du réseau** : elle s'administre en
   local sur `srv-rh01`, dans une session RDP. Ce choix est structurant — il supprime
   purement et simplement le port le plus convoité du périmètre.
3. **Le RDP (3389)** vers `srv-rh01` et `cl-rh01` est autorisé **depuis toute
   source** — dont l'hôte Parrot d'où l'administrateur gère les VM, et `cl-rh01` comme
   poste de secours — **sauf depuis les machines du binôme**.
4. **Aucun autre flux** entre le périmètre PortailRH et les machines du binôme, **dans les
   deux sens**.
5. **Les services réseau restent ouverts** : DNS, DHCP, accès Internet via la passerelle,
   agents → agrégateur, accès à Centra en TCP 443, NTP, contrôleur de domaine LABDOM.
6. **Tout flux non listé dans la matrice** est d'abord signalé (`Alert`), puis bloqué
   (`Block`) une fois la matrice validée.
7. **La politique s'exprime par labels** pour les machines du périmètre ; les éléments hors
   du périmètre (machines du binôme, DNS, passerelle, contrôleur de domaine, Internet) sont
   désignés par leur adresse IP.

---

**Suite** → [Matrice des flux](matrice-flux.md)
