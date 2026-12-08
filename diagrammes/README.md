# Diagrammes

Sources Mermaid des schémas du dépôt, extraites pour pouvoir être réutilisées (rapport
LaTeX, présentation, export PNG/SVG).

| Fichier | Contenu | Utilisé dans |
|---|---|---|
| [architecture-lab.mmd](architecture-lab.mmd) | Topologie du réseau de test et périmètres | [lab/architecture.md](../lab/architecture.md) |
| [cycle-guardicore.mmd](cycle-guardicore.mmd) | Le cycle découvrir → comprendre → appliquer → assurer | [docs/02](../docs/02-presentation-guardicore.md) |
| [architecture-solution.mmd](architecture-solution.mmd) | Composants de la plateforme : agents, agrégateur, collecteur, Centra, leurres | [docs/03](../docs/03-architecture-composants.md) |
| [chaine-incident.mmd](chaine-incident.mmd) | Chaîne de compromission reconstituée dans l'étude de cas | [docs/05](../docs/05-etude-de-cas-technova.md) |
| [modules-inventory.mmd](modules-inventory.mmd) | Les sept écrans du module Inventory | [docs/06](../docs/06-modules-guardicore.md) |
| [modules-protect.mmd](modules-protect.mmd) | Les six écrans du module Protect et leur convergence | [docs/06](../docs/06-modules-guardicore.md) |
| [methode-deploiement.mmd](methode-deploiement.mmd) | La méthode de déploiement en huit étapes | [docs/07](../docs/07-methodologie-deploiement.md) |

## Rendu

GitHub affiche directement les blocs Mermaid inclus dans les fichiers Markdown : les `.mmd`
de ce dossier servent à l'export.

```bash
# Installation unique
npm install -g @mermaid-js/mermaid-cli

# Export en SVG (vectoriel, pour un rapport)
mmdc -i architecture-lab.mmd -o architecture-lab.svg

# Export en PNG haute résolution (pour une présentation)
mmdc -i architecture-lab.mmd -o architecture-lab.png -w 2400 -b transparent
```

Alternative sans installation : coller le contenu dans <https://mermaid.live>.
