# 6. Les modules de la console

> Source : **Livrable V** (30/11/2026) — [PDF](../livrables/Livrable-5-Ezzine-Montassar.pdf)
> Les captures d'écran de chaque module figurent dans le PDF.

Exploration des modules de la console Centra et de leurs fonctionnalités, telle que menée
après la mise en œuvre de la politique du laboratoire.

| Module | Rôle en une phrase |
|---|---|
| [Dashboard](#61-dashboard) | Vue d'ensemble du réseau en un écran |
| [Reveal](#62-reveal--collecter-et-visualiser) | Collecter et visualiser les métadonnées des connexions |
| [Enforce](#63-enforce--définir-et-appliquer-la-politique) | Définir et mettre en œuvre la politique de segmentation |
| [Inventory](#64-inventory--que-protéger-et-comment-le-désigner) | Savoir ce qu'il faut protéger et comment le désigner |
| [Protect](#65-protect--détecter-ce-qui-survient-malgré-la-segmentation) | Détecter ce qui survient malgré la segmentation |

---

## 6.1 Dashboard

Vue d'ensemble du réseau : nombre d'agents, utilisateurs actifs, principales connexions
bloquées, etc.

---

## 6.2 Reveal — collecter et visualiser

Composé de trois écrans, le module collecte et visualise les métadonnées relatives aux
connexions réseau.

| Écran | Objet |
|---|---|
| **Network Log** | Journal des connexions observées, avec leur verdict |
| **Explore** | Exploration interactive de la carte des flux |
| **Saved Maps** | Cartes enregistrées, réutilisables comme point de comparaison |

---

## 6.3 Enforce — définir et appliquer la politique

### Create Policy

Simplifie la création des politiques grâce à des **modèles prédéfinis** couvrant différents
cas d'usage : sécurisation d'applications connues, protection des services d'infrastructure,
objectifs spécifiques de segmentation. L'interface propose par exemple *Create SharePoint
Policies*, *Create Nessus Segmentation Policies*, *Create MongoDB Segmentation Policies*,
*Create DNS Segmentation Policies*, et d'autres pour des problématiques particulières comme
l'isolation des applications Kubernetes ou la prévention de certaines communications
exploitées par les ransomwares.

Le processus : après avoir sélectionné le modèle, l'administrateur identifie les ressources
à protéger ; le moteur de segmentation fondé sur l'IA génère automatiquement des
propositions de règles adaptées ; l'administrateur les examine, les modifie ou ajoute des
règles personnalisées avant publication.

Cette fonctionnalité accélère la mise en œuvre, réduit la configuration manuelle et
facilite l'application du **moindre privilège** en limitant les communications aux seuls
échanges nécessaires.

### Projects

Consulter et gérer les projets de segmentation créés depuis *Create Policy*. Chaque projet
regroupe les ressources ciblées, les règles associées et son état de publication, et peut
être repris pour poursuivre sa configuration.

États possibles : `Generating`, `Draft`, `Published Alert`, `Published Block`.

### Rules

**Composant central** de la gestion des politiques : créer, consulter, modifier et organiser
les règles qui déterminent les communications autorisées, surveillées ou bloquées.

Chaque règle est définie par la **source**, la **destination**, le **port/protocole** et
l'**action**. Plusieurs mécanismes de filtrage permettent de retrouver les règles selon
différents critères.

Un **compteur de correspondances** (*Hit Counter*) suit le nombre de fois où une règle a été
sollicitée par les agents — information précieuse pour analyser l'utilisation effective des
règles et améliorer la politique en continu (une règle à zéro correspondance est soit
inutile, soit mal ciblée).

### Revisions

Suivi de l'historique des modifications : **chaque publication génère une révision**. Permet
de consulter les versions publiées et de **restaurer une version antérieure** (*rollback*)
en cas d'erreur de configuration ou de dysfonctionnement provoqué par une modification
récente.

> C'est le mécanisme qui rend crédible le plan de retour arrière du
> [déploiement progressif](05-etude-de-cas-technova.md#56-déploiement-progressif-et-retour-arrière).

### User Groups

Intègre l'**identité des utilisateurs** dans les politiques. Contrairement aux règles
classiques, fondées sur les machines, les processus ou les labels, cette fonctionnalité
définit des conditions d'accès selon le groupe auquel appartient l'utilisateur à l'origine
d'une communication.

Les groupes d'utilisateurs s'emploient comme critère dans le champ **Source** d'une règle,
en complément de la destination, du port et du protocole. Niveau de granularité
supplémentaire : la politique tient alors compte du **contexte d'identité**.

---

## 6.4 Inventory — que protéger et comment le désigner

Le module répond à une question préalable à toute politique. Il regroupe deux familles
d'écrans :

```mermaid
flowchart LR
    subgraph DC["DATA CENTER"]
        A["Assets"]
        B["Agents"]
        C["Assets Log"]
        D["K8s Clusters"]
    end
    subgraph LB["LABELS"]
        E["Labels"]
        F["Label Groups"]
        G["Labels Log"]
    end
    E -- "étiquette" --> A
```

> **Ordre de travail.** Un **Agent** est installé → un **Asset** apparaît → un **Label** lui
> est attribué → les flux deviennent lisibles sur la carte → la règle de segmentation
> s'écrit **sur le label**, jamais sur l'adresse IP.

La qualité du contenu de ce module détermine directement le nombre de règles à écrire et la
lisibilité de la politique.

### Assets

Un *asset* représente une charge de travail dans le centre de données. La distinction
suivante conditionne ce que l'on peut en faire :

| Type | Caractéristiques |
|---|---|
| **Managed** | Porte un Agent installé, ou est remonté par une orchestration (VMware, AWS, Azure, Kubernetes). Identifié par son **nom**. Seuls ces assets figurent dans l'écran *Assets*. |
| **Unmanaged** | Découvert parce qu'il participe à un flux observé. Affiché par son **adresse IP** sur la carte. Absent de l'écran *Assets*, mais il peut recevoir des **labels dynamiques**. |

**Cycle de vie** — quatre états successifs :

| État | Signification |
|---|---|
| `On` | Rapporté actif par ses sources de données |
| `Off` | Déclaré inactif par une orchestration ou l'API ; son adresse IP ne fait plus partie de la politique. **Le retour à `On` reste possible.** |
| `Deactivated` | Déclaré désactivé, ou n'a plus rapporté pendant une période donnée. Ses adresses IP sortent de la politique, mais il reste visible dans les labels, les règles, les cartes et le journal réseau. **État irréversible.** |
| `Removed` | Suppression définitive. Seul son nom peut subsister dans d'anciens incidents. |

**La fiche d'un asset** est l'outil de diagnostic le plus direct de la plateforme :

- bandeau d'informations (OS, nombre de processeurs, version de l'Agent, adresses IP) ;
- zone **Labels**, pour attribuer et consulter les étiquettes ;
- onglet **Segmentation Policy** : toutes les règles s'appliquant à cet asset — qu'il en
  soit la source, la destination, ou qu'il soit couvert par un label ou un sous-réseau de la
  règle ;
- onglets **Security Summary** et **Related Incidents** : niveau de risque courant et
  incidents associés.

**Rétention.** Depuis la version 52.1, un onglet *Retention* permet de supprimer
automatiquement les assets désactivés au terme d'une période paramétrable — **désactivé par
défaut**, avec une valeur de 180 jours. Si l'asset appartient encore à une politique, la
suppression échoue et un journal système est généré.

### Agents

L'Agent est la sonde logicielle installée sur la charge de travail. Il suit l'ensemble des
connexions du serveur protégé **avec les processus associés**, confronte chaque connexion à
la politique, puis autorise, alerte ou bloque. La métadonnée de connexion et l'action
appliquée remontent ensuite à la plateforme.

**Un Agent n'est pas monolithique** — quatre modules :

| Module | Rôle |
|---|---|
| **Reveal** | Visibilité au niveau processus (L7) : protocoles, ports et processus correspondants (chemin, utilisateur, ligne de commande, empreinte). **Module obligatoire**, non dissociable de l'Agent. |
| **Enforcement** | Applique la politique : blocage sur critères réseau et/ou processus, traitement des requêtes et réponses DNS. |
| **Detection** | Alimente la fonctionnalité *Insight* (requêtes SQL sur l'état des systèmes). |
| **Deception** | Détecte les tentatives de connexion échouées et les redirige vers un serveur de leurres pour investigation. |

**Les trois modes d'application** — le levier qui permet de déployer une politique sans
interruption de service :

| Mode | Visibilité | Alertes | Verdicts | Blocage |
|---|---|---|---|---|
| `Reveal Only` | oui | oui | non | non |
| `Monitoring` | oui | oui | oui | non |
| `Enforcing` | oui | oui | oui | **oui** |

> [!WARNING]
> **Point de vigilance.** Le mode par défaut à l'installation est **`Enforcing`**. Un Agent
> déployé sans profil appliquera donc les règles de blocage dès la publication de la
> politique. Pour les premières vagues de déploiement, il convient de prévoir un profil
> d'installation en `Monitoring`.

**L'écran Agents** est organisé en trois onglets : *Endpoints* (agents installés comme
postes de travail, ou dont le système est Windows 7 à 11 ou macOS), *Workloads* (tous les
autres) et *K8s*. Au-delà de la supervision (état de santé, alertes, version), il permet
d'agir : mise à jour à distance, collecte de diagnostics, changement de configuration, et
modification du mode d'application pour un lot pouvant aller jusqu'à **cent agents**.

**Profils** — deux modèles de gouvernance coexistent : les **profils d'installation** figent
la configuration au moment de l'installation ; les **profils de configuration**, plus
récents, font de la plateforme la source de vérité unique et permettent de modifier les
réglages en temps réel. L'éditeur recommande de basculer vers ce second modèle à partir de
la version 53 LTS.

**Rétention.** 30 jours par défaut pour un Agent manquant, arrêté, désinstallé, ou dont
l'asset a été éteint proprement. Au terme de ce délai, l'Agent disparaît de l'écran
*Agents* — **mais l'asset, lui, reste visible dans l'écran *Assets***.

### Assets Log

Enregistre les changements survenus sur l'inventaire. Chaque entrée ouvre un panneau latéral
détaillant les adresses IP courantes de l'asset et ses labels.

| Filtre | Description |
|---|---|
| `Name` | Nom de l'asset ; le lien ouvre sa fiche |
| `Asset ID` | Identifiant interne |
| `Message type` | `Added`, `Modified`, `Deactivated`, `Removed` |
| `Reported by` | Un Agent installé, l'API Asset, une orchestration, ou l'interface d'administration |
| `Timestamp` | Horodatage |
| Recherche libre | Par identifiant, par nom, ou sur le contenu du message |

L'ensemble est exportable en CSV.

> **L'intérêt opérationnel tient à la colonne `Reported by`** : elle répond à la question
> « qui a déclaré ce changement ? » et permet de distinguer une désactivation décidée par
> une orchestration d'une suppression effectuée depuis l'interface.

### K8s Clusters

Recense l'ensemble des clusters Kubernetes dans lesquels des Agents ont été installés,
toutes distributions confondues.

**Informations affichées** : nom du cluster, adresses IP, version de Kubernetes, plugin CNI
utilisé pour le réseau des pods, **protection du cluster** (part des namespaces en mode
`Enforcing` ou non), orchestration d'origine, modules activés, et règles de politique dans
lesquelles le cluster est référencé.

**Widget *Kubernetes Connections*** : trafic entrant et sortant des clusters sur les
dernières 24 heures, réparti en `Allowed`, `Alerted`, `Blocked` et `Not blocked`. Historique
sur sept jours via l'icône *Trends*, plus un sélecteur de dates.

**Actions disponibles** : changer le mode du cluster (enforcement, reveal, debug), activer
l'option *Cluster IPs in policy* — utile parce que **le trafic sortant d'un cluster est
traduit (NAT)**, de sorte que les entités externes doivent utiliser les adresses des nœuds
et des répartiteurs de charge dans les règles —, collecter des diagnostics, ou retirer le
cluster.

**La colonne `Flags` est l'outil de dépannage principal :**

| Indicateur | Causes possibles |
|---|---|
| `Outdated policy` | Écart entre la dernière version de politique configurée et celle rapportée par l'Agent : erreur de l'agent de politique réseau, problème de connectivité ou de permissions, échec de dérivation pour cause de règles ou d'entités trop nombreuses, limites de l'Agent face aux règles de négation, d'identité ou DNS |
| `Enforcement agent not supported` | Version non prise en charge de l'agent de politique réseau |
| `Orchestration Error` | Initialisation en cours, erreur de connexion, ou absence de données |
| `Admission webhook error` | Incident sur le pod du contrôleur d'admission |
| `Outdated Configuration` | Écart entre la plateforme de gestion et les composants déployés sur site |
| `Enforcement module missing` | Module non installé, à déployer si l'application de la politique est requise |

### Labels

Un label est une **paire clé / valeur définie librement** : `Env:Production`, `App:Billing`,
`Role:DB`. Trois justifications distinctes :

1. **Les labels rendent la carte lisible.** Regrouper les assets qui partagent une même
   valeur réduit le nombre d'éléments affichés et autorise une exploration de haut niveau.
2. **Les labels simplifient l'écriture des règles.** Ils constituent la source et la
   destination **recommandées** d'une règle, à la place des assets. Un clic sur un flux de
   la carte crée une règle qui réutilise automatiquement tout le chemin d'étiquetage.
3. **Les labels facilitent la réponse à incident.** En cas de compromission, ils permettent
   d'isoler l'asset atteint sans dégrader le fonctionnement du reste du centre de données.

**Le schéma hiérarchique recommandé.** De nombreux déploiements adoptent trois clés :
`Environment`, `Application`, `Role`. La carte affiche alors trois groupes imbriqués — le
rôle dans l'application, elle-même dans l'environnement. **Point décisif : cette
représentation imbriquée se traduit automatiquement en règles conjonctives (ET)**, ce qui
réduit fortement le nombre de règles nécessaires à une micro-segmentation efficace.

**Labels explicites et labels dynamiques.** Les premiers sont attachés à un asset géré par
son identifiant, et peuvent être importés par intégration d'orchestration. Les seconds
reposent sur des critères dynamiques et s'appliquent **aussi bien aux assets gérés qu'aux
assets non gérés** — c'est le seul moyen d'étiqueter une entité connue uniquement par son
adresse IP.

**Sources d'alimentation** : import depuis une CMDB via l'API ; tags d'orchestration (AWS,
Azure, Kubernetes, vSphere), voie présentée comme **la plus efficace** ; playbooks de gestion
de configuration (Chef, Puppet, Ansible) ; import en masse par gabarit.

> [!IMPORTANT]
> **Contraintes de nommage.** Les caractères **deux-points, virgule et esperluette** sont
> interdits dans une valeur de label ; la barre oblique et la barre oblique inverse sont
> déconseillées. Par ailleurs, **un même asset peut porter plusieurs labels de même clé et
> de valeurs différentes** : la carte affiche alors ses flux selon le label dont le nom
> vient en premier dans l'ordre alphabétique.

**Assistance et contrôle qualité.** L'**AI Labeling** propose des labels d'application
déduits des processus et du trafic observés ; il est réservé aux déploiements SaaS, ne couvre
que les applications du commerce, et ne porte que sur les assets dotés d'un Agent. L'écran
**Labeling Gaps** recense les assets dont les clés de label sont manquantes — **à traiter
avant la rédaction de la politique, puisqu'un asset non étiqueté échappe aux règles fondées
sur les labels.**

### Label Groups

Un groupe de labels rassemble plusieurs labels sous un nom unique, utilisable comme source
ou destination d'une règle. L'objectif est la **maintenabilité** : une politique écrite sur
un groupe reste valable lorsque sa composition évolue.

Sa particularité est la possibilité d'**exclure** des assets appartenant par ailleurs à
l'un des labels inclus. Exemple de la documentation : un groupe « Non-Development » réunit
`Zone:Production` et `Zone:DMZ` tout en excluant les machines `Role:DevTester` ; une règle
peut alors interdire à la zone de développement de communiquer avec ce groupe.

> **Deux limites à connaître.** Une règle ne peut référencer **qu'un seul groupe de labels**
> en source ou en destination. Dans l'interface Reveal, les groupes servent de filtre mais
> **ne peuvent pas servir de critère de regroupement** de la carte.

### Labels Log

Enregistre les modifications d'étiquetage : date et heure, composant à l'origine de la
modification, asset concerné (nom et adresse IP), nature du changement (ajout, suppression,
renommage) et résultat obtenu. Les liens sont actifs. Filtres sur l'asset, les changements
de labels, les labels résultants, le motif, le type de composant, le composant, l'horodatage,
l'identifiant ou l'adresse IP. Exportable en CSV.

> **C'est l'instrument d'audit du module** : un label modifié déplace l'asset d'un groupe de
> règles à un autre, et peut donc **changer silencieusement la politique** qui lui est
> appliquée.

### Synthèse du module Inventory

| Écran | Objet | Question à laquelle il répond |
|---|---|---|
| **Assets** | Charges de travail protégées | Qu'y a-t-il dans mon périmètre, et dans quel état ? |
| **Agents** | Sondes logicielles | Mon périmètre est-il réellement couvert, et en quel mode ? |
| **Assets Log** | Journal d'inventaire | Qui a déclaré ce changement, et quand ? |
| **K8s Clusters** | Clusters conteneurisés | Mes clusters sont-ils protégés, et la politique y est-elle à jour ? |
| **Labels** | Vocabulaire métier | Comment désigner mes assets dans les règles ? |
| **Label Groups** | Regroupements réutilisables | Comment écrire une règle qui survivra aux évolutions ? |
| **Labels Log** | Journal d'étiquetage | Qui a modifié l'étiquetage, et avec quel effet sur la politique ? |

**Le module Inventory n'applique aucune règle et ne bloque aucun flux.** Il constitue
pourtant le socle de la segmentation : sans inventaire exact, la couverture est illusoire ;
sans étiquetage cohérent, la politique devient une collection de règles par adresse IP,
impossible à maintenir.

---

## 6.5 Protect — détecter ce qui survient malgré la segmentation

La segmentation réduit la surface d'attaque ; ce module détecte ce qui survient malgré elle.
Quatre familles d'écrans, articulées en chaîne : un événement est **détecté**, **qualifié**,
puis **présenté comme incident**.

```mermaid
flowchart LR
    subgraph P["Producteurs d'événements"]
        TP["THREAT PREVENTION<br/>Reputation Policy<br/>Reputation Log"]
        DE["DECEPTION<br/>Deception Policy<br/>Deception Log"]
        DT["DETECTION<br/>Detectors"]
    end
    INC["INVESTIGATION<br/>Incidents<br/><i>point de convergence</i>"]
    TP --> INC
    DE --> INC
    DT --> INC
```

> **Principe de lecture.** *Threat Prevention*, *Deception* et *Detection* sont des
> **producteurs** d'événements ; *Investigation* est leur **consommateur**. Chaque section
> suit le même couple : un **écran de politique**, qui définit ce que le moteur doit faire,
> et un **écran de journal**, qui enregistre ce qu'il a fait.

### Investigation : Incidents

Trois types d'incidents, accessibles par des filtres prédéfinis :

| Type | Déclenchement |
|---|---|
| **Lateral Movement** | Un attaquant a tenté d'accéder à une adresse IP inexistante, à un port inexistant, ou un fichier malveillant a été détecté sur un asset |
| **Policy Violations** | Une connexion viole une ou plusieurs règles de segmentation. **Toute règle dont l'action est `Alert` ou `Block and Alert` déclenche ce type d'incident.** |
| **Bad Reputation** | Un domaine, une empreinte de fichier ou une adresse IP a été identifié comme malveillant par le service de réputation |

**Structure d'une entrée** : `ID` (ouvre la fiche détaillée), `Type`, `Source Assets`,
`Properties` (la règle associée et sa destination), `Tags` (un même incident peut en porter
plusieurs, par exemple *policy violation* et *suspicious process*), `Created`.

**Filtres** : `Severity` (haute, moyenne, basse), `Type`, `Source`, `Destination`,
`Any side`, `Tags`, `Exclude tags`, `Time range`.

**Acquittement.** Chaque fiche propose un bouton *Acknowledge*. Un acquittement en masse est
possible : filtrer la liste par étiquette, source, destination ou toute combinaison,
sélectionner les lignes, puis *More > Acknowledge*. **C'est le principal outil de réduction
du bruit opérationnel.**

**Les incidents de violation de politique** méritent une mention particulière car ils
constituent le **retour d'expérience de la politique elle-même**. Cliquer sur l'identifiant
affiche un graphe de la politique **telle qu'elle était au moment de l'incident**, les flux
en infraction apparaissant en rouge. La fenêtre d'observation, fixée par défaut à 21 jours,
peut être élargie.

> [!CAUTION]
> **Garde-fou à connaître.** Une règle mal ciblée peut noyer la base sous les incidents. Un
> *circuit breaker* limite donc la création de nouveaux incidents au-delà d'un seuil ; les
> avertissements correspondants sont regroupés dans le journal système **par identifiant de
> règle**, ce qui désigne directement la règle responsable. Les incidents abandonnés ne sont
> pas créés : **une absence d'incident n'est donc pas, en soi, une preuve d'absence
> d'événement.**

### Threat Prevention : Reputation Policy

Le service identifie les **indicateurs de compromission (IoC)** à partir de noms de domaine,
d'adresses IP et d'empreintes de fichiers associés à une activité malveillante connue. Il
s'appuie sur le réseau de capteurs d'attaque de l'éditeur, sur des flux de renseignement et
sur les travaux de son équipe de recherche.

**Critères de qualification** :

| Indicateur | Considéré comme malveillant si… |
|---|---|
| Adresse IP | détectée dans une attaque au cours des **48 dernières heures** |
| Nom de domaine | détecté au cours des **deux dernières semaines**, ou **enregistré depuis moins de deux mois** |
| Empreinte de fichier | détectée dans le cadre d'une attaque |

**Sévérité selon le sens du flux** — logique importante :

- la **réputation de fichier** n'est disponible qu'en présence d'Agents (elle exige la
  visibilité L7) et ne génère que des incidents de **sévérité haute** ;
- une connexion **entrante** depuis une IP malveillante produit un incident de **sévérité
  basse** — la cible est simplement exposée à Internet ;
- une connexion **sortante** vers une IP malveillante produit un incident de **sévérité
  moyenne à haute**, car elle suggère une machine **déjà compromise** ;
- la **réputation DNS** ne concerne que les connexions sortantes.

**Configuration.** Le service est actif par défaut. L'écran permet de choisir ce qui est
transmis au serveur de réputation (empreintes, adresses IP, noms de domaine) et de déclarer
un mandataire pour les déploiements sur site — qui doivent également ouvrir l'accès au point
de terminaison du service dans le pare-feu de l'organisation.

**Les indicateurs de confiance** (*Trusted Indicators*) constituent une liste d'autorisation
d'adresses IP, de fichiers et de domaines jugés légitimes, **exclus de l'inspection** : une
connexion correspondante reçoit directement le verdict `Clean`. Deux voies d'alimentation :
saisie manuelle, ou signalement d'une erreur de classification depuis un incident de
réputation — l'indicateur rejoint alors la liste locale et un signalement est transmis à
l'éditeur.

**Classifications complémentaires** : la classification d'adresses IP publiques comme
internes (qui **suspend tout service de réputation** pour ces adresses), et la déclaration de
domaines de confiance (qui les exclut de l'inspection et du widget d'activité DNS inhabituelle).

**Indicateurs propres à l'organisation.** Les clients peuvent injecter leurs propres IoC — de
type fichier et adresse IP — au format JSON via l'API REST ; ils déclenchent alors des
alertes sur l'ensemble du centre de données, avec la même présentation que les incidents
natifs.

### Threat Prevention : Reputation Log

Alimenté à chaque interrogation du service, quel qu'en soit l'objet. Chaque entrée porte
l'un des trois verdicts : `Malicious`, `Clean` ou `Unknown`.

> Ce journal répond à une question que l'écran *Incidents* ne traite pas : non pas « qu'a-t-on
> détecté ? », mais **« qu'a-t-on effectivement soumis à l'analyse, et avec quelle
> réponse ? »**. Il permet notamment de vérifier que les types d'indicateurs attendus sont
> bien transmis.

### Deception : Deception Policy

**Principe.** Les serveurs de leurres reçoivent des connexions suspectes provenant de
l'ensemble du centre de données et génèrent un environnement trompeur destiné à retenir
l'attaquant. Chaque machine virtuelle d'interaction est appelée *service provider* ; le
serveur en gère une ferme, en versions Windows et Linux.

L'algorithme d'attribution poursuit deux objectifs successifs : d'abord la **cohérence** —
une machine présentée comme un serveur web Linux nommé « server1 » conservera cette
apparence au fil du temps ; ensuite la **neutralité de la distribution** des systèmes, afin
qu'un attaquant qui balaie le réseau rencontre une variété crédible de machines fictives.

**Smart Deception.** Par défaut, seules les tentatives de connexion **nouvelles** sont
envoyées en investigation, les tentatives répétées en étant exclues : tout nouveau triplet
TCP (IP source, IP destination, port destination) ou couple ARP (IP source, IP destination)
est investigué **une fois**, puis ignoré pendant la durée de redirection.

*Pourquoi ce filtrage* : une part importante du trafic d'apparence malveillante provient en
réalité d'attaques répétitives ou d'erreurs de configuration inoffensives — connexions
multiples depuis une même adresse, machine mal configurée, tentatives vers un hôte qui ne
répond pas. Le filtrage par heuristique évite d'inonder le serveur de leurres et concentre
l'analyse sur les connexions réellement nouvelles.

**Les trois types de règles** permettent d'outrepasser ce comportement automatique :

| Onglet | Effet sur les connexions correspondantes |
|---|---|
| `Ignore` | Ni journalisées, ni redirigées. Le système les ignore totalement. |
| `Bypass` | Journalisées, mais **non** redirigées vers le serveur de leurres. |
| `Inspect` | **Toujours** redirigées pour inspection. Ces règles ne s'appliquent que si l'Aggregator est en mode `Redirect`. |

**Composition d'une règle** : `Enabled`, `ID`, `Source` et `Destination` (nom de VM, adresse
IP, sous-réseau, `ANY`, la destination acceptant en outre un FQDN), `Destination Ports`
(facultatif), `Title`, `Update Time`.

**Détection du mouvement latéral.** Les incidents de mouvement latéral sont des incidents de
leurre de sévérité moyenne ou haute, porteurs d'une étiquette `Internal` qui signale une
origine interne au réseau. Deux scénarios : une **redirection ARP**, lorsqu'un attaquant
tente d'atteindre une adresse IP inexistante, et une **redirection TCP**, lorsqu'il vise une
machine existante sur un port inexistant. Le rapport d'incident restitue alors le déroulé des
actions de l'attaquant **en langage naturel**, groupé par étiquettes, accompagné de captures
d'écran, des identifiants utilisés et des processus créés.

### Deception : Deception Log

Enregistre chaque décision de redirection.

| Filtre | Description |
|---|---|
| `Source` / `Destination` | Adresse IP (v4 ou v6), asset, application, conteneur, identité utilisateur. Filtrables par groupes de labels, labels, assets, applications, sous-réseaux, nom d'utilisateur et adresse Internet |
| `Port` | TCP ou UDP. Accepte une plage (`47–55`) ou un mélange de ports isolés et de plages (`1–100, 133, 145`) |
| `Description` | La décision prise — rediriger ou non — **et la raison de cette décision** |
| `Time` | Horodatage |
| `Origin` | Identifiant du serveur de leurres concerné |
| `Policy` | La politique d'inspection à l'origine de la décision |
| `Related incidents` | Les incidents engendrés par l'événement |

Les jeux de filtres peuvent être enregistrés, et le journal exporté en CSV.

> **La colonne `Description` fait l'intérêt de ce journal** : elle explicite le raisonnement
> de la plateforme, ce qui permet de comprendre **pourquoi une connexion suspecte n'a pas été
> redirigée** — règle `Bypass`, filtrage par Smart Deception, ou Aggregator hors mode
> `Redirect`.

### Detection : Detectors

Les détecteurs réalisent l'**analyse sémantique** des actions de l'attaquant une fois celui-ci
redirigé vers une machine leurre. Chacun applique une logique spécialisée et se configure
intégralement, y compris le niveau de sévérité qu'il attribue aux incidents qu'il produit.
La documentation précise que **les réglages par défaut offrent déjà une analyse approfondie**
et ne nécessitent pas d'intervention.

**Fonctionnement.** La plupart des détecteurs produisent des **étiquettes** au terme de leur
analyse : le détecteur *Call from Stack* génère l'étiquette `Stack Overflow`, tandis que
*Linux Service Operation* en produit plusieurs — `Kill Process`, `Malicious Command`,
`Networking Operation`. Les algorithmes de détection peuvent être activés ou désactivés
individuellement au sein de chaque détecteur.

**Articulation avec les incidents.** Ces étiquettes ne sont pas décoratives : ce sont elles
qui alimentent la colonne `Tags` de l'écran *Incidents*, qui servent de critère de filtrage
et d'acquittement en masse, et qui structurent la restitution en langage naturel des
rapports d'incident.

**Configuration de la sévérité.** Les événements détectés reçoivent une sévérité par défaut,
ajustable depuis l'interface. Le paramétrage est organisé par catégorie d'analyse —
téléchargements de fichiers, exécution de processus, etc. — et indique pour chaque type
d'événement s'il est activable, si sa sévérité est modifiable, et quelle valeur s'applique
par défaut.

> [!NOTE]
> **Dépendance à connaître.** Les détecteurs n'observent **que ce qui se passe sur le
> leurre**. Sans module *Deception* actif sur les Agents, ou sans Collector configuré pour la
> redirection, aucune action d'attaquant ne leur parvient : l'écran reste alors silencieux,
> **non pas faute de menaces, mais faute de matière à analyser**.

### Synthèse du module Protect

| Écran | Nature | Question à laquelle il répond |
|---|---|---|
| **Incidents** | Convergence | Que s'est-il passé, avec quelle gravité, et qu'ai-je déjà traité ? |
| **Reputation Policy** | Politique | Quels indicateurs soumettre à l'analyse, et lesquels considérer comme légitimes ? |
| **Reputation Log** | Journal | Qu'a-t-on interrogé, et avec quel verdict ? |
| **Deception Policy** | Politique | Quelles connexions suspectes envoyer vers les leurres, lesquelles ignorer ? |
| **Deception Log** | Journal | Pourquoi cette connexion a-t-elle été redirigée, ou ne l'a-t-elle pas été ? |
| **Detectors** | Moteur d'analyse | Comment qualifier les actions observées sur le leurre ? |

La cohérence du module tient à une division du travail nette : **les politiques décident de
ce qui est observé, les moteurs produisent des verdicts, les journaux conservent la trace du
raisonnement, et l'écran *Incidents* présente le résultat.** Un dysfonctionnement se
diagnostique donc en remontant cette chaîne à l'envers — de l'incident absent vers le
journal, puis du journal vers la politique.

---

**Suite** → [7. Méthodologie de déploiement](07-methodologie-deploiement.md)
