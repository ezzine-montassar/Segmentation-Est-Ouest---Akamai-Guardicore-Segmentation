# 7. Méthodologie de déploiement et pièges rencontrés

> Synthèse transversale des **livrables III, IV et V** : la méthode telle qu'elle a été
> conçue sur cas d'étude, puis éprouvée sur le laboratoire réel.

## 7.1 La méthode en huit étapes

```mermaid
flowchart TD
    E1["1. Cartographier<br/>l'existant"] --> E2["2. Lire les flux observés<br/>⚠ chercher l'incident"]
    E2 --> E3["3. Écrire les hypothèses<br/>et les justifier"]
    E3 --> E4["4. Construire la matrice<br/>des flux cible"]
    E4 --> E5["5. Définir le schéma<br/>d'étiquetage"]
    E5 --> E6["6. Phase 1 : publier<br/>les Allow"]
    E6 --> E7["7. Phase 2 : publier<br/>les Alert et observer"]
    E7 --> E8["8. Phase 3 : passer<br/>en Block, par tiers"]
    E7 -. "corriger la matrice" .-> E4
    E8 -. "retour arrière :<br/>republier la révision<br/>précédente" .-> E7
```

### 1. Cartographier l'existant

Zones, plan d'adressage, inventaire des actifs, règles de filtrage déjà en place, et surtout
**le fonctionnement prévu de l'application** — qui n'est pas forcément son fonctionnement
réel. Les deux descriptions doivent être recueillies séparément : la documentation d'une
part, l'observation de l'autre.

### 2. Lire les flux observés en cherchant l'incident

**Avant** d'écrire la moindre règle. Une cartographie de flux est aussi un outil de
détection : un binaire caché dans un répertoire temporaire, un `curl` nocturne depuis une
base de données, un script détenant des identifiants sur un serveur exposé — rien de tout
cela n'apparaît dans une documentation d'architecture.

**Signaux à chercher systématiquement dans un extrait de flux :**

| Signal | Ce qu'il peut révéler |
|---|---|
| Un très grand nombre de connexions depuis un très grand nombre d'adresses sources | Force brute |
| Un processus dont le nom imite un composant système, dans un répertoire temporaire | Dissimulation |
| Un balayage de ports sur une plage entière, sur une courte fenêtre nocturne | Mouvement latéral |
| Un flux sortant régulier depuis un serveur qui n'a aucune raison de sortir | Exfiltration |
| Un flux qui apparaît pour la première fois à une date précise | Le jour de la compromission |
| Un flux direct qui double un flux déjà passé par un relais | Reste de configuration |
| Un protocole en clair alors que sa variante chiffrée existe déjà dans les flux | Repli non chiffré à supprimer |

**Si un incident est trouvé, le confinement passe avant le cloisonnement** : signalement
immédiat, blocage des flux sans besoin métier, instantané des machines avant correction,
rotation des secrets, analyse de la portée.

### 3. Écrire les hypothèses et les justifier

Tout ce qui n'est pas observable doit être écrit comme hypothèse, avec sa justification et,
si possible, sa condition de lever. Une hypothèse tacite devient une règle fausse.

### 4. Construire la matrice des flux cible

Un identifiant par flux, et **trois décisions, pas deux** :

| Décision | Sens |
|---|---|
| `Autoriser` | Besoin légitime, documenté |
| `Bloquer` | Aucun besoin, ou flux malveillant |
| `Sous condition` | Besoin réel, mais à corriger d'abord (chiffrement à activer, passage par un relais, restriction au processus) |

La troisième catégorie est celle qui évite les deux erreurs symétriques : autoriser
définitivement un flux non chiffré, ou couper un flux métier faute d'avoir identifié sa
correction.

### 5. Définir le schéma d'étiquetage

Trois principes :

1. **Peu de clés.** `Env`, `App`, `Role` suffisent dans la plupart des cas ; ajouter `Owner`
   quand plusieurs équipes se partagent la politique.
