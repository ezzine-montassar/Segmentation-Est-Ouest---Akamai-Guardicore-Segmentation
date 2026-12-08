# 5. Étude de cas : conception d'une politique de segmentation

> Source : **Livrable III** (02/11/2026) — [PDF](../livrables/Livrable-3-Ezzine-Montassar.pdf)

> [!NOTE]
> **TechNova est une entreprise fictive.** Le cahier des charges de cet exercice a été
> produit comme sujet d'entraînement et figure intégralement en annexe A du livrable III :
> inventaire de 14 serveurs, règles de pare-feu existantes, description du fonctionnement
> applicatif, 14 exigences, 7 contraintes, et un extrait **brut et non trié** de 33 flux
> observés par Reveal sur 14 jours (annexe B).
>
> L'intérêt de l'exercice tient à ce dernier point : les flux ne sont pas pré-classés. Le
> travail consiste à les lire, à en déduire ce qui est légitime, ce qui est un reste de
> configuration, et ce qui est une attaque en cours.

## 5.1 Le cas

**TechNova** distribue du matériel informatique ; son site e-commerce **NovaStore** réalise
~40 % du chiffre d'affaires, doit rester disponible 24 h/24 et gère ~120 000 comptes
clients. L'application repose sur trois serveurs : `SRV-WEB-01` (Nginx, DMZ),
`SRV-APP-01` (Tomcat) et `SRV-DB-01` (PostgreSQL 15).

Constats de l'audit :

1. Tous les serveurs internes, applicatifs comme d'infrastructure, **partagent le même
   VLAN**, sans aucun filtrage entre eux.
2. Les règles du pare-feu entre zones sont très permissives.
3. Depuis un poste compromis par un hameçonnage simulé, les auditeurs ont atteint
   **directement le service PostgreSQL** et les interfaces d'administration de plusieurs
   serveurs.
4. **Aucune matrice des flux à jour** n'existe : la documentation date de la mise en
   production, en 2021.

### Les quatre zones

| Zone | VLAN | Sous-réseau | Contenu |
|---|---|---|---|
| DMZ | 10 | `172.16.10.0/24` | Serveur web, proxy sortant, relais SMTP |
| Serveurs | 20 | `10.20.0.0/24` | Tous les serveurs internes : applications **et** infrastructure |
| Utilisateurs | 30 | `10.30.0.0/23` | ~200 postes de travail |
| Administration | 40 | `10.40.0.0/24` | Bastion et postes des administrateurs |

### Les règles de pare-feu problématiques

Le pare-feu filtre entre zones, mais la plupart de ses règles reposent sur un principe de
« tout autoriser », ce qui rend le réseau **plat en pratique**.

| Règle | Problème | Flux observés qui en profitent |
|---|---|---|
| **R2** Internet → WEB TCP 22 | SSH exposé sur Internet depuis 2021, par une règle « temporaire » | F03 (2 314 adresses, 96 512 connexions) |
| **R3** DMZ → Serveurs, tout | La DMZ atteint tout le VLAN 20 | F12, F13 (balayage depuis `SRV-WEB-01`) |
| **R4** Serveurs → DMZ, tout | Aucun filtrage vers la DMZ | — |
| **R5** Utilisateurs → Serveurs, tout | Les postes atteignent la base et SSH | F05, F06 (postes développeurs) |
| **R7** Administration → tout | Le bastion est contournable | F08 (poste admin → SSH direct) |
| **R8** Serveurs → Internet 80/443 | Sortie directe, sans proxy | F18 (APP → PSP), F23 (DB → `192.0.2.45`) |

> **Enseignement.** Une règle « temporaire » non documentée et jamais retirée est, quatre
> ans plus tard, le point d'entrée de l'attaque. Le commentaire de la règle R2 — *« temporaire,
> maintenance prestataire web, 2021 »* — est à lui seul un indicateur de risque.

### Les ports standard à identifier

Le cahier des charges ne donnait **que** les ports propres à NovaStore ou peu connus. Il
fallait reconstituer les autres :

| Service | Port | Service | Port |
|---|---|---|---|
| PostgreSQL | TCP 5432 | SMB | TCP 445 |
| SSH / SCP | TCP 22 | SMTP / submission | TCP 25 / 587 |
| RDP | TCP 3389 | Zabbix passif / actif | TCP 10050 / 10051 |
| DNS | UDP 53 + TCP 53 | Syslog sur TLS | TCP 6514 |
| NTP | UDP 123 | Squid | TCP 3128 |
| LDAP / LDAPS | TCP 389 / 636 | Bacula FD / SD | TCP 9102 / 9103 |
| Kerberos, catalogue global | TCP/UDP 88, TCP 3268/3269 | | |

