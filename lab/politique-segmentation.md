# Politique de segmentation du périmètre PortailRH

> Sources : **Livrable IV** §2.5 et **Livrable V** §1

La politique traduit la [matrice des flux](matrice-flux.md) en règles Guardicore. Elle repose
sur les **labels** attribués aux workloads plutôt que sur leurs adresses IP : les machines du
périmètre sont désignées par `App:PortailRH`, `Role:Client` et `Role:Serveur`, et
l'infrastructure Guardicore par `App:Guardicore` associé à `Role:Agregateur` ou
`Role:Management`. **Seuls les éléments extérieurs au périmètre et non gérés par un agent**
— serveurs DNS, passerelle, contrôleur de domaine, machines du binôme, Internet — sont
désignés par leur adresse IP.

> Version exploitable en tableur : [regles-segmentation.csv](regles-segmentation.csv)

## Les six types de règles et leur ordre de priorité

Les règles **Override** sont évaluées en premier et l'emportent sur toutes les règles
normales ; les règles normales ne s'appliquent que si aucune règle Override ne correspond au
flux. À l'intérieur de chaque niveau, **le blocage l'emporte sur l'autorisation, qui
l'emporte sur l'alerte**.

```
Override Block  >  Override Allow  >  Override Alert  >  Block  >  Allow  >  Alert
```

| Type | Effet | Usage dans cette politique |
|---|---|---|
| **Override Block** | Bloque le flux de manière absolue, sans qu'aucune autre règle ne puisse le rétablir | Interdictions sans exception — isolement d'une machine compromise ; ici `R12` et `R15` |
| **Override Allow** | Autorise le flux **même si** une règle `Block` le concerne | Flux légitimes qui doivent traverser la barrière de protection du périmètre : `R01`, `R02`, `R04`–`R09`, `R13` |
| **Override Alert** | Génère une alerte prioritaire sur les règles normales | Détection avant blocage : `R14` |
| **Block** | Bloque le flux et journalise la tentative, sauf si une règle `Override Allow` l'autorise | Barrière de protection du périmètre : `R11` |
| **Allow** | Autorise le flux, **sauf** si une règle `Block` le concerne | Quand une exception de blocage doit rester possible : `R03` |
| **Alert** | Laisse passer le flux tout en générant une alerte | Phase de validation : `R10` |

> [!WARNING]
> **Cet ordre est à vérifier dans l'interface de la version déployée.** Le livrable IV avait
> d'abord retenu l'hypothèse `Allow prioritaire > Block > Allow simple > Alert`, en notant
> explicitement qu'elle restait à confirmer — l'ordre réel, relevé dans l'interface, est
> celui donné ci-dessus. Il conditionne le comportement de `R03`, `R11` et `R12`.

## Bloc 1 — Règles applicatives

Ces règles autorisent les deux services métier **uniquement entre le poste client et le
serveur**.

### R01 — Accès au portail web PortailRH (HTTP)
- **Source** : `App:PortailRH` + `Role:Client` (`cl-rh01`)
- **Destination** : `App:PortailRH` + `Role:Serveur` (`srv-rh01`)
- **Port** : TCP 80
- **Action** : `Override Allow` — phase 1
- **Flux couvert** : F01

### R02 — Accès au partage de fichiers DocumentsRH (SMB)
- **Source** : `App:PortailRH` + `Role:Client`
- **Destination** : `App:PortailRH` + `Role:Serveur`
- **Port** : TCP 445 — processus destination `System` (affinage recommandé)
- **Action** : `Override Allow` — phase 1
- **Flux couvert** : F02

> [!NOTE]
> **La base de données SQL Server (TCP 1433) ne fait l'objet d'aucune règle
> d'autorisation.** Le portail l'interroge en local sur le serveur, et son administration
> s'effectue dans une session RDP sur `srv-rh01`. Le port le plus convoité du périmètre
> n'existe donc tout simplement pas sur le réseau.

## Bloc 2 — Administration à distance

### R03 — Administration RDP des machines du périmètre
- **Source** : **toute source** (`Any`), dont l'hôte Parrot Linux et `cl-rh01`
- **Destination** : `App:PortailRH` (`srv-rh01` et `cl-rh01`)
- **Ports** : TCP 3389 et UDP 3389
- **Action** : **`Allow` simple — non prioritaire** — phase 1
- **Flux couvert** : F03

> **Le caractère non prioritaire de `R03` est volontaire.** Combiné à la règle de blocage
> `R12`, il produit l'effet « **RDP autorisé pour tous, sauf depuis les machines du
> binôme** » : une connexion RDP depuis l'hôte Parrot n'est visée par aucune règle `Block`
> et passe grâce à `R03`, tandis qu'une connexion depuis une machine du binôme est visée par
> `R12`, qui l'emporte sur une autorisation simple.
>
> Si la version de Centra permet une **exclusion dans la source** d'une règle, `R03` peut
> être écrite plus explicitement avec la source « `Any` sauf `192.0.2.120` et
> `192.0.2.122` ».

