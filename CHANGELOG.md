# Changelog

## v1.0 (en cours)

### Changement important pour les serveurs
- Le gamemode s'appelle maintenant `prophunt_rush` (avant : `ultimateph`).
  Les serveurs doivent lancer `+gamemode prophunt_rush`.
- Les réglages serveur sont maintenant dans `data/prophunt_rush/`.
  L'ancien dossier `data/ultimateph/` est encore lu, rien n'est perdu.

### Sécurité et plantages
- Les notifications n'exécutent plus de code fabriqué avec le pseudo des joueurs
  (un pseudo piégé pouvait exécuter du Lua chez les hunters).
- Plus de requête au démarrage vers le serveur de l'ancien fork (elle échouait à chaque lancement).
- Le serveur ne peut plus geler si aucun modèle de joueur n'est disponible pour une équipe.
- Le HUD ne plante plus quand une touche d'aide n'est pas assignée.
- `ph_jointeam` refuse les numéros d'équipe invalides.
- Nettoyage des ragdolls réécrit (pouvait planter).
- Le prop de déguisement disparaît quand un joueur déguisé se déconnecte.

### Gameplay
- Rotation équitable des hunters : le nouveau hunter est choisi parmi ceux qui l'ont été le moins souvent.
  (Ce code existait mais était écrasé par une deuxième fonction `SwapTeams`, il n'avait jamais tourné.)
- Les spectateurs ne sont plus forcés dans une équipe à chaque round.

### Nettoyage
- Traces de l'ancien fork retirées (noms, liens, messages `ULTIMATEPH`).
- Textures et sons manquants remplacés par ceux de GMod (icône de mort du scoreboard, laser de visée, son du dernier round).
- L'entité de déguisement n'apparaît plus dans le menu de spawn.

## v1.3.2 (bêta, Workshop)
- Version publiée avant la mise à jour.