## 5.2 Le résultat le plus important : l'incident découvert avant la politique

Quatre flux de l'annexe B, **lus ensemble**, décrivent une compromission en cours.

| Flux | Observation | Pourquoi c'est suspect |
|---|---|---|
| **F03** | 96 512 connexions SSH depuis 2 314 adresses Internet vers `SRV-WEB-01`, J1 à J14 | Force brute typique, permise par la règle « temporaire » R2 de 2021 |
| **F12** | Script `/opt/scripts/check_db.py` sur `SRV-WEB-01` se connectant à la base toutes les 5 min | Le serveur exposé à Internet **détient les identifiants de la base** |
| **F13** | Processus `/tmp/.cache/kworkerd` sur `SRV-WEB-01`, J9 de 02 h 14 à 02 h 31 : **1 016 tentatives** vers tout `10.20.0.0/24` sur 22, 445, 3389, 5432 | Binaire caché dans `/tmp`, nom imitant un thread du noyau, balayage de ports : mouvement latéral. **27 connexions abouties**, dont 9 vers la base et 5 vers le SSH de `SRV-APP-01` |
| **F23** | `curl` sur `SRV-DB-01` vers `192.0.2.45:443`, chaque nuit à 03 h 12 **depuis J9** | Une base n'a aucune raison de sortir sur Internet. Même jour que le balayage. Le `pg_dump` local est réalisé avant la sauvegarde de 01 h 00 : **un export complet est sur le disque quand `curl` s'exécute** |

### La chaîne reconstituée

```mermaid
flowchart LR
    I["Internet<br/>2 314 adresses"] -- "F03 : force brute SSH<br/>(règle R2 de 2021)" --> W["SRV-WEB-01<br/>DMZ, exposé"]
    W -- "F12 : identifiants<br/>de la base présents" --> CRED["check_db.py"]
    W -- "F13 : balayage J9<br/>02h14 → 02h31" --> SCAN["VLAN 20 entier<br/>22 / 445 / 3389 / 5432"]
    SCAN -- "27 connexions abouties<br/>dont 9 vers 5432" --> D["SRV-DB-01<br/>120 000 clients"]
    D -- "F23 : chaque nuit<br/>03h12 depuis J9" --> X["192.0.2.45<br/>exfiltration probable"]
```

Ces flux révèlent à la fois une **probable exfiltration des données de 120 000 clients** et
les failles qui l'ont rendue possible : un SSH exposé sur Internet, des identifiants stockés
en DMZ, un tier web capable de joindre la base, et des serveurs internes libres de sortir
sur Internet.

### Mesures de confinement proposées au RSSI

Ce constat est transmis **le jour même, avant toute autre action** :

1. **Bloquer immédiatement** les quatre flux F03, F12, F13 et F23 (règles B-01 à B-04) :
   ces flux n'ont aucun besoin métier, leur blocage ne coupe donc pas le site.
2. **Prendre un instantané** des VM `SRV-WEB-01` et `SRV-DB-01` avant toute correction,
   pour conserver les preuves.
3. **Changer le mot de passe** du compte PostgreSQL utilisé par `check_db.py` et de tous les
   comptes de la base.
4. **Analyser les 15 couples serveur/port** atteints par F13 : les serveurs concernés sont à
   considérer comme potentiellement compromis.
5. **Informer la direction** : des données personnelles ont pu être exfiltrées, ce qui peut
   imposer une notification à l'autorité de protection des données.

> **Enseignement central du livrable.** La cartographie de flux n'est pas seulement un
> préalable à l'écriture des règles : c'est un **outil de détection**. Avant de cloisonner,
> il faut regarder ce que l'observation a déjà révélé. **Le confinement passe avant le
> cloisonnement.**

## 5.3 Hypothèses de travail

L'énoncé exigeait que toute hypothèse soit écrite et justifiée — démarche directement
réutilisée dans le laboratoire du livrable IV.