2. **Attribution automatique dès que possible** — sur le nom de la VM, un sous-réseau, un tag
   d'orchestration — car un étiquetage manuel ne survit pas à la croissance du parc.
3. **Labels dynamiques pour les actifs sans agent** : c'est le seul moyen de désigner
   autrement que par IP une entité qui n'en portera jamais (agrégateur, console, passerelle,
   contrôleur de domaine, machines tierces).

**Test de robustesse à faire systématiquement** : « si j'ajoute un second serveur du même
rôle demain, ma politique reste-t-elle valide sans modifier une seule règle ? » Si la réponse
est non, le schéma d'étiquetage est à revoir, pas la politique.

### 6 à 8. Déployer en trois phases

| Phase | Action | Ce qu'on vérifie avant de passer à la suivante |
|---|---|---|
| **1 — Autorisation** | Publier les règles `Allow` ; aucun flux n'est bloqué | Chaque flux légitime de la matrice est couvert par une règle |
| **2 — Alerte** | Publier une règle `Alert` large sur le périmètre, et observer | Plus aucune alerte sur un flux légitime pendant une durée couvrant **le cycle métier complet** |
| **3 — Blocage** | Remplacer l'alerte par le blocage, **un tiers à la fois**, après instantané des machines | Les tests positifs passent toujours, les tests négatifs échouent bien |

Chaque publication crée une **révision**, qui est le mécanisme de retour arrière. Les
publications doivent être coordonnées entre toutes les équipes partageant la même politique,
et accompagnées d'un commentaire identifiant leur auteur et la phase concernée.

## 7.2 Pièges rencontrés et comment les éviter

### Le mode par défaut de l'agent est `Enforcing`

Un agent déployé sans profil d'installation appliquera les règles de blocage **dès la
première publication**. Pour les premières vagues, prévoir explicitement un profil
d'installation en `Monitoring`.

### Les faux positifs des services système

Dans le laboratoire, la règle d'alerte large a immédiatement révélé des flux
**Windows Delivery Optimization** (TCP 7680) : le mécanisme de distribution pair-à-pair des
mises à jour Windows, par lequel les machines s'échangent des paquets entre elles. Ce flux
n'apparaît dans aucune documentation applicative, et il est bidirectionnel — d'où **deux
règles** d'autorisation, une pour la réception et une pour la transmission.

> **Leçon générale.** Les premières alertes d'une phase 2 ne sont presque jamais des
> attaques : ce sont les flux de l'OS et des services d'infrastructure que personne n'avait
> listés. Il faut les comprendre avant de les autoriser — ici, en identifiant le port
> d'écoute du service et son rôle — et non les autoriser pour faire taire l'alerte.

### Le sens du flux est une décision, pas un détail

Une première version de la politique du laboratoire bloquait les flux **entrants** depuis les
machines du binôme, mais laissait passer les flux **sortants** vers elles : une connexion RDP
depuis le périmètre protégé vers une machine tierce réussissait toujours. Il a fallu une
règle supplémentaire (`R15`, `Override Block`) pour fermer le sens inverse.

> **Leçon générale.** « Isoler A de B » demande **deux** règles, sauf si l'outil propose une
> règle bidirectionnelle explicite. Une barrière de protection qui ne filtre que l'entrée
> laisse un canal d'exfiltration ouvert.

### L'ordre de priorité des règles se vérifie dans la version déployée

Le livrable IV avait d'abord retenu l'ordre `Allow prioritaire > Block > Allow simple >
Alert`, en notant explicitement qu'il restait **à confirmer dans la documentation de la
version de Centra déployée**. La vérification dans l'interface a donné l'ordre réel :

```
Override Block > Override Allow > Override Alert > Block > Allow > Alert
```

Les règles *Override* sont évaluées en premier et l'emportent sur toutes les règles
normales ; à l'intérieur de chaque niveau, le blocage l'emporte sur l'autorisation, qui
l'emporte sur l'alerte.

> **Leçon générale.** L'ordre de priorité conditionne le comportement de toute règle
> d'exception. Il se lit dans l'interface de la version déployée, **jamais dans un souvenir
> ou dans une documentation d'une autre version**.

