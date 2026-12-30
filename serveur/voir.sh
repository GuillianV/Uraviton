#!/bin/sh
# Regarder un poste travailler, depuis un terminal sur le serveur. Quitter sans rien couper : Ctrl+B puis D.
#   ./voir.sh                 tout l'état : missions, demandes, versions, avis, quotas
#   ./voir.sh chef            la conversation d'un poste : chef niveaux artiste developpeur developpeur2 testeur juge textes ux
#   ./voir.sh pause [POSTE]   ne plus ouvrir de conversation ; ./voir.sh reprise [POSTE] pour recommencer
#   ./voir.sh dire "..."      transmettre un mot de l'utilisateur au chef, et rouvrir 30 missions
cd "$(dirname "$0")" || exit 1
case "$1" in
  "") exec docker exec -e EQUIPE_POSTE=administrateur uraviton-ia python -m outils.missions voir ;;
  pause) touch "partage/etat/pause${2:+_$2}" ;;
  reprise) rm -f "partage/etat/pause${2:+_$2}" ;;
  dire) exec docker exec -e EQUIPE_POSTE=administrateur uraviton-ia python -m outils.missions accord "$2" ;;
  chef|niveaux|artiste|developpeur|developpeur2|testeur|juge|textes|ux) exec docker exec -it uraviton-ia tmux attach -t "=$1" ;;
  *) echo "poste inconnu : $1"; exit 1 ;;
esac
