# 1. Fondamentaux de la segmentation des flux Est-Ouest

> Source : **Livrable I** (28/09/2026) — [PDF](../livrables/Livrable-1-Ezzine-Montassar.pdf)

## 1.1 Deux axes d'analyse du trafic

| Axe | Définition | Point de contrôle traditionnel |
|---|---|---|
| **Nord-Sud** | Communications entre le réseau interne et les réseaux externes (Internet), en entrée comme en sortie | Pare-feu périmétrique / NGFW |
| **Est-Ouest** | Communications latérales internes au système d'information : entre serveurs, applications, postes de travail et ressources internes | *Aucun, dans un réseau plat* |

Le modèle périmétrique traditionnel considérait le réseau interne comme une zone de
confiance implicite. Un seul équipement compromis permet alors un rebond vers l'ensemble
du système d'information — vulnérabilité largement exploitée par les ransomwares et les
attaques sur la chaîne d'approvisionnement.

La segmentation des flux Est-Ouest repose sur le **principe du moindre privilège** :
n'autoriser entre les charges de travail internes que les communications strictement
nécessaires au fonctionnement applicatif, et appliquer un refus par défaut à tout le reste.
Il ne s'agit pas seulement d'empêcher l'intrusion initiale, mais de **limiter la capacité
de déplacement d'un attaquant déjà présent**.

## 1.2 Concepts clés

