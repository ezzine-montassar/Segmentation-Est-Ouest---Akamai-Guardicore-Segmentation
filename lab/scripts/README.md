# Scripts du laboratoire

> Source : **Livrable IV** §1.2, §2.4.2 et annexes A, B, C

> [!WARNING]
> Ces scripts créent des comptes locaux, ouvrent des ports et modifient le pare-feu Windows.
> Ils sont destinés à un **environnement de test isolé** et ne doivent pas être exécutés sur
> un poste ou un serveur de production.
>
> **Aucun mot de passe n'est versionné.** Les scripts les demandent à l'exécution ; le
> générateur de flux les stocke chiffrés localement (DPAPI), dans un fichier déchiffrable
> **uniquement par le compte qui l'a créé, sur cette machine uniquement**.

## Arborescence

```
scripts/
├── serveur/                        à exécuter sur srv-rh01
│   ├── 01-installer-iis.ps1        IIS + ASP classique + dossier racine du site
│   ├── 02-configurer-sqlserver.ps1 mode mixte, compte sa, TCP/IP sur 1433
│   ├── 03-creer-base-rh.sql        base RH_DB, table Employes, compte applicatif
│   ├── 04-default.asp              page du portail (lecture de la base en ASP)
│   ├── 05-creer-partage.ps1        utilisateur employe1 + partage DocumentsRH
│   └── 06-ouvrir-pare-feu.ps1      règles de pare-feu local
├── client/                         à exécuter sur cl-rh01
│   ├── installer_generateur.ps1    installation unique : tâche planifiée + identifiants
│   └── generer_flux.ps1            génère F01, F02, F03, F04, F07, F10 toutes les 5 min
└── parrot/                         à exécuter depuis l'hôte d'administration Linux
    └── generer_flux_rdp_parrot.sh  génère le flux RDP F03
```

## Pourquoi générer des flux artificiellement

> La cartographie réalisée par le module Reveal **ne reflète que les communications qui
> transitent réellement sur le réseau.**

Un laboratoire sans utilisateurs ne produit presque aucun trafic métier : la carte reste
vide, et la matrice des flux ne peut pas être confrontée à la réalité. Pour que la phase
d'observation soit **représentative d'une activité métier régulière**, l'établissement des
flux légitimes est automatisé.

C'est aussi ce qui permet, après le passage en blocage, de vérifier en continu qu'aucun flux
légitime n'a été coupé : le journal `C:\Lab\trafic.log` devient un témoin permanent.

## Les trois générateurs

| Fichier | Machine | Rôle |
|---|---|---|
| `generer_flux.ps1` | `cl-rh01` | Produit un cycle de flux légitimes et note le résultat de chacun dans `C:\Lab\trafic.log` |
| `installer_generateur.ps1` | `cl-rh01` | **À lancer une seule fois** : prépare le dossier, enregistre le mot de passe de `employe1` de façon chiffrée, et crée la tâche qui relance le générateur toutes les 5 minutes |
| `generer_flux_rdp_parrot.sh` | Hôte Parrot | Génère le flux RDP des deux VM (flux F03), **sans autre trafic** : simple test du port TCP 3389, ou authentification RDP réelle via `xfreerdp` avec l'option `--auth` |

### Flux produits par `generer_flux.ps1`

| Flux | Contenu | Port |
|---|---|---|
| **F01** | Accès au portail web, et comptage des employés affichés | TCP 80 |
| **F02** | Lecture du partage **et** écriture d'un fichier de présence | TCP 445 |
| **F03** | Test de connexion au port RDP du serveur *(sans ouvrir de session graphique)* | TCP 3389 |
| **F04** | Résolutions DNS auprès de `192.0.2.2` et `1.1.1.1` | UDP/TCP 53 |
| **F07** | Accès Internet, en HTTP puis en HTTPS | TCP 80 / 443 |
| **F10** | Connexion au serveur de management Centra | TCP 443 |

