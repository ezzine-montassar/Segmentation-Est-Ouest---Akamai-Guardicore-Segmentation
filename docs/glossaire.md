# Glossaire

| Terme | Définition |
|---|---|
| **ACL** (*Access Control List*) | Filtre de paquets **sans état** appliqué à l'interface d'un routeur ou d'un commutateur de niveau 3 : accepte ou rejette chaque paquet d'après son en-tête. |
| **Agent** | Sonde logicielle installée sur la charge de travail. Suit les connexions **avec les processus associés**, confronte chaque connexion à la politique, puis autorise, alerte ou bloque. |
| **Agrégateur** | Point de collecte intermédiaire entre les agents et le serveur de gestion : reçoit les données des agents, leur distribue la politique, héberge les installeurs et répartit la charge. |
| **Alert** (action de règle) | Laisse passer le flux tout en générant une alerte. Utilisée pendant la phase de validation d'une politique. |
| **Allow** (action de règle) | Autorise le flux, **sauf** si une règle `Block` le concerne. Utilisée quand une exception de blocage doit rester possible. |
| **Asset** | Objet représentant une charge de travail. *Managed* s'il porte un agent ou est remonté par une orchestration (identifié par son nom) ; *unmanaged* s'il est seulement découvert dans un flux observé (identifié par son adresse IP). |
| **Blast radius** (rayon d'impact) | Ensemble des ressources qu'un attaquant peut atteindre depuis un point compromis. Sa réduction est le bénéfice central de la micro-segmentation. |
| **Block** (action de règle) | Bloque le flux et journalise la tentative, sauf si une règle `Override Allow` l'autorise. |
| **Centra** | Nom de la console de gestion : inventaire, cartes de flux, politiques, journaux. Déployable en SaaS ou sur site. |
| **Circuit breaker** | Garde-fou limitant la création de nouveaux incidents au-delà d'un seuil, pour éviter qu'une règle mal ciblée ne noie la base d'incidents. |
| **CNI** (*Container Network Interface*) | Interface standard de gestion du réseau des conteneurs ; point d'application des règles en environnement conteneurisé. |
| **Collecteur** (*ESC Collector*) | Composant de visibilité **sans agent**, à partir de la télémétrie réseau (NetFlow, sFlow, IPFIX) et des journaux de flux cloud. |
| **DFW** (*Distributed Firewall*) | Pare-feu distribué : règles appliquées directement au niveau des charges de travail ou des interfaces réseau virtuelles, et non sur un équipement centralisé. |
| **DMZ** (zone démilitarisée) | Sous-réseau intermédiaire entre Internet et le réseau interne, hébergeant les services exposés. |
| **DPU** (*Data Processing Unit*) | Processeur dédié au traitement réseau, permettant d'appliquer des règles de segmentation sans agent sur l'hôte. |
| **eBPF** (*Extended Berkeley Packet Filter*) | Technologie du noyau Linux permettant d'exécuter de petits programmes dans le noyau, sans modifier son code ni charger de module, en interceptant les événements au moment où ils se produisent. |
| **Enforcing / Monitoring / Reveal Only** | Les trois modes du module *Enforcement* d'un agent : avec blocage, avec verdicts mais sans blocage, et visibilité seule. **`Enforcing` est le mode par défaut à l'installation.** |
| **Flux Est-Ouest** | Communications latérales internes au système d'information : serveur ↔ serveur, application ↔ application, poste ↔ serveur. |
| **Flux Nord-Sud** | Communications entre le réseau interne et les réseaux externes (Internet), en entrée comme en sortie. |
| **FQDN** (*Fully Qualified Domain Name*) | Nom de domaine pleinement qualifié, utilisable comme critère de règle. |
| **Geneve** | Protocole d'encapsulation d'overlay réseau sur UDP/IP, avec un VNI de 24 bits et des options extensibles en TLV. |
| **Hit Counter** | Compteur de correspondances d'une règle : nombre de fois où elle a été sollicitée par les agents. |
| **Insight** | Outil fondé sur **osquery** permettant d'interroger serveurs et postes en temps réel, pour la conformité et la détection de logiciels malveillants. |
| **IoC** (indicateur de compromission) | Adresse IP, nom de domaine ou empreinte de fichier associé à une activité malveillante connue. |
| **Joignabilité** | Capacité effective d'un actif à en atteindre un autre sur le réseau, indépendamment de l'intention. Critère d'évaluation de l'exposition. |
| **Label** (étiquette) | Paire **clé:valeur** définie librement et attachée à un actif (`Env:Lab`, `App:PortailRH`, `Role:Serveur`). Base de l'écriture des règles. *Explicite* s'il est attaché à un asset géré par son identifiant ; *dynamique* s'il repose sur des critères et s'applique aussi aux assets non gérés. |
| **Labeling Gaps** | Écran recensant les assets dont les clés de label sont manquantes — à traiter avant la rédaction de la politique. |
| **Label Group** | Regroupement de plusieurs labels sous un nom unique, utilisable comme source ou destination d'une règle, avec possibilité d'**exclusion**. Une règle ne peut en référencer qu'un seul par côté. |
| **Micro-segmentation** | Subdivision des environnements en segments de petite taille définis autour de charges de travail, serveurs ou applications, avec des politiques contrôlant les communications entre ces ressources. |
| **Moindre privilège** | Principe consistant à n'autoriser que les communications strictement nécessaires au fonctionnement, et à refuser tout le reste par défaut. |
| **Mouvement latéral** | Déplacement d'un attaquant d'un hôte compromis vers un autre, à l'intérieur du réseau. |
| **Nano-segmentation** | Niveau de granularité le plus fin : la politique porte sur les processus, conteneurs, services, voire appels d'API **à l'intérieur** d'une même charge de travail. |
| **NGFW** (*Next-Generation Firewall*) | Pare-feu périmétrique intégrant identification applicative, inspection approfondie des paquets (DPI) et prévention d'intrusion (IDS/IPS). |
| **Override** (préfixe de règle) | Niveau de priorité supérieur : les règles `Override` sont évaluées avant toutes les règles normales. |
| **PDP** (*Policy Decision Point*) | Composant qui **prend** la décision d'autorisation, dans le vocabulaire de l'architecture Zero Trust. |
| **PEP** (*Policy Enforcement Point*) | Composant qui **applique** la décision : établit, surveille et termine les connexions entre un sujet et une ressource. |
| **Reveal** | Module de cartographie et de visualisation : carte vivante des actifs, des flux et de leurs dépendances, avec granularité au niveau des processus. |
| **Révision** | Version publiée d'une politique. Chaque publication en génère une, ce qui permet de restaurer une version antérieure (*rollback*). |
| **Ring-fencing** (cloisonnement) | Entourer une application d'une « clôture » : autoriser explicitement les flux légitimes, alerter puis bloquer tout autre flux entrant ou sortant. |
| **seccomp** (*Secure Computing*) | Mécanisme du noyau Linux restreignant les appels système qu'un processus est autorisé à effectuer. |
| **Service mesh** | Couche d'infrastructure dédiée à la gestion, la sécurisation et l'observabilité des communications entre services, assurée par des proxies déployés à proximité de chaque service. |
| **Smart Deception** | Filtrage heuristique n'envoyant en investigation que les tentatives de connexion **nouvelles**, pour éviter d'inonder le serveur de leurres. |
| **Surface d'attaque interne** | Nombre de services joignables entre charges internes. La CISA parle de *protect surface* : chaque segment devient une petite surface, plus facile à défendre. |
| **Trusted Indicators** | Liste d'autorisation d'adresses IP, fichiers et domaines jugés légitimes, exclus de l'inspection de réputation. |
| **VLAN** (IEEE 802.1Q) | Domaine de diffusion de niveau 2 défini logiquement. Étiquette de 4 octets dont le champ `VID` est codé sur 12 bits, soit **4 094 identifiants utiles**. |
| **VNI** (*VXLAN Network Identifier*) | Identifiant de réseau virtuel sur 24 bits dans VXLAN et Geneve, soit ~16 millions de réseaux identifiables. |
| **VRF** (*Virtual Routing and Forwarding*) | Instance de table de routage et de transmission indépendante sur un même routeur. Chaque interface ne voit que les routes de sa VRF. Issue des VPN BGP/MPLS (RFC 4364) ; employée sans MPLS sous le nom de *VRF-lite*. |
| **VXLAN** | Protocole d'encapsulation transportant des trames Ethernet de réseaux virtuels à travers un réseau IP, via UDP/IP. |
| **Workload** (charge de travail) | Machine virtuelle, serveur, conteneur ou fonction exécutant une partie d'une application. |
| **Workload isolation** | Isolement de chaque charge : elle ne communique qu'avec ses dépendances déclarées, quelle que soit son adresse IP. |
| **Zero Trust** | Modèle supprimant la confiance implicite liée à l'emplacement réseau : refus par défaut, puis vérification explicite de chaque flux, à l'accès initial **et** en continu. |
