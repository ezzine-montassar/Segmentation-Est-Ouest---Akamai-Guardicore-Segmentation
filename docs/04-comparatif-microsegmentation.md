# 4. Comparatif des solutions de micro-segmentation

> Source : **Livrable II** (12/10/2026) — [PDF](../livrables/Livrable-2-Ezzine-Montassar.pdf)

## 4.1 Cadre de référence

Le **NIST** (SP 800-207) décrit la micro-segmentation comme une architecture où chaque
ressource, ou petit groupe de ressources, est protégée par son propre **point d'application
des politiques (PEP)** : agent installé sur l'hôte, pare-feu ou passerelle.

L'**ANSSI** rappelle de son côté que l'appellation « Zero Trust » ne désigne pas un ensemble
de fonctions précises : **les capacités réelles de chaque produit doivent être vérifiées.**

> [!CAUTION]
> Les informations de ce comparatif proviennent surtout de documents d'éditeurs, à visée
> commerciale, et **n'ont pas été vérifiées de manière indépendante**. Quatre des solutions
> comparées (Akamai, Illumio, Cisco, ColorTokens) annoncent chacune figurer parmi les
> leaders de la même évaluation Forrester.

Deux solutions d'architecture différente complètent le panel : **VMware vDefend Distributed
Firewall** (Broadcom), qui applique les règles dans l'hyperviseur, et **Zero Networks
Segment**, qui fonctionne sans agent.

## 4.2 Tableau comparatif

Cinq critères : point d'application des règles, modèle de règles, prise en charge des
systèmes anciens et des environnements OT/IoT, fonctions de détection et de réponse, et
mode de livraison de la console.

