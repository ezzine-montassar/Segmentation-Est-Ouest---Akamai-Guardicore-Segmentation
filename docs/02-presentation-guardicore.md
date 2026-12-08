# 2. Présentation d'Akamai Guardicore Segmentation

> Source : **Livrable II** (12/10/2026) — [PDF](../livrables/Livrable-2-Ezzine-Montassar.pdf)

Anciennement connue sous le nom de **Guardicore**, la solution est, selon l'évaluation
Forrester de 2026, l'une des plus adoptées dans le contexte de l'architecture Zero Trust,
de la micro-segmentation et de la nano-segmentation.

Il s'agit d'une **plateforme de micro-segmentation** qui combine plusieurs outils de
surveillance et de contrôle des flux Est-Ouest. Elle unifie la segmentation avec une
détection tenant compte de l'exposition, une réponse automatisée et une validation
continue. En comprenant en continu les communications des applications et en hiérarchisant
les risques, elle vise à réduire la surface d'attaque, contenir les mouvements latéraux et
confirmer que les protections Zero Trust restent efficaces à mesure que les systèmes
évoluent.

## 2.1 Pourquoi les approches traditionnelles échouent

Le constat posé par l'éditeur, et qui structure l'ensemble de la démarche, est le suivant :

- Beaucoup de solutions se limitent aux **flux réseau**. Elles montrent qui a communiqué
  avec qui, mais pas ce que représente cette communication, si elle est nécessaire au
  fonctionnement de l'application, ni ce qu'il se passe si elle est détournée.
- Les **instantanés statiques de découverte** deviennent rapidement obsolètes.
- La **rédaction manuelle de règles** ne peut pas suivre l'expansion des environnements
  hybrides.
- La **détection seule ne réduit pas le risque** : la plupart des outils génèrent des
  alertes sans contexte de joignabilité ni de rayon d'impact, obligeant les analystes à
  corréler manuellement des données issues d'outils dédiés au réseau, aux charges de
  travail, à l'identité et aux applications.

Le résultat est résumé en une formule : *de la visibilité sans intelligence, de
l'intelligence sans action, et de l'action sans garantie.*

## 2.2 Les six points forts annoncés

### Contenir plus rapidement
Limiter les mouvements latéraux et réduire l'impact des ransomwares en appliquant des
communications en moindre privilège, ce qui réduit les voies d'attaque et le rayon d'impact
sans attendre des mois de cartographie manuelle.

> **Lecture du projet.** Dans une infrastructure traditionnelle, la cartographie manuelle
> des flux est extrêmement chronophage, et une menace se propageant par SMB s'étend
> rapidement d'une machine à l'autre. Isoler automatiquement les composants critiques et
> restreindre les communications au strict nécessaire bloque la propagation latérale d'un
> poste compromis vers les serveurs de base de données, sans interrompre les services non
> touchés.

### Appliquer avec preuves
Passer de la visibilité à la protection grâce aux signaux de maturité, à une justification
claire des règles et à des flux de travail d'application par étapes validant la sécurité
avant qu'un changement n'atteigne la production.

> **Lecture du projet.** Le blocage direct d'un flux comporte toujours un risque
> d'interrompre une application métier. Avant d'appliquer une règle stricte sur un serveur
> de production, l'activation en mode simulation permet de vérifier si des flux légitimes
> seraient impactés, et fournit un rapport de justification avant l'application définitive.

### Éliminer les suppositions
Utiliser le contexte **au niveau des processus** pour comprendre ce qui s'exécute réellement
et comment cela se comporte, en remplaçant les connaissances tacites par des informations
fiables.

> **Lecture du projet.** Les documentations d'architecture sont fréquemment obsolètes. Au
> lieu de raisonner sur des adresses IP et des ports, la solution inspecte le processus
> exact à l'origine du flux — `mysqld.exe`, `nginx`, `java` — ce qui permet d'identifier
> avec certitude quel binaire communique.

### Prioriser selon le risque
Évaluer l'exposition dans des termes métier — **joignabilité** et **rayon d'impact** — et
suivre la réduction mesurable de la surface d'attaque dans le temps.

