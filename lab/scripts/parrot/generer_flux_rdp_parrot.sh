#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Generateur du flux legitime F03 depuis l'hote Parrot Linux
#   hote Parrot (admin.lab) -> srv-rh01 et cl-rh01 en TCP 3389
#
# Le script ouvre une simple connexion TCP sur le port RDP (sans ouvrir de
# session graphique) : Guardicore Reveal voit le flux et la regle R03 le couvre.
# Il ne genere AUCUN autre flux : depuis Parrot, seul le RDP est legitime.
#
# Usage :
#   chmod +x generer_flux_rdp_parrot.sh
#   ./generer_flux_rdp_parrot.sh            # un seul passage
#   ./generer_flux_rdp_parrot.sh --boucle   # toutes les 5 minutes (Ctrl+C pour arreter)
#
# Reproduit de l'annexe C du livrable IV.
# -----------------------------------------------------------------------------

CIBLES=("192.0.2.121:srv-rh01" "192.0.2.119:cl-rh01")
PORT=3389
INTERVALLE=300          # secondes entre deux passages en mode --boucle
JOURNAL="$HOME/trafic_rdp.log"

tester_rdp() {
    local ip="$1" nom="$2" horodatage statut
    horodatage="$(date '+%Y-%m-%d %H:%M:%S')"
    # /dev/tcp est integre a bash : aucune dependance (nc ou nmap) necessaire
    if timeout 5 bash -c ">/dev/tcp/${ip}/${PORT}" 2>/dev/null; then
        statut="OK"
    else
        statut="ECHEC"
    fi
    printf '%s  F03  %-6s  RDP %s (%s:%s)\n' "$horodatage" "$statut" "$nom" "$ip" "$PORT" | tee -a "$JOURNAL"
}

passage() {
    for cible in "${CIBLES[@]}"; do
        tester_rdp "${cible%%:*}" "${cible#*:}"
    done
}

if [[ "$1" == "--boucle" ]]; then
    echo "Generation du flux F03 toutes les $((INTERVALLE / 60)) minutes. Journal : $JOURNAL (Ctrl+C pour arreter)"
    while true; do
        passage
        sleep "$INTERVALLE"
    done
else
    passage
fi
