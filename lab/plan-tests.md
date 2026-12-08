# Plan de tests de la politique

> Sources : **Livrable V** §1.3 et §1.4 — les captures d'écran des résultats figurent dans le PDF

Chaque test est vérifié **à deux endroits** : par le résultat de la commande sur la machine,
**et** par le verdict correspondant dans le journal réseau de Guardicore. Un test qui passe
sans trace dans le journal ne prouve rien sur la politique.

## Tests positifs — les flux autorisés doivent fonctionner

| # | Test | Commande | Résultat attendu | Règle | Statut |
|---|---|---|---|---|---|
| **T01** | Portail web depuis le poste client | `Start-Process "http://192.0.2.121/rh/default.asp"` | Page du portail avec les trois employés | `R01` | ✅ vérifié (L4) |
| **T02** | Test de port HTTP | `Test-NetConnection 192.0.2.121 -Port 80` | `TcpTestSucceeded : True` | `R01` | ✅ vérifié (L4) |
| **T03** | Partage de fichiers | Accès à `\\192.0.2.121\DocumentsRH` avec le compte `employe1` | Contenu listé, écriture possible | `R02` | ✅ vérifié (L4) |
| **T04** | RDP depuis l'hôte d'administration | `xfreerdp /v:192.0.2.121 /u:LABDOM\<utilisateur>` | Session ouverte | `R03` | ✅ vérifié |
| **T05** | RDP depuis le poste client vers le serveur *(secours)* | `mstsc /v:192.0.2.121` | Session ouverte | `R03` | ✅ vérifié |
| **T06** | Résolution DNS interne et publique | `Resolve-DnsName www.microsoft.com -Server 192.0.2.2` puis `-Server 1.1.1.1` | Réponses correctes | `R04` | ✅ vérifié |
| **T07** | Accès Internet | `Invoke-WebRequest http://www.msftconnecttest.com/connecttest.txt` | HTTP 200 | `R06` | ✅ vérifié |
| **T08** | Accès à Centra | `Test-NetConnection 192.0.2.130 -Port 443` | `True` | `R09` | ✅ vérifié |
| **T09** | Joignabilité de l'agrégateur | `Test-NetConnection 192.0.2.131 -Port 443` | `True` | `R08` | ✅ vérifié (L4) |
| **T10** | Les agents restent `Online` après le passage en blocage | Écran *Inventory → Agents* dans Centra | Statut `Online`, politique à jour | `R08`, `R09` | ✅ vérifié |
| **T11** | Ouverture de session de domaine | Déconnexion / reconnexion avec un compte LABDOM | Session ouverte, stratégies appliquées | `R07` | ✅ vérifié |
| **T12** | Renouvellement DHCP | `ipconfig /renew` | Adresse conservée ou renouvelée | `R05` | ✅ vérifié |
| **T13** | Mise à jour Windows | `Windows Update` → recherche de mises à jour | Recherche aboutie | `R06`, `R13` | ✅ vérifié |

## Tests négatifs — les flux interdits doivent échouer

| # | Test | Depuis | Commande | Résultat attendu | Règle | Statut |
|---|---|---|---|---|---|---|
| **T14** | HTTP depuis une machine du binôme vers le serveur web | `192.0.2.120` | navigateur vers `http://192.0.2.121/rh` | **Échec** + verdict `Blocked` dans le journal | `R12` | ✅ vérifié — blocage et notification observés |
| **T15** | RDP depuis une machine du binôme | `192.0.2.120` | `mstsc /v:192.0.2.121` | **Échec** | `R12` | ✅ vérifié — blocage observé côté machine source |
| **T16** | RDP **vers** une machine du binôme | `cl-rh01` | `mstsc /v:192.0.2.120` | **Échec** | `R15` | ⚠️ **échouait avant `R15`** — la connexion réussissait, d'où l'ajout de la règle |
| **T17** | SQL Server depuis le réseau | `cl-rh01` | `Test-NetConnection 192.0.2.121 -Port 1433` | **Échec** — aucune règle ne l'autorise, et le service n'écoute qu'en local | `R11` | ✅ vérifié |
| **T18** | WinRM vers le serveur | `cl-rh01` | `Test-NetConnection 192.0.2.121 -Port 5985` | **Échec** | `R11` | ✅ attendu |
| **T19** | RPC / NetBIOS vers le serveur | `cl-rh01` | `Test-NetConnection 192.0.2.121 -Port 135` puis `139` | **Échec** | `R11` | ✅ attendu |
| **T20** | HTTPS vers le serveur | `cl-rh01` | `Test-NetConnection 192.0.2.121 -Port 443` | **Échec** — le portail est en HTTP 80 uniquement | `R11` | ✅ attendu |
| **T21** | Serveur → poste client (hors RDP) | `srv-rh01` | `Test-NetConnection 192.0.2.119 -Port 445` | **Échec** — un serveur n'initie pas de connexion vers un poste client | `R11` | ✅ attendu |

## Tests d'alerte — la détection doit se déclencher

| # | Test | Résultat attendu | Règle | Statut |
|---|---|---|---|---|
| **T22** | RDP depuis une machine du binôme, **pendant la phase d'alerte** | Incident de type *Policy Violation* dans *Protect → Incidents*, flux laissé passer | `R14` | ✅ vérifié — alerte déclenchée |
| **T23** | HTTP depuis une machine du binôme, pendant la phase d'alerte | Alerte déclenchée | `R10` / `R14` | ✅ vérifié |
| **T24** | Tout flux non prévu vers le périmètre, pendant la phase d'alerte | Alerte déclenchée et analysée | `R10` | ✅ vérifié — a révélé les flux Windows Delivery Optimization |

## Ce que les tests ont réellement changé dans la politique

C'est le résultat le plus important de cette campagne : **deux règles n'existeraient pas sans
les tests.**

| Observation | Conséquence |
|---|---|
| **T24** a révélé des alertes sur TCP 7680 — un service système, pas une attaque | Création de `R13-1` et `R13-2` après avoir identifié le mécanisme Windows Delivery Optimization et son port d'écoute |
| **T16** réussissait alors qu'il aurait dû échouer : `R12` ne filtrait que le sens entrant | Création de `R15` en `Override Block` pour fermer le sens sortant |

## Méthode de vérification dans la console

| Où regarder | Ce qu'on y lit |
|---|---|
| *Reveal → Network Log* | Le flux, son verdict (`Allowed`, `Alerted`, `Blocked`), le processus source et destination |
| *Enforce → Rules*, colonne *Hit Counter* | Combien de fois la règle a été sollicitée — **une règle à zéro correspondance est soit inutile, soit mal ciblée** |
| *Protect → Incidents* | Les violations de politique, avec le graphe de la politique **telle qu'elle était au moment de l'incident** |
| Fiche d'un asset, onglet *Segmentation Policy* | **Toutes** les règles s'appliquant à cet asset — qu'il en soit la source, la destination, ou qu'il soit couvert par un label ou un sous-réseau |

## À exécuter avant tout passage en blocage

Voir la [checklist complète](../docs/07-methodologie-deploiement.md#73-checklist-avant-un-passage-en-blocage).

Les deux points les plus souvent oubliés :

1. **Le snapshot des machines** — c'est ce qui rend le retour arrière rapide si un service
   métier tombe.
2. **Les flux de la plateforme de segmentation elle-même** (`R08`, `R09`) — un agent coupé de
   son agrégateur ne « s'ouvre » pas : il applique la dernière politique reçue, **sans plus
   rien signaler**.

---

**Voir aussi** → [Politique de segmentation](politique-segmentation.md) ·
[Scripts du laboratoire](scripts/README.md)
