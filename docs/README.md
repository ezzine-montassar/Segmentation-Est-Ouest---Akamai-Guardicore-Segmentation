# Documentation

Documentation thématique extraite et réorganisée à partir des
[cinq livrables du projet](../livrables/).

## Parcours de lecture

```mermaid
flowchart LR
    D1["01<br/>Fondamentaux"] --> D2["02<br/>Présentation<br/>Guardicore"]
    D2 --> D3["03<br/>Architecture"]
    D3 --> D4["04<br/>Comparatif"]
    D4 --> D5["05<br/>Étude de cas"]
    D5 --> D6["06<br/>Modules"]
    D6 --> D7["07<br/>Méthodologie"]
    D7 --> LAB["Laboratoire<br/>PortailRH"]
```

| # | Document | Lire si… |
|---|---|---|
| 01 | [Fondamentaux de la segmentation](01-fondamentaux-segmentation.md) | vous voulez comprendre la différence entre macro, micro, nano et segmentation applicative, et pourquoi le pare-feu de bordure ne suffit pas |
| 02 | [Présentation d'Akamai Guardicore Segmentation](02-presentation-guardicore.md) | vous voulez savoir ce que fait la solution et comment fonctionne son cycle découvrir → comprendre → appliquer → assurer |
| 03 | [Architecture et composants](03-architecture-composants.md) | vous devez dimensionner ou installer la plateforme (agent, Centra, agrégateur, collecteur, leurres) |
| 04 | [Comparatif des solutions](04-comparatif-microsegmentation.md) | vous choisissez entre Akamai, Illumio, Cisco, VMware, ColorTokens et Zero Networks |
| 05 | [Étude de cas : conception d'une politique](05-etude-de-cas-technova.md) | vous voulez voir une démarche complète, de la lecture des flux observés jusqu'aux tests de validation — **y compris la détection d'un incident dans les flux** |
| 06 | [Les modules de la console](06-modules-guardicore.md) | vous exploitez la console au quotidien et cherchez à quoi sert chaque écran |
| 07 | [Méthodologie de déploiement](07-methodologie-deploiement.md) | vous vous apprêtez à déployer, et vous voulez la méthode en huit étapes, les pièges rencontrés et la checklist avant blocage |
| — | [Glossaire](glossaire.md) | un terme vous échappe |
| — | [Bibliographie](bibliographie.md) | vous cherchez les sources |

## Et ensuite

La mise en œuvre réelle — environnement de test, matrice de flux, étiquetage, 15 règles,
scripts et plan de tests — se trouve dans [`lab/`](../lab/README.md).