> **Lecture du projet.** À la découverte d'une vulnérabilité majeure, un serveur vulnérable
> mais isolé et inaccessible depuis l'extérieur voit sa priorité de traitement abaissée par
> rapport à un serveur web exposé à Internet et relié aux bases clients.

### Une découverte continue qui n'arrête jamais d'apprendre
Maintenir, grâce à l'IA, un inventaire et un modèle de communication couvrant data centers,
cloud, Kubernetes, OT/IoMT et charges de travail liées à l'IA, mis à jour automatiquement
lorsque des actifs apparaissent, changent ou disparaissent.

> **Lecture du projet.** Lors d'un pic de charge, un cluster Kubernetes crée des pods puis
> les supprime quelques minutes plus tard. Ces instances éphémères, aux adresses IP
> changeantes, entrent et sortent de l'inventaire sans mise à jour manuelle : les décisions
> de segmentation reposent donc toujours sur l'état réel de l'environnement, et non sur
> « un instantané d'hier ».

### Une assurance tenant compte de l'exposition
Détecter les comportements suspects dans leur contexte d'exposition et de joignabilité,
accélérer les investigations par une analyse pilotée par l'IA, et mesurer en continu si les
contrôles limitent réellement le rayon d'impact. Les lacunes et expositions involontaires
sont renvoyées dans les règles, créant une boucle de rétroaction continue.

> **Lecture du projet.** Un serveur de sauvegarde se met à ouvrir des sessions RDP vers
> d'autres serveurs. L'alerte arrive avec son contexte : ce serveur peut joindre la plupart
> des serveurs de production, son rayon d'impact potentiel est donc élevé. La validation
> continue révèle ensuite que ces sessions n'étaient possibles qu'à cause d'une règle
> temporaire ouverte lors d'une maintenance et jamais retirée — exposition involontaire
> corrigée dans les règles.

## 2.3 Fonctionnement : un cycle continu en quatre étapes

Le fonctionnement repose sur quatre étapes qui forment un cycle. Pour les illustrer, on
suit ci-dessous une même application fictive : une application de facturation à trois
niveaux, dont les serveurs web sont dans le cloud et dont les serveurs applicatifs Java
(Tomcat) et la base PostgreSQL se trouvent dans le data center.

```mermaid
flowchart LR
    A["1. Découvrir<br/>en continu"] --> B["2. Comprendre<br/>automatiquement"]
    B --> C["3. Appliquer<br/>en toute sécurité"]
    C --> D["4. Assurer<br/>avec confiance"]
    D -. "boucle de rétroaction :<br/>lacunes et expositions<br/>renvoyées dans les règles" .-> A
```

### Étape 1 — Découvrir en continu

**Mécanisme.** Des capteurs légers — les agents installés sur serveurs, VM et conteneurs —
sont complétés par les sources de télémétrie existantes là où un agent ne peut pas être
installé : collecteurs exploitant NetFlow, sFlow ou IPFIX des commutateurs et routeurs
pour l'IoT, l'OT et les imprimantes réseau ; journaux de flux VPC d'AWS, Azure et Google
Cloud pour le cloud. L'éditeur recommande toutefois les **agents** pour la visibilité et le
contrôle les plus complets, l'approche sans agent couvrant les services PaaS, l'IoT et l'OT.
Les données remontent vers la console via des **agrégateurs**, qui répartissent la charge à
grande échelle.

**Résultat.** Une carte unique et vivante où chaque actif, chaque flux et chaque dépendance
est visible, avec une granularité **au niveau des processus**.

**Exemple.** Après deux semaines d'observation, la carte montre les flux attendus
(web → applicatif sur 8443, applicatif → base sur 5432, applicatif → imprimantes sur 9100)
et révèle un flux que personne n'avait documenté : un poste de développeur connecté
directement à la base de production.

### Étape 2 — Comprendre automatiquement

