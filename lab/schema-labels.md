# Schéma d'étiquetage

> Source : **Livrable IV** §2.3

La labellisation consiste à attribuer des étiquettes de la forme `Clé:Valeur` à chaque
machine, afin de décrire son rôle et son appartenance à une application ou à un
environnement. **C'est la base de la politique de segmentation** : visualisation des
communications avec Reveal, et définition des règles.

## Pourquoi pas des adresses IP

| Approche | Expression de la même autorisation |
|---|---|
| **Pare-feu classique** | « `192.0.2.119` peut joindre `192.0.2.121` en TCP 80 » |
| **Guardicore** | « `App:PortailRH` + `Role:Client` peut joindre `App:PortailRH` + `Role:Serveur` en TCP 80 » |

Trois avantages :

| Avantage | Effet concret |
|---|---|
| **Flexibilité** | Les règles restent applicables même lorsque les adresses IP changent |
| **Évolutivité** | L'ajout d'un nouveau serveur portant les mêmes labels l'intègre automatiquement au périmètre de la règle, **sans modifier celle-ci** |
| **Lisibilité** | Les règles expriment les relations entre rôles et applications, ce qui facilite leur compréhension et leur audit |

## Le schéma adopté

| Clé | Valeurs | Usage |
|---|---|---|
| `Env` | `Lab`, `Production`, `Test` | Distinguer les environnements |
| `App` | `PortailRH`, `Guardicore` | **Périmètre applicatif = unité de ring-fencing** |
| `Role` | `Client`, `Serveur`, `Agregateur`, `Management` | Tiers à l'intérieur de l'application |
| `Owner` | `Montassar`, `Binome` | Qui a le droit de modifier les règles |

Appliqué aux deux machines du périmètre :

```
srv-rh01  ->  Env:Lab  App:PortailRH  Role:Serveur  Owner:EquipeA
cl-rh01   ->  Env:Lab  App:PortailRH  Role:Client   Owner:EquipeA
```

> La clé `Owner` n'a pas de rôle technique dans le filtrage : elle existe parce que la
> politique est **partagée entre deux binômes** sur la même console. Elle répond à la
> question « qui est responsable de cette règle ? » — indispensable dès que plusieurs
> équipes publient dans la même politique.

## Comment plusieurs labels se combinent

| Combinaison | Opérateur | Résultat |
|---|---|---|
| Deux labels de **clés différentes** | **ET** | `App:PortailRH` + `Role:Serveur` → les machines qui sont à la fois dans PortailRH **et** serveurs, donc uniquement `srv-rh01` |
| Deux valeurs de la **même clé** | **OU** | `Role:Client` ou `Role:Serveur` → les deux machines |

**C'est ce qui permet de viser précisément un tiers d'une application sans jamais nommer une
machine.**

## Les deux méthodes d'attribution

### Attribution manuelle

Sélectionner une machine dans l'inventaire (*Assets*), puis lui attribuer directement les
labels souhaités. Simple, et adaptée aux environnements de test.

C'est la méthode retenue pour `cl-rh01` et `srv-rh01`.

### Attribution dynamique

Définir des **critères de correspondance** — nom d'hôte commençant par `WIN-SRV`, adresse IP
égale à `192.0.2.130`… Toute machine répondant au critère reçoit automatiquement le
label.

Deux cas d'usage où elle est **indispensable** :

1. **Les actifs sans agent.** L'agrégateur et Centra ne disposent pas d'agent : ils ne
   peuvent recevoir que des labels dynamiques. Sans cela, impossible d'écrire `R08` et `R09`
   autrement que par adresse IP.
2. **Les environnements de production**, où elle facilite la classification automatique des
   nouvelles machines.

Dans ce laboratoire, les labels dynamiques créés sont :

| Label | Critère | Cible |
|---|---|---|
| `App:Guardicore` | adresse IP `192.0.2.130` ou `192.0.2.131` | Centra et l'agrégateur |
| `Role:Agregateur` | adresse IP `192.0.2.131` | Agrégateur |
| `Role:Management` | adresse IP `192.0.2.130` | Centra |

Une fois ces labels posés, la carte Reveal permet d'afficher **tous les flux liés à
l'application Guardicore** dont l'une des extrémités est l'agrégateur — vérification directe
que les agents remontent bien.

## Règles de vigilance

> [!IMPORTANT]
> - **Caractères interdits** dans une valeur de label : deux-points, virgule, esperluette.
>   Barre oblique et barre oblique inverse déconseillées.
> - **Un même asset peut porter plusieurs labels de même clé** : la carte affiche alors ses
>   flux selon le label dont le nom vient en premier dans l'ordre alphabétique — ce qui peut
>   surprendre lors de la lecture de la carte.
> - **Un asset non étiqueté échappe aux règles fondées sur les labels.** L'écran
>   *Labeling Gaps* se traite **avant** la rédaction de la politique.
> - **Un label modifié change la politique appliquée**, sans publication ni révision. Le
>   *Labels Log* est l'instrument d'audit de ce risque.

## Test de robustesse

> « Si j'ajoute demain un second serveur du même rôle, ma politique reste-t-elle valide sans
> modifier une seule règle ? »

Ici, oui : une nouvelle machine recevant `Env:Lab`, `App:PortailRH`, `Role:Serveur`,
`Owner:EquipeA` est immédiatement couverte par `R01`, `R02`, `R04` à `R09` et protégée par
`R11` — **sans toucher à aucune règle**.

---

**Suite** → [Politique de segmentation](politique-segmentation.md)