> **F09** (agent → agrégateur) et **F06** (DHCP) ne sont pas simulés : ils sont produits
> nativement par l'agent Guardicore et par Windows.

## Ordre d'exécution

### 1. Sur le serveur `srv-rh01`

```powershell
# Session PowerShell en tant qu'administrateur
cd lab\scripts\serveur

.\01-installer-iis.ps1
.\02-configurer-sqlserver.ps1                      # demande le mot de passe du compte sa

# Base de donnees : le mot de passe du compte applicatif est passe en variable sqlcmd
sqlcmd -S localhost\SQLEXPRESS -E -i .\03-creer-base-rh.sql -v APP_RH_PWD="<mot_de_passe>"

# Page du portail : remplacer le marqueur de mot de passe avant de copier
Copy-Item .\04-default.asp C:\inetpub\wwwroot\rh\default.asp

.\05-creer-partage.ps1                             # demande le mot de passe de employe1
.\06-ouvrir-pare-feu.ps1
```

Vérification locale : ouvrir `http://localhost/rh/default.asp` — le tableau des trois
employés doit s'afficher.

### 2. Sur le client `cl-rh01`

```powershell
# Session PowerShell en tant qu'administrateur, connecte avec le compte
# qui executera la tache planifiee
cd C:\Lab
powershell -ExecutionPolicy Bypass -File .\installer_generateur.ps1
```

Le script prépare l'environnement en trois étapes :

1. il place le script de génération dans `C:\Lab` ;
2. il **enregistre de manière chiffrée** les identifiants du compte `employe1` utilisé pour
   accéder au partage ;
3. il crée la tâche planifiée Windows `Lab-Flux-Legitimes-PortailRH`.

C'est **cette tâche planifiée**, et non le script d'installation, qui exécute ensuite
`generer_flux.ps1` — une première fois une minute après l'installation, puis toutes les cinq
minutes, **y compris après un redémarrage et en l'absence d'utilisateur connecté**.

| Action | Commande |
|---|---|
| Suivre les flux | `Get-Content C:\Lab\trafic.log -Tail 20 -Wait` |
| Arrêter la génération | `Disable-ScheduledTask -TaskName 'Lab-Flux-Legitimes-PortailRH'` |
| Supprimer la tâche | `Unregister-ScheduledTask -TaskName 'Lab-Flux-Legitimes-PortailRH' -Confirm:$false` |

### 3. Depuis l'hôte d'administration Parrot Linux

```bash
chmod +x generer_flux_rdp_parrot.sh

./generer_flux_rdp_parrot.sh            # un seul passage
./generer_flux_rdp_parrot.sh --boucle   # toutes les 5 minutes, Ctrl+C pour arrêter
```

Le script propose un **mode de test réseau** (simple connexion TCP sur le port 3389) et un
**mode d'authentification RDP réelle** via `xfreerdp` (option `--auth`), qui ouvre puis ferme
une session sans afficher de bureau. Il ne génère **aucun autre flux** : depuis l'hôte
d'administration, seul le RDP est légitime.

Il n'a besoin d'aucune dépendance : `/dev/tcp` est intégré à bash, donc ni `nc` ni `nmap`
ne sont requis.

## Adapter les scripts à un autre environnement

Les valeurs à changer sont regroupées en tête de chaque script :

| Script | Variables à adapter |
|---|---|
| `generer_flux.ps1` | `$Serveur`, `$NomServeur`, `$Centra`, `$DnsInterne`, `$DnsPublic` |
| `installer_generateur.ps1` | `$NomServeur`, `$Intervalle` |
| `generer_flux_rdp_parrot.sh` | `CIBLES`, `INTERVALLE` |
| Scripts serveur | adresses et noms en tête de fichier |

Pour une anonymisation complète avant publication, voir [`tools/anonymiser.sh`](../../tools/anonymiser.sh).
