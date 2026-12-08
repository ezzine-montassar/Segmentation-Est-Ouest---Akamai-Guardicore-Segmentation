# 3. Architecture et composants

> Source : **Livrable II** (12/10/2026) — [PDF](../livrables/Livrable-2-Ezzine-Montassar.pdf)

> [!NOTE]
> L'éditeur présente publiquement la solution sous un angle fonctionnel : la documentation
> technique détaillée est réservée aux clients et nécessite une connexion à l'Akamai
> Control Center. Cette section s'appuie donc sur les documents publics — en particulier la
> fiche produit — et regroupe explicitement à la fin les aspects qu'**aucune source publique
> ne décrit**.

## 3.1 Vue d'ensemble

L'architecture est **entièrement logicielle et indépendante de l'infrastructure
sous-jacente**, ce qui lui permet de couvrir les systèmes récents comme anciens.

```mermaid
flowchart TB
    subgraph CHARGES["Charges de travail"]
        A1["Agent<br/>(Windows / Linux / macOS)"]
        A2["Agent<br/>(conteneurs, via CNI)"]
    end
    subgraph SANSAGENT["Actifs sans agent"]
        S1["IoT / OT / IoMT<br/>imprimantes, automates"]
        S2["Services PaaS,<br/>journaux de flux cloud"]
    end
    AGG["Agrégateur<br/>relais et répartition de charge"]
    COL["Collecteur ESC<br/>visibilité sans agent"]
    CEN["Centra — serveur de gestion<br/>inventaire · cartes · politiques"]
    DEC["Serveur de leurres<br/>(Deception)"]

    A1 --> AGG
    A2 --> AGG
    S1 --> COL
    S2 --> COL
    AGG --> CEN
    COL --> CEN
    A1 -. "sessions bloquées / échouées" .-> DEC
    DEC --> CEN
    CEN == "politique poussée vers les agents" ==> A1
```

Le principe : des **agents** installés sur les charges appliquent la politique et remontent
leurs informations à une console centrale, **Centra**, déployée dans le cloud ou sur site.
Entre les deux, des **agrégateurs** relaient les communications des agents, et des
**collecteurs** assurent la visibilité sans agent.

## 3.2 Composants d'infrastructure

| Composant | Rôle | Ressources minimales *(fiche produit 2025)* |
|---|---|---|
| **Agent** (*Guardicore Platform Agent*) | Observe les connexions et les processus associés, applique localement la politique, remonte les métadonnées à Centra. Pare-feu hôte pour Windows et Linux, récents comme anciens, avec couverture des postes macOS. Collecte aussi du contexte sur les processus, les fichiers et le niveau de correctifs. En environnement conteneurisé, l'application s'appuie sur les contrôles **CNI**. Le même agent porte également les services d'accès et de protection contre les menaces d'Akamai. | — |
| **Serveur de gestion** (console **Centra**) | Console unique pour la segmentation, le contrôle d'accès et les politiques. Centralise l'inventaire, les cartes de flux et les politiques. La plupart des clients utilisent la gestion en SaaS. | 8 vCPU · 32 Go RAM · 530 Go |
| **Agrégateur** | Intermédiaire entre les agents et le serveur de gestion, dont il répartit la charge à grande échelle. Héberge aussi les installeurs d'agents. | 4 vCPU · 4 Go RAM · 30 Go |
| **Collecteur ESC** | Visibilité sans agent pour les équipements qui ne peuvent pas en recevoir, à partir de la télémétrie réseau et des journaux de flux cloud. Surveillance passive et profilage par IA pour les équipements non gérés, IoT, OT et IoMT. | 2 vCPU · 2 Go RAM · 30 Go |
| **Serveur de leurres** (*Deception*) | L'agent redirige les sessions bloquées ou en échec vers un moteur de leurres dynamique, à des fins d'analyse et de mise en quarantaine. | 8 vCPU · 32 Go RAM · 100 Go |
| **Application sans agent** | Pour les environnements sensibles comme l'OT, les règles peuvent être appliquées au niveau du réseau et de l'hôte par des **DPU** (NVIDIA BlueField) ou par des commutateurs intelligents (Aruba CX 10000 à DPU AMD Pensando). | — |

## 3.3 Modules fonctionnels

| Module | Rôle |
|---|---|
| **Reveal** (cartographie et visualisation) | Produit la carte des actifs et des flux. Les cartes peuvent être enrichies par les données de la CMDB. |
| **Moteur de politiques** | Accepte des règles d'autorisation comme d'interdiction, et toute combinaison des deux. Les critères portent sur la source, la destination, le port, le protocole, le **processus**, le **service**, l'**utilisateur** ou le **FQDN**. Des modèles prêts à l'emploi couvrent les cas courants (protection contre les ransomwares, cloisonnement d'applications, segmentation d'environnements). Optimisé pour les grands déploiements : la latence reste peu sensible à la taille de la politique. |
| **Couche d'intelligence artificielle** | Cartographie des dépendances applicatives, étiquetage automatique des actifs inconnus, recommandations de règles avec score de confiance, simulation d'impact. |
| **Insight** | Outil fondé sur **osquery** permettant d'interroger serveurs et postes en temps réel, pour la conformité et la détection de logiciels malveillants. |
| **Pare-feu de renseignement sur les menaces** | Bloque les adresses IP, fichiers et empreintes malveillants connus par des règles de pare-feu automatiques. |
| **App Owner Portal** | Sollicite les responsables d'application pour les approbations de règles. |

## 3.4 Intégrations et services

- **API REST**, utilisée notamment par l'intégration avec la **CMDB ServiceNow**. Cette
  intégration repose sur une application pour la CMDB et sur une orchestration dédiée qui
  crée les étiquettes dans la plateforme. La structure d'étiquetage **sans limite de nombre**
  permet d'exploiter la CMDB telle quelle, sans manipuler les étiquettes pour rester sous un
  seuil imposé.
- Formats et protocoles d'échange avec les autres outils de sécurité : **STIX, Syslog,
  SMTP, CEF**.
- **Akamai Hunt** : service managé de recherche des menaces, combinant investigation par IA
  et analyse humaine.

### Bénéfices annoncés de l'intégration CMDB

- Réutiliser l'information CMDB existante pour clouds, data centers, IoT et OT ;
- s'intégrer nativement sans changer le schéma d'étiquetage ;
- réduire les coûts de sécurité et d'exploitation en automatisant les flux de travail à
  partir de la gestion du cycle de vie des actifs ;
- réduire les coûts d'audit par l'automatisation et l'amélioration de la circulation de
  l'information sur tous les actifs.

## 3.5 Éléments non documentés publiquement

Plusieurs aspects internes ne sont décrits dans **aucune** des sources publiques consultées.
Ils constituent autant de points à faire préciser lors d'une preuve de concept :

| Aspect | Question ouverte |
|---|---|
| **Modèles et moteur d'IA** | Nature des modèles, données d'entraînement, mode d'exécution (local ou distant) |
| **Stockage des données** | Type de base de données, durée de conservation des flux et de leur historique |
| **Protocoles de communication internes** | Protocoles, ports et mécanismes de chiffrement entre agents, agrégateurs et console |
| **Haute disponibilité et redondance** | Mécanismes de reprise et de répartition de charge entre plusieurs serveurs de gestion ou agrégateurs |

---

**Suite** → [4. Comparatif des solutions de micro-segmentation](04-comparatif-microsegmentation.md)
