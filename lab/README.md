# Laboratoire PortailRH — mise en œuvre réelle

> Sources : **Livrable IV** (19/11/2026) et **Livrable V** (30/11/2026)

Mise en œuvre complète d'une politique de micro-segmentation sur un environnement de test,
de la construction de l'application jusqu'au blocage effectif des flux indésirables.

| | |
|---|---|
| **Périmètre protégé** | `App:PortailRH` — un poste client et un serveur |
| **Solution** | Akamai Guardicore Segmentation (agents + agrégateur + console Centra) |
| **Règles écrites** | 15 (`R01` → `R15`) |
| **Flux de la matrice** | 10 autorisés (`F01`–`F10`), 3 familles interdites (`X01`–`X03`) |
| **Phases de déploiement** | autorisation → alerte → blocage |

## Documents

| Document | Contenu |
|---|---|
| [architecture.md](architecture.md) | Topologie, inventaire des machines, rôle de chaque composant |
| [matrice-flux.md](matrice-flux.md) · [matrice-flux.csv](matrice-flux.csv) | Flux légitimes et interdits, avec processus source et destination |
| [schema-labels.md](schema-labels.md) | Schéma d'étiquetage, labels explicites et dynamiques, logique ET/OU |
| [politique-segmentation.md](politique-segmentation.md) · [regles-segmentation.csv](regles-segmentation.csv) | Les 15 règles, leur type, leur justification, l'ordre de priorité |
| [plan-tests.md](plan-tests.md) | Scénarios de validation et résultats observés |
| [scripts/](scripts/) | Déploiement de l'application et génération automatisée des flux |

## Le point clé de ce laboratoire

Les six machines sont sur **un seul LAN commuté** (`192.0.2.0/24`, un seul commutateur).
La séparation entre les deux périmètres applicatifs **n'est donc pas faite par le réseau**,
mais par les agents Guardicore installés sur les charges de travail.

C'est précisément le principe de la micro-segmentation Est-Ouest : obtenir un cloisonnement
effectif **sans modifier le plan d'adressage, les VLAN ni le câblage**.

## Ordre de travail

```mermaid
flowchart TD
    A["1. Construire l'application<br/>PortailRH (IIS + SQL + SMB)"] --> B["2. Vérifier la joignabilité<br/>de l'agrégateur"]
    B --> C["3. Installer les agents<br/>⚠ profil Monitoring"]
    C --> D["4. Étiqueter les assets<br/>Env · App · Role · Owner"]
    D --> E["5. Générer les flux légitimes<br/>(scripts planifiés)"]
    E --> F["6. Observer la carte Reveal<br/>et confronter à la matrice"]
    F --> G["7. Phase 1 : publier<br/>les Allow R01–R09"]
    G --> H["8. Phase 2 : publier<br/>l'Alert R10 et analyser"]
    H --> I["9. Phase 3 : publier<br/>les Block R11, R12, R15"]
    H -. "faux positifs<br/>→ R13, R14" .-> F
```

> **La règle s'écrit sur le label, jamais sur l'adresse IP.** Un agent est installé, un asset
> apparaît, un label lui est attribué, les flux deviennent lisibles sur la carte, et la règle
> peut alors être écrite.

## Prérequis

### Sur chaque machine à protéger

- Droits d'**administrateur local**.
- **Joignabilité de l'agrégateur** sur le port prévu, vérifiée avant installation :
  ```powershell
  Test-NetConnection 192.0.2.131 -Port 443
  ```
- **Horloge système synchronisée.**

### Pour le téléchargement de l'installeur

TLS 1.2 doit être imposé dans la session PowerShell :

```powershell
[Net.ServicePointManager]::SecurityProtocol = "Tls12"
```

Windows PowerShell 5.1 peut en effet proposer par défaut des protocoles plus anciens,
refusés par l'agrégateur. TLS 1.2 offre le meilleur compromis entre sécurité et
compatibilité ; TLS 1.3 peut être ajouté si le client et l'agrégateur le prennent en charge.

## Installation des agents

L'**agrégateur joue le rôle de point de distribution des installeurs**. L'installation se
déroule en deux temps sur chaque machine :

1. La machine **télécharge l'installeur** depuis l'agrégateur, en HTTPS :
   ```
   https://192.0.2.131/windows_installer.exe?profile=default
   ```
2. Elle **exécute cet installeur** en lui fournissant l'adresse de l'agrégateur et un mot de
   passe d'installation :
   ```bat
   windows_installer.exe /a 192.0.2.131 /p "<mot_de_passe_installation>" ^
     /ca-chain-checksum "<empreinte>" /installation-profile default /workstation
   ```
   Il est aussi possible d'exécuter l'installeur et de suivre l'assistant graphique, en
   renseignant l'adresse de l'agrégateur et le mot de passe (ou jeton) d'installation.

> [!IMPORTANT]
> **La commande d'installation ne s'écrit pas à la main.** Centra la génère depuis son écran
> d'installation des agents, avec l'adresse de l'agrégateur et le mot de passe déjà
> renseignés — ce qui garantit sa compatibilité avec la version de la plateforme déployée.
>
> Le mot de passe d'installation se définit dans Centra :
> *Administration → System → Configuration → Agents installation*. Il garantit que **seuls
> les agents autorisés peuvent s'enregistrer**.

Avant l'installation, il faut identifier la **distribution du système d'exploitation** pour
choisir le bon installeur, ainsi que le **type de machine** (*Workload* ou *Endpoint*) et
l'**agrégateur** auquel l'agent sera associé.

### Validation à deux niveaux

| Où | Ce qu'on vérifie |
|---|---|
| **Sur la machine** | Les services de l'agent sont actifs, et une connexion établie vers l'agrégateur est visible |
| **Dans Centra** | Le workload apparaît dans l'inventaire avec son nom, son adresse IP et le statut `Online` |

Une fois l'agent opérationnel, les labels sont attribués et le module **Reveal** commence à
cartographier les flux — base de la définition de la politique.

## Rôle des composants

| Composant | Rôle |
|---|---|
| **Agent** (sur `srv-rh01`, `cl-rh01`) | Observe les connexions et les processus (module *Reveal*) et applique les règles de sécurité (module *Enforcement*) |
| **Agrégateur** (`192.0.2.131`) | Point de collecte : reçoit les données des agents, leur distribue la politique et héberge les installeurs |
| **Centra** (`192.0.2.130`) | Console web : inventaire, labels, module *Reveal*, règles de sécurité et journaux |

## Coordination entre équipes

Le laboratoire est partagé : un second binôme mène le même travail sur son propre périmètre.
Chaque publication crée une **révision de la politique dans Centra, commune à l'ensemble des
agents**. Deux conséquences pratiques :

1. Les **règles communes** — celles qui concernent l'infrastructure Guardicore — sont
   coordonnées entre les deux périmètres.
2. Les **publications** sont coordonnées et accompagnées d'un commentaire identifiant leur
   auteur et la phase concernée, chacun restant responsable des règles de son propre
   périmètre.

Les machines de l'autre binôme (`192.0.2.120` et `192.0.2.122`) sont traitées comme
des **boîtes noires** : seuls leur nom et leur adresse IP figurent dans la documentation,
et aucune relation métier n'existe entre les deux périmètres.

---

**Voir aussi** → [Méthodologie et pièges rencontrés](../docs/07-methodologie-deploiement.md)