**Mécanisme.** Une communication brute se résume à des adresses IP, un port et un
protocole. La plateforme y rattache le processus qui l'a générée — ce que l'éditeur appelle
la **corrélation du processus au paquet** — puis replace chaque actif dans le contexte de
l'entreprise grâce aux **étiquettes clé-valeur** (`Application`, `Environnement`, `Rôle`).
Ces étiquettes peuvent venir d'une CMDB via l'API (ServiceNow par exemple), des outils
d'orchestration, ou d'une saisie manuelle ; lorsque ces sources sont incomplètes, l'IA
analyse les processus et le trafic pour suggérer des étiquettes d'application et de rôle.

**Résultat.** Le flux « `10.20.1.15` → `10.20.3.8:5432` » devient
« *Facturation / Applicatif → Facturation / Base de données* ». Le flux du poste de
développeur prend lui aussi un sens : généré par un client SQL utilisé manuellement, il
s'agit d'un accès direct aux données de production depuis un poste de travail, sans lien
avec le fonctionnement de l'application. **C'est ce qui permet de savoir « pourquoi cela
compte »** : ce flux n'est pas nécessaire et élargit l'exposition de la base.

### Étape 3 — Appliquer en toute sécurité

**Mécanisme.** L'IA analyse les schémas de trafic, évalue l'exposition et produit des
recommandations de règles, chacune accompagnée d'un **score de confiance**, de **preuves**
et d'un **déroulement par phases** recommandé. Comme les règles s'appuient sur les
étiquettes, elles reflètent le comportement réel des applications et se mettent à jour
automatiquement lorsque les charges se déplacent ou montent en charge. La validation suit
les étapes **brouillon → alerte → blocage**. Les responsables d'application peuvent être
sollicités via l'*App Owner Portal* pour accélérer les approbations. Une fois la politique
publiée, la console pousse les règles vers tous les agents ; chaque agent vérifie alors
chaque connexion et l'autorise, l'alerte ou la bloque. **Aucun nouvel équipement réseau,
aucun redécoupage en VLAN, aucune modification d'adressage.**

**Exemple.** L'IA propose de cloisonner la base : seuls les serveurs applicatifs la joignent
sur 5432. La politique passe en mode alerte pendant **un mois complet**, afin de couvrir
tout le cycle de l'application. Lors de la clôture mensuelle, une alerte apparaît : un
serveur de reporting interroge la base une fois par mois, flux absent des deux semaines
d'observation initiales. En mode blocage, ce flux légitime aurait été coupé. Une règle est
donc ajoutée — et pour le poste de développeur, les accès d'administration passent
désormais par un bastion.

> **Enseignement.** La durée de la phase d'alerte doit couvrir le **cycle métier complet**
> de l'application (clôture mensuelle, trimestrielle, sauvegarde hebdomadaire), pas
> seulement une semaine d'activité courante.

### Étape 4 — Assurer avec confiance

**Mécanisme.** Les flux et les décisions appliquées (autorisé, alerte, bloqué) restent
consultables dans la console, en temps réel comme en historique. Pour repérer les nouvelles
expositions, la plateforme croise des données de télémétrie de plusieurs domaines afin de
cartographier les chemins exploitables : joignabilité des actifs, ports d'administration
ouverts, usage d'outils à risque. Des analyses fondées sur **osquery** repèrent en
complément les plateformes et équipements à haut risque. Des rapports temps réel et des
cartes visuelles apportent aux auditeurs la preuve que les frontières de communication sont
effectivement appliquées.

**Exemple.** Six mois plus tard, un nouveau serveur applicatif est ajouté sans être
enregistré dans la CMDB. Faute d'étiquettes, il ne correspond à aucune règle : ses
tentatives de connexion à la base sont bloquées et signalées **avant même sa mise en
service**. Le serveur lui-même n'étant protégé par aucune règle, cela constitue une nouvelle
exposition ; l'IA propose les étiquettes adaptées à partir de ses processus, et une fois
validées, le serveur reçoit automatiquement les règles de l'application. En parallèle, un
rapport trimestriel mesure l'évolution : avant la segmentation, plusieurs centaines de
machines pouvaient joindre la base de facturation ; désormais, seuls trois groupes de
sources autorisés le peuvent.

---

**Suite** → [3. Architecture et composants](03-architecture-composants.md)