| Concept | Définition retenue |
|---|---|
| **Réduction de la surface d'attaque interne** | Diminuer le nombre de services joignables entre charges internes. La CISA parle de *protect surface* : chaque segment devient une petite surface, plus facile à défendre. |
| **Blocage des mouvements latéraux** | Empêcher le rebond d'un hôte compromis vers un autre (SMB, SSH, WinRM, exploitation de services distants). |
| **Confinement des menaces** | Isoler rapidement une charge suspecte (quarantaine) pour que l'incident reste local. |
| **Alignement Zero Trust** | Supprimer la confiance implicite liée à l'emplacement réseau : refus par défaut, puis vérification explicite de chaque flux. |
| **Blast radius (rayon d'impact)** | Ensemble des ressources qu'un attaquant peut atteindre depuis un point compromis. La CISA présente sa réduction comme le bénéfice central de la micro-segmentation. |
| **Workload isolation** | Isolement de chaque charge (VM, conteneur, fonction) : elle ne communique qu'avec ses dépendances déclarées, quelle que soit son adresse IP. |
| **Zero Trust micro-segmentation** | Micro-segmentation dont les règles reposent sur des attributs contextuels (identité, rôle, état de l'hôte) plutôt que sur l'adresse IP ; l'accès initial **et** l'accès continu sont validés. |

## 1.3 Pourquoi la détection seule ne suffit pas

Selon le *CrowdStrike 2026 Global Threat Report*, le délai moyen entre l'accès initial et
le premier mouvement latéral est tombé à **29 minutes** en 2025, avec un record à
**27 secondes**. Le même rapport indique que **82 % des détections ne comportaient aucun
logiciel malveillant** : l'attaquant utilise des identifiants valides et des outils
légitimes.

La conclusion est structurelle : il faut que **le chemin n'existe pas**, plutôt que
d'espérer détecter le passage.

## 1.4 Risques couverts par la segmentation

| Risque | Scénario typique | Apport de la segmentation |
|---|---|---|
| Propagation de ransomware entre serveurs | Vol d'identifiants puis déploiement par SMB, RDP ou outils d'administration sur des dizaines de serveurs | Ports d'administration joignables seulement depuis des bastions ; propagation arrêtée au segment |
| Compromission en chaîne inter-applicative | Une application web compromise sert de tremplin vers la base de données d'une autre application | Cloisonnement par application (*ring-fencing*) : seules les dépendances déclarées restent ouvertes |
| Exfiltration de données internes | Collecte sur un serveur interne, puis sortie via une machine ayant accès à Internet | Filtrage des flux sortants par charge ; détection des volumes anormaux par la télémétrie de flux |
| Non-conformité réglementaire | Audit NIS 2, PCI DSS ou ISO 27001 sans preuve d'un cloisonnement effectif | Politique documentée, testée et journalisée |

## 1.5 Les quatre niveaux de granularité

Les quatre niveaux **ne s'opposent pas, ils s'empilent**. La macro-segmentation trace les
grandes zones, la micro-segmentation isole chaque charge, la nano-segmentation contrôle
l'intérieur de la charge. L'approche applicative fournit le langage commun qui exprime les
politiques à tous les niveaux.

| Niveau | Granularité | Point d'application (PEP) | Critère de décision | Technologies types | Limite principale |
|---|---|---|---|---|---|
| **Macro** | Zone, sous-réseau, VLAN, VRF | Pare-feu ou routeur en bordure de zone | Adresse IP, VLAN, zone | VLAN 802.1Q, VRF, ACL, pare-feu périmétrique | Tout reste ouvert à l'intérieur d'une zone |
| **Micro** | VM ou serveur | Pare-feu distribué dans l'hyperviseur, ou agent pilotant le pare-feu de l'hôte | Identité ou étiquettes de la charge, indépendamment de l'IP | NSX DFW, Illumio, Akamai Guardicore, overlay VXLAN | Suppose un inventaire et un étiquetage fiables |
| **Nano** | Conteneur, pod, processus, appel système | Programme eBPF dans le noyau, proxy de service mesh, profil seccomp | Identité de service, méthode et chemin HTTP, processus | Cilium, Istio/Envoy, Tetragon, seccomp | Complexité, coût en performance, dépendance à l'orchestrateur |
| **Orientée application** | Application entière, puis ses rôles internes | N'importe lequel des PEP ci-dessus | Attributs métier : rôle, application, environnement, localisation | Étiquettes Illumio, tags NSX, labels Kubernetes | La politique ne vaut que ce que vaut l'étiquetage |

### Macro-segmentation

Découpage du réseau en zones fonctionnelles (production, développement, DMZ,
administration, utilisateurs).

- **VLAN (IEEE 802.1Q)** : domaine de diffusion de niveau 2 défini logiquement. L'étiquette
  de 4 octets insérée dans la trame porte un champ `VID` codé sur 12 bits ; les valeurs 0 et
  4 095 étant réservées, il reste **4 094 identifiants utiles**. Un port d'accès rattache un
  équipement à un seul VLAN, un lien *trunk* transporte plusieurs VLAN étiquetés. Deux
  machines dans des VLAN différents ne communiquent qu'en traversant un équipement de
  niveau 3, qui devient le point naturel du contrôle d'accès.
- **VRF** : instance de table de routage et de transmission indépendante sur un même
  routeur. Chaque interface ne voit que les routes de sa VRF, ce qui permet à plusieurs
  zones de partager un équipement — et même des plans d'adressage qui se recouvrent. Le
  mécanisme provient des VPN BGP/MPLS de la RFC 4364 ; en entreprise on l'emploie
  couramment sans MPLS, sous le nom de *VRF-lite*.
- **Filtrage inter-zones** : ACL sans état sur interface, pare-feu à états (table des
  connexions en cours, donc réponses acceptées sans règle inverse), pare-feu applicatifs,
  et DMZ pour les services exposés.
- **Le pare-feu comme PEP** : dans le vocabulaire Zero Trust, ce pare-feu de bordure est un
  *Policy Enforcement Point* — il établit, surveille et termine les connexions, en
  appliquant une décision prise par le *Policy Decision Point*.

**Limite** : à l'intérieur d'une zone, tout communique, et les règles dépendent de
l'adressage. La CISA la juge plus simple à gérer que la micro-segmentation, mais trop peu
granulaire face aux menaces actuelles.

### Micro-segmentation

Subdivision des environnements en segments de petite taille définis autour de *workloads*,
de serveurs ou d'applications, avec des politiques précises contrôlant les communications
entre ces ressources.

- **Pare-feu distribué (DFW)** : règles appliquées directement au niveau des charges de
  travail ou des interfaces réseau virtuelles, au lieu d'un équipement centralisé.
- **Overlays VXLAN et Geneve** : encapsulation de trames Ethernet dans UDP/IP. Le `VNI` de
  24 bits porte le nombre de réseaux virtuels identifiables de ~4 000 (VLAN) à ~16 millions.
  Geneve ajoute des options extensibles en TLV, sans redéfinir le protocole.
- **SDN** : séparation du plan de contrôle et du plan de données, centralisation de la
  définition des politiques.
- **Agent hôte** : composant logiciel installé sur le système à protéger, qui applique
  localement la politique — le contrôle se fait au plus près de la charge de travail, et
  non uniquement par les équipements réseau. **C'est le modèle retenu par Akamai Guardicore
  Segmentation**, et donc par ce projet.

### Nano-segmentation

La politique ne porte plus sur les flux entre deux charges, mais sur les **processus,
conteneurs, services, voire appels d'API à l'intérieur d'une même charge**.

- **Segmentation par processus** : contrôle au niveau des exécutables individuels.
- **eBPF et Cilium** : eBPF exécute de petits programmes dans le noyau Linux, sans
  modifier son code ni charger de module, en interceptant les événements au moment où ils
  se produisent. Cilium est un CNI Kubernetes entièrement propulsé par eBPF, qui applique
  les politiques sur l'**identité des pods** plutôt que sur des adresses IP ; son composant
  Hubble fournit la visibilité temps réel.
- **Service mesh (Istio / Envoy)** : couche d'infrastructure dédiée aux communications
  service-à-service, prise en charge par des proxies *sidecar* qui assurent contrôle des
  flux, chiffrement, authentification, routage et métriques — sans modifier le code.
- **Tetragon et seccomp** : Tetragon observe et contrôle les comportements des processus et
  leurs appels système en temps réel ; seccomp restreint les appels système autorisés à un
  processus.

**Limite** : complexité de conception et d'exploitation, coût en performance quand le trafic
traverse un proxy L7, et dépendance à l'orchestrateur — les solutions de segmentation de
conteneurs s'intègrent bien aux chaînes CI/CD mais sont souvent propres à un orchestrateur.

### Segmentation des applications

Isoler chaque application, **puis ses tiers internes**, pour n'autoriser que les flux
strictement nécessaires. La politique s'applique au groupe de charges qui composent
l'application, et les règles reposent sur des étiquettes.

- **Encerclement puis segmentation par tiers** : d'abord une barrière autour de
  l'application, ensuite un découpage interne (présentation / applicatif / données). Le
  serveur web peut joindre le serveur applicatif ; l'accès à la base est limité aux seuls
  composants applicatifs qui en ont un besoin documenté.
- **Cartographie des flux** : identifier qui communique avec qui, dans quel sens, sur
  quels protocoles et ports, et selon quelles dépendances. **Étape préalable obligatoire** :
  on ne peut pas écrire une politique de moindre privilège sur un environnement qu'on ne
  connaît pas.

**Limite** : la politique ne vaut que ce que vaut l'étiquetage. L'étiquette de rôle est la
plus difficile à définir, et c'est précisément celle qui devient indispensable dès qu'on
segmente par tiers. Une étiquette obsolète produit une règle fausse — d'où la nécessité de
valider régulièrement la segmentation.

## 1.6 Évolution des pare-feu

Le fil directeur est le **déplacement progressif du point d'application des politiques**,
d'un contrôle centralisé en bordure vers un contrôle au plus près de la charge protégée.

| Type | Positionnement | Adapté à | Limite |
|---|---|---|---|
| **NGFW** (périmétrique) | Frontières entre zones de sécurité (interne ↔ Internet, interne ↔ DMZ) | Flux **Nord-Sud** ; identification applicative, DPI, IDS/IPS | Aveugle aux communications internes à une zone |
| **vFW** (virtuel) | Environnements virtualisés et cloud, dissocié du matériel | Infrastructures dont la configuration évolue dynamiquement | Reste un point de passage à traverser |
| **Pare-feu distribué** | Hôtes, hyperviseurs ou composants logiciels | Flux **Est-Ouest** entre serveurs, applications et services | Suppose un inventaire et un étiquetage fiables |

Les pare-feu distribués constituent ainsi le fondement technologique de la
micro-segmentation et de la segmentation des applications.

---

**Suite** → [2. Présentation d'Akamai Guardicore Segmentation](02-presentation-guardicore.md)