| Solution | Point d'application | Modèle de règles | Systèmes anciens, OT/IoT | Détection et réponse | Console |
|---|---|---|---|---|---|
| **Akamai Guardicore Segmentation** | Agent sur l'hôte ; sans agent via DPU ou commutateurs intelligents | Étiquettes ; règles par processus, utilisateur ou FQDN | OS récents et anciens ; IoT/OT sans agent | Détection intégrée, leurres, chasse managée (*Akamai Hunt*) | SaaS ou sur site |
| **Illumio Segmentation** | Agent (VEN) pilotant le pare-feu natif de l'OS | Étiquettes RAEL (rôle, application, environnement, localisation) | Linux, Windows, AIX, Solaris | *Illumio Insights* : détection, isolement en un clic | SaaS ou sur site |
| **Cisco Secure Workload** | Agent ; sans agent via pare-feu Cisco, groupes de sécurité cloud ou DPU | Règles découvertes par IA ; conditions sur le score de vulnérabilité | n.c. (matrice de compatibilité séparée) | Suivi des vulnérabilités (CVE), alertes MITRE | SaaS ou appliance sur site |
| **VMware vDefend DFW** | Pare-feu distribué dans l'hyperviseur (aucun agent dans les VM) | Filtrage à états des couches 4 à 7 | Non mis en avant | Option ATP : IDS/IPS, bac à sable, NDR | Sur site, y compris isolée d'Internet |
| **ColorTokens Xshield** | Pare-feu de l'hôte via l'agent Xshield ou un EDR existant ; appliance sans agent | Micropérimètres ; recommandations IA et simulation | OT, IoT, IoMT ; AIX, HP-UX, mainframes | Non mise en avant (s'appuie sur les EDR) | SaaS |
| **Zero Networks Segment** | Sans agent : pare-feu des hôtes piloté via les API de l'OS | Règles par actif générées automatiquement ; MFA pour l'administration | IT et OT (selon l'éditeur) | Non mise en avant (prévention par MFA) | SaaS |

*n.c. : non communiqué.*

## 4.3 Akamai Guardicore Segmentation : avantages, limites, inconvénients

### Avantages

- **Granularité fine.** Les règles peuvent viser un processus, un utilisateur ou un nom de
  domaine, au-delà du couple adresse–port. Les utilisateurs de Gartner Peer Insights citent
  la visualisation détaillée du trafic et les politiques de niveau 7 parmi les principaux
  points forts.
- **Couverture étendue.** Avec ColorTokens Xshield, c'est la couverture la plus large du
  panel : systèmes récents et anciens, IoT/OT sans agent, conteneurs et cloud, avec
  plusieurs modes d'application sans agent.
- **Détection intégrée.** Leurres et chasse managée font partie de la plateforme, là où
  vDefend passe par une option dédiée et où ColorTokens s'appuie sur les EDR déjà déployés.

### Limites

- **Visibilité complète liée aux agents.** L'éditeur recommande ses agents pour obtenir une
  visibilité et un contrôle complets. Hors cloud, l'application sans agent repose sur des
  **équipements spécifiques** (DPU ou commutateurs intelligents), alors que Zero Networks se
  passe d'agent et que vDefend n'en installe aucun dans les machines virtuelles.
- **Documentation fermée.** Seuls les clients ont accès à la documentation technique, alors
  que celle d'Illumio est publique. Une évaluation indépendante passe donc nécessairement
  par une **preuve de concept**.

### Inconvénients

- **Coût élevé, surtout pour les systèmes anciens.** La licence, annuelle, est calculée par
  actif protégé avec des tarifs distincts selon le type d'actif, et une console sur site
  exige sa propre licence. À titre indicatif, un revendeur affiche sur AWS Marketplace
  **78 000 USD pour 200 charges de travail — ou pour seulement 100 charges sous systèmes
  anciens**. Une installation sur site ajoute le coût des serveurs décrits au
  [chapitre 3](03-architecture-composants.md).
- **Charge de déploiement et d'exploitation.** L'installation des agents est le principal
  reproche des utilisateurs de Gartner Peer Insights, et l'ajustement des règles demande un
  effort interne structuré.
- **Dépendance à l'éditeur.** Les étiquettes et les règles sont propres à la solution :
  changer d'outil impose de les reconstruire. L'ANSSI souligne ce risque, lié au manque de
  standardisation des solutions Zero Trust.

## 4.4 Comparaison fonctionnelle avec la micro-segmentation « traditionnelle »

Synthèse du guide de comparaison de l'éditeur — à lire comme un argumentaire, non comme un
audit indépendant :

| Axe | Position d'Akamai | Micro-segmentation traditionnelle |
|---|---|---|
| **Visibilité** | Pare-feu hôte fonctionnant sur OS récents et anciens ; visibilité des flux au niveau du processus et du service sous Windows et Linux | Pas de visibilité sur Windows antérieur à 2002 (dépendance au pare-feu Windows) ; visibilité L4 seulement sous Linux |
| **Contexte** | Collecte, en plus des flux, les informations de processus, fichiers et niveau de correctifs | Flux et machines uniquement |
| **Étiquetage** | Aucune limite de type ni de nombre d'étiquettes ; étiquetage déterminé par l'IA quand il n'y a pas de CMDB fiable | Hiérarchie d'étiquetage fixe et prédéfinie ; étiquetage manuel très compliqué sans CMDB |
| **Conteneurs** | Visibilité complète, application via les contrôles CNI | Application via iptables, peu évolutive en environnement de conteneurs |
| **Modèle de règles** | Autoriser **et** refuser, et toute combinaison — permet de réagir vite sans devoir d'abord lister tous les flux légitimes | Liste d'autorisation, avec prise en charge limitée des règles de refus |
| **Modèles de règles** | Modèles pour ransomware, cloisonnement d'applications, segmentation d'environnements | Essentiellement environnements Microsoft |
| **Latence** | Mécanisme de filtrage optimisé, latence peu sensible à la taille de la politique | Latence croissant avec la quantité et la taille des règles |

## 4.5 Synthèse : le choix dépend de l'existant

**Aucune solution ne domine sur l'ensemble des critères.**

| Contexte | Orientation suggérée |
|---|---|
| Infrastructure fortement virtualisée sous VMware | vDefend DFW |
| Environnement où les agents sont exclus | Zero Networks Segment |
| Parc déjà équipé en Cisco | Cisco Secure Workload |
| SI riche en équipements OT ou très anciens | ColorTokens Xshield |
| Besoin généraliste, maîtrise des fonctions essentielles | Illumio Segmentation |

**Pour ce projet**, les points forts d'Akamai Guardicore Segmentation sont pertinents : la
cartographie des flux Est-Ouest et la gestion des étiquettes correspondent aux premières
étapes de la démarche de segmentation, et les **règles par processus** rejoignent la
nano-segmentation étudiée au [chapitre 1](01-fondamentaux-segmentation.md). Les
inconvénients — coût et déploiement des agents — sont à évaluer lors d'une preuve de concept
sur environnement de test : c'est exactement l'objet des [livrables IV et V](../lab/README.md).

---

**Suite** → [5. Étude de cas : conception d'une politique de segmentation](05-etude-de-cas-technova.md)
