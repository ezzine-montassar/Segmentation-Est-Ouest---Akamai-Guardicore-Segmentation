# Segmentation des applications pour le contrôle des flux Est-Ouest

> Mise en œuvre de la micro-segmentation avec **Akamai Guardicore Segmentation** :
> de l'état de l'art à une politique de segmentation appliquée sur un laboratoire réel.

![Statut](https://img.shields.io/badge/statut-livrable%205%2F5-success)
![Domaine](https://img.shields.io/badge/domaine-Zero%20Trust%20%7C%20micro--segmentation-blue)
![Solution](https://img.shields.io/badge/solution-Akamai%20Guardicore%20Segmentation-orange)
![Langue](https://img.shields.io/badge/langue-fran%C3%A7ais-lightgrey)
![Licence](https://img.shields.io/badge/licence-CC%20BY--NC--SA%204.0%20%2F%20MIT-informational)

---

## Contexte

Projet de recherche et d'ingénierie mené dans le cadre d'une collaboration entre
l'**École Supérieure des Communications de Tunis (SUP'COM)**, Université de Carthage,
et l'entreprise **6NLG**.

| | |
|---|---|
| **Auteur** | EZZINE Montassar |
| **Encadrants** | CARBONNIER Nicolas (6NLG) · REKHIS Slim (SUP'COM) |
| **Établissement** | SUP'COM — Université de Carthage |
| **Partenaire industriel** | 6NLG |
| **Période** | septembre → novembre 2026 |
| **Solution étudiée** | Akamai Guardicore Segmentation (console Centra) |

### Problème traité

Le modèle périmétrique traditionnel traite le réseau interne comme une zone de confiance
implicite : un seul équipement compromis suffit à rebondir vers l'ensemble du système
d'information. Les pare-feu de bordure voient le trafic **Nord-Sud** (interne ↔ Internet),
mais restent aveugles au trafic **Est-Ouest** (serveur ↔ serveur, application ↔ application)
— précisément le terrain du mouvement latéral, des ransomwares et de l'exfiltration.

Ce projet répond à la question : **comment n'autoriser, entre charges de travail internes,
que les communications strictement nécessaires au fonctionnement applicatif, et refuser
tout le reste — sans interrompre la production ?**

### Approche

Le fil conducteur est le **principe du moindre privilège appliqué aux flux Est-Ouest**,
mis en œuvre par un pare-feu distribué à base d'agents, avec une politique exprimée
par **étiquettes (labels)** et non par adresses IP, et un déploiement en trois temps :
**observation → alerte → blocage**.

---

## Sommaire du dépôt

```
.
├── docs/            Documentation thématique issue des 5 livrables
├── livrables/       Les 5 livrables originaux (PDF)
├── lab/             Laboratoire PortailRH : matrice de flux, labels, politique, tests
│   └── scripts/     Scripts PowerShell / Bash / SQL / ASP du laboratoire
├── diagrammes/      Schémas d'architecture et de flux (Mermaid)
└── tools/           Outils annexes (anonymisation avant publication)
```

### Documentation

| Document | Contenu | Source |
|---|---|---|
| [docs/01-fondamentaux-segmentation.md](docs/01-fondamentaux-segmentation.md) | Flux Nord-Sud / Est-Ouest, risques couverts, niveaux macro / micro / nano / applicatif, évolution des pare-feu (NGFW → vFW → distribué) | Livrable I |
| [docs/02-presentation-guardicore.md](docs/02-presentation-guardicore.md) | Positionnement de la solution, ses six points forts, son cycle de fonctionnement en quatre étapes | Livrable II |
| [docs/03-architecture-composants.md](docs/03-architecture-composants.md) | Agent, Centra, agrégateur, collecteur, serveur de leurres ; modules fonctionnels ; intégrations ; zones non documentées publiquement | Livrable II |
| [docs/04-comparatif-microsegmentation.md](docs/04-comparatif-microsegmentation.md) | Comparatif avec Illumio, Cisco Secure Workload, VMware vDefend, ColorTokens Xshield, Zero Networks ; avantages, limites, inconvénients | Livrable II |
| [docs/05-etude-de-cas-technova.md](docs/05-etude-de-cas-technova.md) | Étude de cas complète : analyse de l'existant, détection d'un incident dans les flux observés, matrice cible, étiquetage, 30 règles, déploiement, tests | Livrable III |
| [docs/06-modules-guardicore.md](docs/06-modules-guardicore.md) | Exploration des modules de la console : Dashboard, Reveal, Enforce, Inventory, Protect | Livrable V |
| [docs/07-methodologie-deploiement.md](docs/07-methodologie-deploiement.md) | Méthode de déploiement réutilisable et pièges rencontrés | Synthèse |
| [docs/glossaire.md](docs/glossaire.md) | Glossaire des termes employés | Transversal |
| [docs/bibliographie.md](docs/bibliographie.md) | Sources (NIST, ANSSI, CISA, éditeurs) | Livrables I–II |

### Laboratoire

| Document | Contenu |
|---|---|
| [lab/README.md](lab/README.md) | Vue d'ensemble, inventaire, prérequis, ordre d'exécution |
| [lab/architecture.md](lab/architecture.md) | Architecture du réseau de test et rôle de chaque composant |
| [lab/matrice-flux.md](lab/matrice-flux.md) · [.csv](lab/matrice-flux.csv) | Matrice des flux légitimes (F01–F10) et interdits (X01–X03) |
| [lab/schema-labels.md](lab/schema-labels.md) | Schéma d'étiquetage (`Env`, `App`, `Role`, `Owner`), labels explicites et dynamiques |
| [lab/politique-segmentation.md](lab/politique-segmentation.md) · [.csv](lab/regles-segmentation.csv) | Les 15 règles R01–R15, leur type, leur justification et leur ordre de priorité |
| [lab/plan-tests.md](lab/plan-tests.md) | Scénarios de validation : flux autorisés, flux bloqués, alertes attendues |
| [lab/scripts/](lab/scripts/) | Déploiement de l'application et génération automatisée des flux |

---

## Le laboratoire en bref

Six machines sur **un seul LAN commuté** (`192.0.2.0/24`). La séparation n'est donc
pas faite par le réseau mais par les agents Guardicore : c'est exactement le principe de
la micro-segmentation Est-Ouest.

```
                 ┌──────────────────────┐
                 │  Centra (management) │  console web, politique, inventaire
                 └──────────┬───────────┘
                            │ TCP 443
                 ┌──────────┴───────────┐
                 │     Agrégateur       │  collecte des agents, distribution de la politique
                 └──────────┬───────────┘
          ┌─────────────────┼──────────────────┐
          │ TCP 443         │                  │
   ┌──────┴──────┐   ┌──────┴──────┐    ┌──────┴──────────────┐
   │ cl-rh01│   │srv-rh01│    │ périmètre du binôme │
   │   (client)  │──▶│  (serveur)  │    │  (boîtes noires)    │
   └─────────────┘   └─────────────┘    └─────────────────────┘
      Role:Client       Role:Serveur       isolé par R12 / R15
         └──────── App:PortailRH ────────┘
```

**Application de test « PortailRH »** : site IIS en ASP classique, base `RH_DB` sur
SQL Server 2022 Express interrogée **en local uniquement**, et partage SMB `DocumentsRH`.
Elle produit volontairement quatre familles de flux : web, base de données, transfert de
fichiers et administration à distance.

**Résultat obtenu** : les deux services métier ne sont joignables que depuis le poste
client du périmètre, la base de données n'est joignable depuis aucune machine du réseau,
le RDP est ouvert à toute source *sauf* aux machines du binôme, et tout autre flux entrant
est bloqué par une barrière de protection (*ring-fence*) — sans interrompre ni l'application,
ni les services réseau (DNS, DHCP, NTP, Active Directory, Windows Update), ni la remontée
des agents vers la plateforme.

---

## Ce que montre le projet, livrable par livrable

| # | Date | Apport principal |
|---|---|---|
| **I** | 28/09/2026 | État de l'art : les quatre niveaux de granularité (macro, micro, nano, applicatif) ne s'opposent pas, ils s'empilent ; l'évolution des pare-feu déplace le point d'application des politiques vers la charge de travail. |
| **II** | 12/10/2026 | Étude de la solution : fonctionnement en cycle continu (découvrir → comprendre → appliquer → assurer), architecture logicielle complète, et comparatif argumenté avec cinq concurrents — aucune solution ne domine sur tous les critères, le choix dépend de l'existant. |
| **III** | 02/11/2026 | Conception sur cas d'étude : la lecture croisée des flux observés révèle un incident probable (SSH exposé, identifiants en DMZ, balayage interne, exfiltration nocturne) **avant** toute écriture de règle. Le confinement passe donc avant le cloisonnement. |
| **IV** | 19/11/2026 | Mise en place réelle : construction de l'application, déploiement des agents, étiquetage, génération automatisée de flux légitimes, puis politique de 12 règles en trois phases. |
| **V** | 30/11/2026 | Application et exploration : publication des règles d'autorisation, d'alerte puis de blocage, traitement des faux positifs (Windows Delivery Optimization), isolation bidirectionnelle, et revue détaillée des modules de la console. |

### Trois enseignements transférables

1. **La politique ne vaut que ce que vaut l'étiquetage.** Un actif non étiqueté échappe aux
   règles fondées sur les labels : l'écran *Labeling Gaps* se traite **avant** la rédaction
   de la politique, pas après.
2. **L'ordre de priorité des règles est une décision de conception.** Rendre une règle
   d'autorisation volontairement *non* prioritaire (`Allow` simple plutôt que `Override Allow`)
   permet d'exprimer « autorisé pour tous, sauf depuis ces machines » sans écrire d'exception.
3. **Le mode par défaut d'un agent à l'installation est `Enforcing`.** Pour les premières
   vagues de déploiement, un profil d'installation en `Monitoring` évite de bloquer dès la
   première publication de la politique.

---

## Reproduire le laboratoire

> [!WARNING]
> Ces scripts créent des comptes locaux, ouvrent des ports et modifient le pare-feu
> Windows. Ils sont destinés à un **environnement de test isolé** et ne doivent pas être
> exécutés sur un poste ou un serveur de production.

**Prérequis** : un serveur Windows Server, un client Windows 10/11, un serveur de
management Centra et un agrégateur Guardicore joignables, des droits d'administrateur
local sur les deux machines, et une horloge synchronisée.

```powershell
# 1. Sur le serveur (srv-rh01) — déploiement de l'application PortailRH
cd lab\scripts\serveur
.\01-installer-iis.ps1
.\02-configurer-sqlserver.ps1          # renseigner les mots de passe à l'invite
sqlcmd -S localhost\SQLEXPRESS -E -i .\03-creer-base-rh.sql
Copy-Item .\04-default.asp C:\inetpub\wwwroot\rh\default.asp
.\05-creer-partage.ps1
.\06-ouvrir-pare-feu.ps1

# 2. Sur le client (cl-rh01) — générateur de flux légitimes
cd lab\scripts\client
powershell -ExecutionPolicy Bypass -File .\installer_generateur.ps1
Get-Content C:\Lab\trafic.log -Tail 20 -Wait
```

```bash
# 3. Depuis l'hôte d'administration Linux — flux RDP (F03)
chmod +x lab/scripts/parrot/generer_flux_rdp_parrot.sh
./lab/scripts/parrot/generer_flux_rdp_parrot.sh --boucle
```

Les agents s'installent ensuite depuis la console Centra, qui génère la commande
d'installation avec l'adresse de l'agrégateur et le mot de passe d'installation déjà
renseignés — voir [lab/README.md](lab/README.md#installation-des-agents).

L'ordre de travail à respecter est toujours le même :
**un agent est installé → un asset apparaît → un label lui est attribué → les flux
deviennent lisibles sur la carte → la règle s'écrit sur le label, jamais sur l'adresse IP.**

---

## Avant de rendre ce dépôt public

> [!IMPORTANT]
> Ce dépôt documente un environnement de test réel : plan d'adressage, noms d'hôtes,
> nom de domaine Active Directory et comptes de service y figurent. Aucun mot de passe
> n'est versionné (les scripts les demandent à l'exécution et les stockent chiffrés
> localement), mais **l'ensemble reste de l'information d'infrastructure**.

Recommandations :

1. **Dépôt privé par défaut**, le temps de la validation par l'encadrement 6NLG et SUP'COM.
2. Avant un passage en public, exécuter l'outil d'anonymisation fourni :
   ```bash
   ./tools/anonymiser.sh --verifier    # liste ce qui serait remplacé
   ./tools/anonymiser.sh --appliquer   # remplace adresses, noms d'hôtes et domaine
   ```
3. Vérifier que les **captures d'écran des livrables PDF** ne laissent pas apparaître de
   jeton d'installation d'agent, d'empreinte de chaîne de certification ou d'identifiant
   de session de la console.
4. Confirmer auprès de 6NLG que la citation des documents éditeur et la description de
   l'environnement de test sont autorisées.

---

## Licence et citation

- **Documentation, rapports et livrables** : [CC BY-NC-SA 4.0](LICENSE)
- **Code et scripts** (`lab/scripts/`, `tools/`) : [MIT](LICENSE)
- Pour citer ce travail, voir [CITATION.cff](CITATION.cff).

Les marques citées (Akamai, Guardicore, Centra, Illumio, Cisco, VMware, ColorTokens,
Zero Networks, Microsoft, ServiceNow) appartiennent à leurs propriétaires respectifs.
Ce dépôt n'est ni affilié ni approuvé par ces éditeurs.