### Le non-prioritaire comme outil de conception

Rendre volontairement une autorisation **non** prioritaire est une technique, pas un oubli.
Dans le laboratoire, la règle RDP `R03` est un `Allow` simple : combinée au `Block` `R12`,
elle produit exactement l'effet « **RDP autorisé pour tous, sauf depuis ces machines** ».
Une connexion depuis l'hôte d'administration n'est visée par aucune règle `Block` et passe
grâce à `R03` ; une connexion depuis une machine tierce est visée par `R12`, qui l'emporte
sur une autorisation simple.

Cela évite d'écrire une exclusion dans la source de la règle — possibilité qui n'existe pas
dans toutes les versions.

### Un asset non étiqueté échappe à la politique

L'écran *Labeling Gaps* se traite **avant** la rédaction de la politique. Dans un
environnement nommé selon une convention, un serveur mal nommé n'aura pas d'étiquette et ne
profitera d'aucune règle d'autorisation : il ne sera pas « ouvert », il sera **invisible à la
politique**, ce qui est tout aussi problématique.

Un contrôle périodique simple suffit : vérifier qu'aucun actif géré n'est sans étiquette de
rôle.

### Un label modifié change silencieusement la politique

Le *Labels Log* est l'instrument d'audit de ce risque : un label modifié déplace l'asset d'un
groupe de règles à un autre. C'est une modification de politique qui ne passe par aucune
publication et ne crée aucune révision.

### Une absence d'incident n'est pas une absence d'événement

Le *circuit breaker* du module Protect limite la création de nouveaux incidents au-delà d'un
seuil, et les incidents abandonnés ne sont pas créés. Les avertissements correspondants sont
regroupés dans le journal système par identifiant de règle — ce qui désigne directement la
règle mal ciblée à corriger.

### Les flux de la plateforme ne doivent jamais être bloqués

Les règles agents → agrégateur et accès à la console sont les premières à écrire et les
dernières à toucher : sans elles, les agents ne reçoivent plus la politique et ne remontent
plus les flux. **Un agent coupé de son agrégateur ne « s'ouvre » pas : il applique la
dernière politique reçue, sans plus rien signaler.**

### Ce qui n'est pas dit dans la documentation publique

Les modèles d'IA, le stockage et la durée de conservation des données, les protocoles
internes entre composants et les mécanismes de haute disponibilité ne sont pas documentés
publiquement. Ces quatre points sont à faire préciser par l'éditeur lors d'une preuve de
concept — ils conditionnent la réversibilité et la conformité du déploiement.

## 7.3 Checklist avant un passage en blocage

- [ ] Instantané (*snapshot*) de toutes les machines du périmètre réalisé
- [ ] Toutes les règles d'autorisation publiées et vérifiées **une par une** dans le journal réseau
- [ ] Phase d'alerte terminée sans aucune alerte sur un flux légitime, sur une durée couvrant le cycle métier complet
- [ ] Flux des services d'infrastructure explicitement autorisés : DNS, DHCP, NTP, authentification de domaine, mises à jour
- [ ] Flux de la plateforme de segmentation explicitement autorisés en `Override Allow`
- [ ] Flux pair-à-pair de l'OS identifiés et traités (distribution des mises à jour, découverte réseau)
- [ ] Les deux sens de chaque isolation couverts
- [ ] Ordre de priorité des règles vérifié dans l'interface de la version déployée
- [ ] Aucun actif géré sans étiquette de rôle
- [ ] Révision précédente identifiée, procédure de retour arrière écrite et testée
- [ ] Créneau de changement respecté, gel de changements vérifié
- [ ] Scénarios de test positifs **et** négatifs prêts à être exécutés immédiatement après la publication
- [ ] Publication coordonnée avec les autres équipes partageant la politique, et commentée

---

**Voir aussi** → [Le laboratoire](../lab/README.md) ·
[Plan de tests](../lab/plan-tests.md) ·
[Glossaire](glossaire.md)