## Bloc 3 — Services réseau

Ces règles garantissent le fonctionnement réseau des deux machines : résolution de noms,
adressage, synchronisation horaire, authentification dans le domaine et accès Internet.

### R04 — Résolution de noms (DNS) et synchronisation horaire (NTP)
- **Source** : `App:PortailRH`
- **Destination** : serveurs DNS `192.0.2.2` et `1.1.1.1` ; source NTP
- **Ports** : UDP et TCP 53 ; UDP 123
- **Action** : `Override Allow` — phase 1
- **Flux couverts** : F04, F05

### R05 — Adressage dynamique (DHCP)
- **Source et destination** : `App:PortailRH` d'une part, serveur DHCP `192.0.2.1` et
  adresse de diffusion `255.255.255.255` d'autre part, **dans les deux sens**
- **Ports** : UDP 67 et UDP 68
- **Action** : `Override Allow` — phase 1
- **Flux couvert** : F06

### R06 — Accès à Internet via la passerelle
- **Source** : `App:PortailRH`
- **Destination** : Internet — toute adresse hors du réseau `192.0.2.0/24`, joint à
  travers la passerelle `192.0.2.1`
- **Ports** : TCP 80 et TCP 443
- **Action** : `Override Allow` — phase 1
- **Flux couvert** : F07

> La passerelle `192.0.2.1` **n'apparaît pas comme destination** dans Guardicore pour
> cette règle : ce sont les serveurs Internet joints *à travers* elle qui apparaissent.

