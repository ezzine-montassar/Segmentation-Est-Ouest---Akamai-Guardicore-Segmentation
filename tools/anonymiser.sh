#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# anonymiser.sh - prepare le depot a une publication publique
#
# Remplace, dans tous les fichiers texte du depot, les elements qui decrivent
# l'environnement de test reel : plan d'adressage, noms d'hotes, nom de domaine
# Active Directory, identifiants de comptes et prenom du binome.
#
# Usage :
#   ./tools/anonymiser.sh --verifier    # liste ce qui serait remplace, ne modifie rien
#   ./tools/anonymiser.sh --appliquer   # applique les remplacements
#   ./tools/anonymiser.sh --appliquer --entreprise   # anonymise aussi le nom de l'entreprise
#
# CE QUE CE SCRIPT NE PEUT PAS FAIRE :
#   - modifier les PDF du dossier livrables/ ni les captures d'ecran qu'ils
#     contiennent. Ces fichiers doivent etre relus a la main : y chercher un
#     jeton d'installation d'agent, une empreinte de chaine de certification,
#     un identifiant de session de la console ou un mot de passe visible.
#
# A executer depuis la racine du depot, sur une copie ou apres un commit :
# les remplacements sont faits en place.
# -----------------------------------------------------------------------------

set -uo pipefail

MODE=""
ANON_ENTREPRISE=0

for arg in "$@"; do
    case "$arg" in
        --verifier)   MODE="verifier" ;;
        --appliquer)  MODE="appliquer" ;;
        --entreprise) ANON_ENTREPRISE=1 ;;
        -h|--help)
            sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'
            exit 0 ;;
        *)
            echo "Argument inconnu : $arg" >&2
            echo "Usage : $0 --verifier | --appliquer [--entreprise]" >&2
            exit 2 ;;
    esac
done

if [[ -z "$MODE" ]]; then
    echo "Usage : $0 --verifier | --appliquer [--entreprise]" >&2
    exit 2
fi

# --- Table de remplacement : "motif<TAB>remplacement" -------------------------
# L'ordre compte : les motifs les plus longs d'abord.
REMPLACEMENTS=(
    # Plan d'adressage -> plages de documentation (RFC 5737)
    "192.168.200.	192.0.2."
    "192.168.100.	198.51.100."

    # Noms d'hotes et de machines
    "WIN-SRV-G3-1	SRV-LAB-01"
    "srv-montassar	srv-rh01"
    "cl-montassar	cl-rh01"
    "srv-ahmed	srv-tiers"
    "cl-ahmed	cl-tiers"
    "SR-Montassar	srv-rh01"
    "CL-Montassar	cl-rh01"

    # Comptes et domaine
    "montassar.ezzine	admin.lab"
    "ATHENA	LABDOM"

    # Prenom du binome (tiers)
    "d'Ahmed	du binome"
    "Ahmed	Binome"

    # Valeur de label liee a une personne
    "Owner:Montassar	Owner:EquipeA"
    "Owner :Montassar	Owner :EquipeA"

    # Domaine de messagerie de test
    "6nlg.lab	example.lab"
)

if [[ "$ANON_ENTREPRISE" -eq 1 ]]; then
    REMPLACEMENTS+=(
        "6NLG	Entreprise partenaire"
    )
fi

# --- Fichiers concernes -------------------------------------------------------
# Tous les fichiers texte versionnes, sauf les PDF, les images et ce script.
mapfile -t FICHIERS < <(
    if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        git ls-files
    else
        find . -type f -not -path './.git/*' | sed 's|^\./||'
    fi | grep -Ev '\.(pdf|png|jpe?g|gif|svg|zip|skill)$' \
       | grep -v '^tools/anonymiser\.sh$'
)

if [[ "${#FICHIERS[@]}" -eq 0 ]]; then
    echo "Aucun fichier texte trouve. Lancez le script depuis la racine du depot." >&2
    exit 1
fi

echo "Fichiers texte examines : ${#FICHIERS[@]}"
echo

# --- Mode verification --------------------------------------------------------
if [[ "$MODE" == "verifier" ]]; then
    TOTAL=0
    printf '%-24s %-26s %s\n' "MOTIF" "REMPLACEMENT" "OCCURRENCES"
    printf '%-24s %-26s %s\n' "------------------------" "--------------------------" "-----------"
    for paire in "${REMPLACEMENTS[@]}"; do
        motif="${paire%%	*}"
        remplacement="${paire##*	}"
        n=$(grep -oF -- "$motif" "${FICHIERS[@]}" 2>/dev/null | wc -l)
        TOTAL=$(( TOTAL + n ))
        if [[ "$n" -gt 0 ]]; then
            printf '%-24s %-26s %s\n' "$motif" "$remplacement" "$n"
        fi
    done
    echo
    echo "Total : $TOTAL occurrence(s) seraient remplacees."
    echo
    echo "RAPPEL : les PDF de livrables/ ne sont pas traites par ce script."
    echo "Relisez-les a la main avant toute publication publique."
    exit 0
fi

# --- Mode application ---------------------------------------------------------
echo "Application des remplacements..."
for paire in "${REMPLACEMENTS[@]}"; do
    motif="${paire%%	*}"
    remplacement="${paire##*	}"
    # Les motifs ne contiennent ni '|' ni metacaractere regex problematique :
    # on echappe tout de meme les caracteres speciaux de sed.
    motif_esc=$(printf '%s' "$motif"        | sed 's/[.[\*^$\/&]/\\&/g')
    rempl_esc=$(printf '%s' "$remplacement" | sed 's/[\/&]/\\&/g')
    for f in "${FICHIERS[@]}"; do
        [[ -f "$f" ]] || continue
        sed -i "s/$motif_esc/$rempl_esc/g" "$f"
    done
    echo "  $motif -> $remplacement"
done

echo
echo "Termine. Verifiez le resultat avec : git diff --stat"
echo
echo "A FAIRE A LA MAIN avant publication :"
echo "  1. Relire les PDF de livrables/ (captures d'ecran de la console)."
echo "  2. Verifier qu'aucun jeton d'installation d'agent ni empreinte de"
echo "     chaine de certification n'y apparait."
echo "  3. Confirmer l'accord de l'encadrement sur la publication."