| # | Hypothèse | Justification |
|---|---|---|
| H1 | Le back-office (9443) est ouvert à tout le VLAN Utilisateurs, sauf aux postes développeurs | Sans agent sur les postes, impossible de distinguer les 30 utilisateurs du back-office par IP (DHCP). L'application vérifie déjà le groupe AD |
| H2 | Le flux direct F18 (APP → PSP) est un reste de configuration | La même API est déjà appelée via le proxy (F17 ≈ F14). Tomcat doit être reconfiguré **avant** le blocage |
| H3 | Le flux LDAP 389 (F21) est un repli non chiffré ; LDAPS (F20) suffit | LDAP en clair transporte les identifiants du back-office |
| H4 | La synchronisation ERP (F24, `NovaSync.exe`) est l'interface installée par l'éditeur en 2021 | Régulière (toutes les 15 min) et non modifiable avant six mois : autorisée et documentée **comme exception** |
| H5 | Le flux Zabbix vers TCP 8080 (F26) est la sonde de disponibilité | L'énoncé mentionne une sonde applicative ; le flux est périodique |
| H6 | `check_db.py` (F12) n'a aucun besoin documenté | Seule une composante ayant un besoin documenté peut joindre la base ; le tier web n'en a pas |
| H7 | Les étiquettes sont attribuées à partir du nom des VM (`SRV-<RÔLE>-<NN>`) | La convention est respectée partout et l'intégration vSphere remonte les noms ; aucun tag vSphere n'existe |

## 5.4 Schéma d'étiquetage

Deux clés pour les serveurs gérés, une clé pour les actifs sans agent.

| Clé | Valeurs | Attribution |
|---|---|---|
| `App` | NovaStore, ERP, Fichiers, Infra | **Automatique**, critère sur le nom de la VM : `SRV-WEB-*`, `SRV-APP-*`, `SRV-DB-*` → NovaStore ; `SRV-ERP-*` → ERP ; `SRV-FILE-*` → Fichiers ; les autres → Infra |
| `Rôle` | Web, App, DB, Proxy, SMTP, AD, Supervision, Sauvegarde, SIEM, Dépôt, Bastion, ERP, Fichiers | **Automatique**, critère sur le nom : `SRV-<RÔLE>-*` → `Rôle:<RÔLE>` |
| `Réseau` (actifs sans agent) | Internet, Postes-Utilisateurs, Postes-Dev, Postes-Admin, PSP | **Plages d'adresses** : Internet = adresses publiques ; Postes-Utilisateurs = `10.30.0.0/23` ; Postes-Dev = `10.30.1.50–52` ; Postes-Admin = `10.40.0.101–105` ; PSP = `203.0.113.80` |

Deux **groupes d'étiquettes** permettent d'écrire une seule fois les règles d'infrastructure :

- `GRP-Serveurs` : tous les actifs ayant une étiquette `App` (tous les serveurs gérés) ;
- `GRP-Linux` : les rôles hébergés sous Linux, pour les mises à jour depuis le miroir.

**Test de robustesse (exigence EX-13).** Si l'on crée `SRV-WEB-02`, son nom correspond au
critère `SRV-WEB-*` : elle reçoit automatiquement `App:NovaStore` et `Rôle:Web`, et toutes
les règles écrites pour `Rôle:Web` s'appliquent **sans en modifier aucune**.

> **Contrôle qualité à mettre en place.** Si un serveur est mal nommé, il n'aura pas
> d'étiquette et ne profitera d'aucune règle d'autorisation. D'où un contrôle simple :
> vérifier régulièrement qu'aucun actif géré n'est sans étiquette `Rôle`.

## 5.5 La politique : 30 règles nommées en six blocs

Chaque règle précise le port, le protocole, le sens et le processus quand il est connu.
**Aucune règle n'autorise « tout » entre deux groupes.**

| Bloc | Objet | Règles |
|---|---|---|
| **1** | Blocages prioritaires (incident) | `B-01` SSH-Internet · `B-02` Web-vers-DB · `B-03` DB-vers-Internet · `B-04` Dev-vers-Prod |
| **2** | Services d'infrastructure partagés — écrits **une seule fois** pour `GRP-Serveurs` | `I-01` DNS · `I-02` NTP · `I-03` Zabbix-passif · `I-04` Zabbix-actif · `I-05` Bacula-FD · `I-06` Bacula-SD · `I-07` Syslog-TLS · `I-08` Mises-à-jour |
| **3** | Administration par le bastion | `A-01` RDP-Bastion · `A-02` SSH-Admin · `A-03` pgAdmin |
| **4** | Flux applicatifs de NovaStore | `N-01` Site-public · `N-02` Back-office · `N-03` Web-vers-App · `N-04` App-vers-DB · `N-05` ERP-vers-DB · `N-06` App-vers-Proxy · `N-07` App-vers-SMTP · `N-08` App-LDAPS · `N-09` Export-compta · `N-10` Sonde-Zabbix |
| **5** | Sorties des relais vers Internet | `R-01` Proxy-sortant · `R-02` SMTP-sortant |
| **6** | Cloisonnement (*ring-fence*) | `C-01` Entrée-NovaStore · `C-02` Sortie-NovaStore · `C-03` Sortie-Relais — `Alert`, puis `Block` |