### R07 — Authentification dans le domaine (contrôleur de domaine LABDOM)
- **Source** : `App:PortailRH`
- **Destination** : contrôleur de domaine du domaine LABDOM
  *(adresse à identifier avec `nltest /dsgetdc:LABDOM` — voir la [note sur l'incohérence relevée](architecture.md#inventaire))*
- **Ports** : TCP/UDP 53 (DNS), TCP/UDP 88 (Kerberos), TCP/UDP 389 (LDAP), TCP 445 (SMB,
  stratégies de groupe), TCP 135 et TCP 49152–65535 (RPC), TCP/UDP 464 (changement de mot de
  passe Kerberos), TCP 3268 (catalogue global), UDP 123 (NTP)
- **Action** : `Override Allow` — phase 1
- **Justification** : les comptes utilisés sur les machines sont des **comptes de domaine** ;
  sans ces flux, l'ouverture de session et la synchronisation horaire peuvent échouer
- **Flux couvert** : F08

## Bloc 4 — Plateforme Guardicore

Ces règles maintiennent la communication entre les agents et l'infrastructure de
segmentation. **Elles ne doivent jamais être bloquées** : sans elles, les agents ne reçoivent
plus la politique et ne remontent plus les flux.

### R08 — Communication des agents avec l'agrégateur
- **Source** : `Env:Lab` — **tous les agents du laboratoire**
- **Destination** : `App:Guardicore` + `Role:Agregateur` (`192.0.2.131`)
- **Port** : TCP 443
- **Action** : `Override Allow` — phase 1, **règle commune aux deux binômes**
- **Flux couvert** : F09

### R09 — Accès au serveur de management Centra
- **Source** : `App:PortailRH` (`cl-rh01` et `srv-rh01`)
- **Destination** : `App:Guardicore` + `Role:Management` (`192.0.2.130`)
- **Port** : TCP 443
- **Action** : `Override Allow` — phase 1
- **Flux couvert** : F10

## Bloc 5 — Protection du périmètre

Ces règles constituent la barrière de protection (*ring-fence*). Elles s'appliquent à tout
flux entrant **qui n'est pas couvert par une règle précédente**.

### R10 — Surveillance du périmètre *(phase de validation)*
- **Source** : toute source (`Any`)
- **Destination** : `App:PortailRH`
- **Ports** : tous
- **Action** : `Alert` — phase 2
- **Rôle** : chaque alerte révèle un flux oublié dans la matrice ou un flux illégitime ; la
  matrice est corrigée **jusqu'à ce que seules les tentatives de test déclenchent des
  alertes**

### R11 — Barrière de protection (ring-fence) du périmètre
- **Source** : toute source (`Any`)
- **Destination** : `App:PortailRH`
- **Ports** : tous, **sauf TCP et UDP 3389**
- **Action** : `Block` — phase 3, **en remplacement de `R10`**
- **Flux couverts** : X02 (serveur vers poste client) et X03 (ports non autorisés,
  notamment 135, 139, 443, 1433 et 5985)

### R12 — Isolation vis-à-vis des machines du binôme
- **Source** : `192.0.2.120` et `192.0.2.122` — traitées comme des **boîtes noires**
- **Destination** : `App:PortailRH`
- **Ports** : **tous, y compris TCP et UDP 3389**
- **Action** : `Override Block` — phase 3
- **Flux couvert** : X01 — aucune relation métier n'existant entre les deux périmètres ;
  cette règle bloque notamment **le mouvement latéral par SMB et par RDP**

## Bloc 6 — Règles ajoutées après observation

C'est la partie la plus instructive de la politique : **aucune de ces règles n'était prévue
dans la matrice théorique.** Elles résultent de la phase d'alerte.

### R13-1 / R13-2 — Windows Delivery Optimization

La publication de la règle d'alerte `R10` a immédiatement déclenché des alertes sur des flux
associés au service **Windows Delivery Optimization** — le mécanisme de distribution
pair-à-pair des mises à jour Windows, par lequel les machines du réseau s'échangent des
paquets entre elles sur **TCP 7680**.

Le service étant nécessaire au bon fonctionnement du réseau de test, **deux** règles ont été
créées — une par sens :

| Règle | Source | Destination | Port | Action |
|---|---|---|---|---|
| **R13-1** *(réception)* | `192.0.2.229` | `App:PortailRH` | TCP 7680 | `Override Allow` |
| **R13-2** *(transmission)* | `App:PortailRH` | `192.0.2.0/24` | TCP 7680 | `Override Allow` |

> **Démarche suivie.** Avant d'autoriser, le fonctionnement du mécanisme a été étudié et le
> port d'écoute identifié. **On n'autorise pas un flux pour faire taire une alerte : on le
> comprend d'abord.**

### R14 — Alerte sur le trafic RDP depuis les machines du binôme
- **Source** : `192.0.2.120` et `192.0.2.122`
- **Destination** : `App:PortailRH`
- **Ports** : TCP 3389
- **Action** : `Override Alert`

Puisque `R03` autorise le RDP depuis toute source en `Allow` simple, cette règle **prioritaire**
permet de **détecter et d'identifier** les tentatives de connexion RDP provenant des machines
du binôme, avant de les bloquer. Après publication, une connexion RDP depuis
`192.0.2.120` vers `192.0.2.121` a bien déclenché l'alerte attendue — et la solution
a également détecté les flux HTTP depuis ces machines vers le serveur web.

Cette règle a ensuite été **transformée en règle de blocage** (`R12`) pour isoler
effectivement le périmètre.

### R15 — Blocage des flux sortants vers les machines du binôme
- **Source** : `App:PortailRH`
- **Destination** : `192.0.2.120` et `192.0.2.122`
- **Ports** : tous
- **Action** : `Override Block`

> **Pourquoi cette règle existe.** `R12` ne bloquait que le sens **entrant**. Une connexion
> RDP établie **depuis** une machine du périmètre **vers** une machine du binôme réussissait
> toujours. `R15` ferme ce sens.
>
> **Leçon générale : « isoler A de B » demande deux règles**, sauf si l'outil propose une
> règle bidirectionnelle explicite. Une barrière de protection qui ne filtre que l'entrée
> laisse un canal d'exfiltration ouvert.

## Déploiement en trois phases

Les règles sont publiées en trois phases successives, **chacune validée avant la suivante**,
afin de ne jamais interrompre un flux légitime.

| Phase | Règles | Actions | Critère de passage |
|---|---|---|---|
| **1 — Autorisation** | `R01`–`R09` | Création et publication ; aucun flux n'est bloqué, et Reveal indique pour chaque flux s'il est couvert par une règle | Tous les flux légitimes couverts |
| **2 — Alerte** | `R10`, puis `R13`, `R14` | Publication et observation pendant **au moins 24 heures** ; toute alerte est analysée et la matrice corrigée si nécessaire | Plus aucune alerte sur un flux légitime |
| **3 — Blocage** | `R11`, `R12`, `R15` | **Après une sauvegarde (snapshot) des machines** : remplacement de `R10` par `R11`, puis ajout de `R12` et `R15`, et exécution **immédiate** des scénarios de test | Les tests positifs passent, les tests négatifs échouent |

**En cas d'interruption d'un service, la révision de la phase 2 est restaurée.**

Chaque publication crée une **révision de la politique dans Centra, commune à l'ensemble des
agents**. Les publications sont donc coordonnées avec l'autre binôme et accompagnées d'un
commentaire identifiant leur auteur et la phase concernée.

## Création d'une règle dans la console

*Enforce → Rules → + Create rule*, puis renseigner :

| Champ | Contenu |
|---|---|
| **Source** et **Destination** | des labels (`App:PortailRH`, `Role:Client`…) |
| **Adresse IP** | une adresse, un sous-réseau, ou `Any` |
| **Ports et protocole** | les ports et le protocole concernés |
| **Action** | l'action à appliquer au flux |
| **Commentaire** | **le numéro de la règle et le flux couvert**, par exemple `R01 - F01 - Portail HTTP` |

> Le commentaire n'est pas décoratif : **il assure la traçabilité entre les règles
> configurées dans Centra et celles présentées dans le rapport.** Sans lui, une politique de
> quinze règles devient illisible au bout de trois semaines.

---

**Suite** → [Plan de tests](plan-tests.md)