Le bloc 6 ne s'applique **qu'aux flux qu'aucune règle des blocs 2 à 5 n'a autorisés**. Tout
accès SSH, RDP ou PostgreSQL vers NovaStore hors bastion n'est couvert par aucune règle
`Allow` : il est donc arrêté par le ring-fence, **sans qu'il soit nécessaire de l'interdire
explicitement**.

### Trois décisions, pas deux

La matrice distingue `Autoriser`, `Bloquer` et **`Sous condition`** — flux nécessaire mais à
corriger avant d'être autorisé définitivement :

| Flux | Décision | Correction exigée |
|---|---|---|
| F24 ERP → DB | Sous condition | Besoin métier réel (H4), restreint au processus `NovaSync.exe` ; chiffrement TLS à demander à l'éditeur |
| F19 APP → SMTP | Sous condition | STARTTLS obligatoire sur Postfix |
| F22 APP → FILE | Sous condition | Chiffrement SMB 3 à activer |
| F28 serveurs → BKP | Sous condition | TLS Bacula à activer |

## 5.6 Déploiement progressif et retour arrière

Trois étapes, chacune validée avant la suivante, dans le respect du créneau de changement
(dimanche 02 h – 05 h) et du gel de changements du 20 novembre au 2 décembre (Black Friday).

| Étape | Actions | Critère de passage |
|---|---|---|
| **0. Confinement** | Publier `B-01` à `B-04` en `Block` ; mesures de confinement | Plus aucun flux F03, F12, F13, F23 dans Reveal |
| **1. Observation** | Créer étiquettes et règles `Allow` ; raccorder la plateforme au SIEM ; corriger F18, F19, F21, F22 | Tous les flux légitimes de la matrice sont couverts par une règle `Allow` |
| **2. Alerte** | Publier `C-01` à `C-03` en `Alert` ; analyser chaque alerte ; **observer le pic du Black Friday sans rien bloquer** | 14 jours sans alerte sur un flux légitime ; tests réussis |
| **3. Blocage** | Passer `C-01` à `C-03` en `Block`, **un tier à la fois** (DB, puis APP et WEB) | Sonde de supervision et paiements OK pendant 24 h |

**Plan de retour arrière.** Si la sonde échoue ou si des paiements ne sont plus confirmés
après un passage en blocage, l'astreinte republie la révision précédente de la politique
(`C-01`–`C-03` en `Alert`). En dernier recours, les agents concernés repassent en mode
*Monitoring*. Le flux en cause est ensuite analysé et ajouté à la matrice si nécessaire.

## 5.7 Tests de validation

14 tests, positifs et négatifs, chacun vérifié **à la fois par la commande et par le journal
réseau** de la plateforme.

| Flux autorisés | Flux interdits |
|---|---|
| T01 site public · T02 back-office · T03 commande de test avec paiement · T04 administration depuis le bastion · T05 services d'infrastructure · T06 supervision et sauvegarde · T07 synchronisation ERP et export comptable | T08 SSH depuis Internet · T09 WEB vers la base · T10 DB vers Internet · T11 poste développeur vers DB et APP · T12 poste admin direct vers un serveur · T13 APP vers Internet sans proxy · T14 poste utilisateur vers DB |

## 5.8 Recommandations pour le pare-feu périmétrique

La solution **complète** le pare-feu, elle ne le remplace pas. Corrections proposées au RSSI :

| Règle | Recommandation |
|---|---|
| R2 | **Supprimer** (SSH ouvert sur Internet depuis 2021) |
| R3 | Remplacer par des flux précis : WEB → APP TCP 8443 et flux d'infrastructure de la DMZ |
| R4 | Remplacer par les seuls flux nécessaires : APP → PROXY 3128, APP → SMTP 25, supervision et sauvegarde vers la DMZ |
| R5 | Restreindre aux ports des applications internes réellement utilisées ; **interdire 22, 3389 et 5432 depuis les postes** |
| R7 | Limiter la source au bastion ; seuls les postes admin vers le bastion en RDP |
| R8 | **Supprimer** : les serveurs sortent par le proxy |

---

**Suite** → [6. Les modules de la console](06-modules-guardicore.md) ·
[Le laboratoire réel](../lab/README.md)
